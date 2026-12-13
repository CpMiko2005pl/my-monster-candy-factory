"""Thin layer over tools/studio.py (the only allowed way into Studio) plus the step report."""
import json, os, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LUAU = os.path.join(ROOT, "tools", "e2e", "luau")
SHOTS = os.path.join(ROOT, ".agenci", "zrzuty", "e2e")


class Abort(Exception):
    """The window is gone (owner came, lock lost): stop the phase, do not try further commands."""


class Fail(Exception):
    pass


class Skip(Exception):
    pass


class Report:
    def __init__(self):
        self.rows = []

    def add(self, status, name, why=""):
        self.rows.append((status, name, why))
        print("%-5s %s%s" % (status, name, "  — " + why if why else ""), flush=True)

    def failed(self):
        return [r for r in self.rows if r[0] == "FAIL"]


class Studio:
    def __init__(self, agent, report):
        self.agent, self.report = agent, report
        self.phase, self.deadline, self.held = "", 0, False
        self.work = os.path.join(ROOT, ".agenci", agent, "e2e")
        os.makedirs(self.work, exist_ok=True)
        os.makedirs(SHOTS, exist_ok=True)
        self.shots = []

    # ---- studio.py
    def cmd(self, *args, timeout=600, check=False):
        try:
            r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "studio.py")] + list(args), cwd=ROOT,
                               capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
        except subprocess.TimeoutExpired:
            raise Fail("studio.py %s nie odpowiedział w %d s" % (args[0], timeout))
        out = (r.stdout + r.stderr).strip()
        if r.returncode == 3 and args[0] != "take":
            raise Abort("w Studio jest właściciel")
        if r.returncode == 4:
            raise Abort("blokada okna wygasła")
        if check and r.returncode:
            raise Fail("studio.py %s: %s" % (args[0], out[-400:]))
        return r.returncode, out

    def take(self, minutes):
        for attempt in (1, 2):  # AGENTS.md: an interrupted take is simply run again
            code, out = self.cmd("take", self.agent, str(minutes), timeout=42 * 60)
            if not code:
                break
            if attempt == 2:
                raise Abort("nie dostałem okna (kod %d): %s" % (code, out[-600:]))
        self.held, self.deadline = True, time.time() + minutes * 60
        print(out.splitlines()[-1], flush=True)

    def release(self):
        if not self.held:
            return
        for _ in range(2):
            try:
                code, out = self.cmd("release", self.agent)
                if code == 0:
                    break
            except Abort:
                # The owner came: AGENTS.md says go back to the queue, which waits until they are done.
                try:
                    self.cmd("take", self.agent, "1", timeout=42 * 60)
                except (Abort, Fail):
                    break
            except Fail:
                pass
        self.held = False

    def left(self):
        return self.deadline - time.time()

    # ---- tools inside the window
    def luau(self, datamodel, name, **args):
        """Runs tools/e2e/luau/<name>.luau with ARGS; the snippet returns a table."""
        with open(os.path.join(LUAU, name + ".luau"), encoding="utf-8") as f:
            body = f.read()
        head = 'local HTTP = game:GetService("HttpService")\nlocal ARGS = HTTP:JSONDecode([==[%s]==])\n' % json.dumps(args)
        code = head + "local function main()\n" + body + '\nend\nreturn "E2E:" .. HTTP:JSONEncode(main())\n'
        path = os.path.join(self.work, name + ".luau")
        with open(path, "w", encoding="utf-8") as f:
            f.write(code)
        status, out = self.cmd("luau", self.agent, datamodel, path, timeout=150)
        at = out.find("E2E:")
        if status or at < 0:
            raise Fail("skrypt %s (%s): %s" % (name, datamodel, out[-500:]))
        text = out[at + 4:]
        # the tool may wrap the returned string in quotes and escape it
        if text.lstrip().startswith("{") or text.lstrip().startswith("["):
            try:
                return json.JSONDecoder().raw_decode(text.lstrip())[0]
            except ValueError:
                pass
        raise Fail("skrypt %s: nieczytelna odpowiedź: %s" % (name, out[-300:]))

    def call(self, tool, args):
        path = os.path.join(self.work, tool + ".json")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(args, f)
        status, out = self.cmd("call", self.agent, tool, path, timeout=200)
        if status:
            raise Fail("%s: %s" % (tool, out[-300:]))
        return out

    def walk(self, pos):
        return self.call("character_navigation", {"datamodel_type": "Client", "x": pos[0], "y": pos[1], "z": pos[2]})

    def click(self, path):
        self.call("user_mouse_input", {"datamodel_type": "Client", "actions": [
            {"action": "moveTo", "instance_path": path},
            {"action": "wait", "wait_time_ms": 200},
            {"action": "mouseButtonClick", "mouse_button": "left"},
            {"action": "wait", "wait_time_ms": 350},
        ]})

    def keys(self, actions):
        self.call("user_keyboard_input", {"datamodel_type": "Client", "actions": actions})

    def shot(self, label):
        self.shot_from(label, [])

    def shot_from(self, label, camera):
        """camera: [] for the player's view, else x y z lookx looky lookz."""
        path = os.path.join(SHOTS, "%s_%02d_%s.png" % (self.phase, len(self.shots), label))
        try:
            status, out = self.cmd("shot", self.agent, path, *camera, timeout=200)
        except Fail as e:
            status, out = 1, str(e)
        if status == 0 and os.path.exists(path):
            self.shots.append((self.phase + " " + label, path))
        else:
            self.report.add("FAIL", "zrzut " + label, out[-200:])

    # ---- one step of the report
    def step(self, name, fn, need=10):
        """OK / FAIL with reason / SKIP. Returns True only when the step passed."""
        full = "%s: %s" % (self.phase, name)
        if self.left() < need:
            self.report.add("SKIP", full, "brak czasu w oknie")
            return False
        try:
            why = fn()
            self.report.add("OK", full, why or "")
            return True
        except Skip as e:
            self.report.add("SKIP", full, str(e))
        except Fail as e:
            self.report.add("FAIL", full, str(e))
        except Abort:
            raise
        except Exception as e:  # a changed game must not crash the run
            self.report.add("FAIL", full, "błąd automatu: %r" % e)
        return False
