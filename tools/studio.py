"""The only way agents may touch Roblox Studio. Up to six windows, one agent per window; the last ones open only with enough free memory.

`take` gives you a free window and every later command finds it by your name.

  python tools/studio.py take <agent> [minutes]   wait in the queue, then own one window (default 5, max 5 min)
  python tools/studio.py release <agent>          stop play mode and hand Studio over
  python tools/studio.py reload <agent>           rojo build + reopen the place in your window (opens it if missing)
  python tools/studio.py play|stop <agent>        start / stop a playtest
  python tools/studio.py log <agent> [regex]      Studio output, optionally only matching lines
  python tools/studio.py shot <agent> <out.png> [x y z  lookx looky lookz]
  python tools/studio.py luau <agent> Edit|Server|Client <file.luau>
  python tools/studio.py call <agent> <tool> <args.json>   other allowed MCP tools (mouse, keyboard, navigation)
  python tools/studio.py tools [name]             list tools / show one schema
  python tools/studio.py status
  python tools/studio.py user on|off              the owner reserves Studio for themselves

Exit codes: 0 ok, 1 error, 3 the owner is using Studio, 4 you do not hold the lock, 5 queue timeout.
"""
import base64, ctypes, glob, json, os, queue, re, shutil, subprocess, sys, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATE = os.path.join(ROOT, ".studio")
USER, QUEUE = os.path.join(STATE, "USER"), os.path.join(STATE, "queue")
SLOTS = 6
MIN_FREE_GB = 4.0  # the owner accepts running this tight
FIRST = ("klient", "serwer", "wydajnosc", "koordynator")  # whoever assembles the game skips the queue
LONG = ("testy", "wydajnosc")  # may hold a window for 12 min, others for 5
ROJO = os.environ.get("ROJO") or os.path.join(os.path.dirname(ROOT), "narzedzia", "bin", "rojo.exe")
WAIT_LIMIT = 40 * 60
# Nothing here can publish, spend Robux, upload or talk to Open Cloud.
ALLOWED = {
    "search_game_tree", "script_search", "script_read", "script_grep", "inspect_instance", "get_console_output",
    "user_mouse_input", "user_keyboard_input", "character_navigation", "screen_capture", "video_capture",
    "execute_luau", "get_studio_state", "start_stop_play", "http_get", "list_roblox_skills", "get_roblox_skill",
    "get_best_practices",
}


def fail(text, code=1):
    print(text)
    sys.exit(code)


class Slot:
    def __init__(self, n):
        tail = "" if n == 1 else str(n)
        self.n, self.file = n, "game%s.rbxl" % tail
        self.lock = os.path.join(STATE, "lock%s.json" % tail)
        self.play = os.path.join(STATE, "play%s.json" % tail)
        self.pid = os.path.join(STATE, "pid%s.json" % tail)  # the Studio process started for this window
        self.place = os.path.join(ROOT, "build", self.file)


ALL = [Slot(n + 1) for n in range(SLOTS)]


def free_gb():
    class Status(ctypes.Structure):
        _fields_ = [("size", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [
            (n, ctypes.c_ulonglong) for n in ("total", "free", "tp", "fp", "tv", "fv", "fe")]
    s = Status()
    s.size = ctypes.sizeof(s)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(s))
    return s.free / 2 ** 30


def open_windows():
    """Our place files that have a Studio window, read from window titles."""
    titles = []
    proto = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

    def each(handle, _):
        text = ctypes.create_unicode_buffer(400)
        ctypes.windll.user32.GetWindowTextW(ctypes.c_void_p(handle), text, 400)
        if text.value.endswith("- Roblox Studio"):
            titles.append(text.value)
        return True
    ctypes.windll.user32.EnumWindows(proto(each), None)
    return {s.file for s in ALL if any("\\" + s.file + " " in t or t.startswith(s.file + " ") for t in titles)}


def versions():
    return os.path.join(os.environ["LOCALAPPDATA"], "Roblox", "Versions")


def newest(exe):
    found = glob.glob(os.path.join(versions(), "version-*", exe))
    if not found:
        fail(exe + " not found")
    return max(found, key=os.path.getmtime)


class Mcp:
    def __init__(self):
        self.p = subprocess.Popen([newest("StudioMCP.exe")], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, text=True, encoding="utf-8")
        self.q, self.n = queue.Queue(), 0
        threading.Thread(target=lambda: [self.q.put(l) for l in self.p.stdout], daemon=True).start()
        self.rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                "clientInfo": {"name": "studio.py", "version": "1"}})
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def send(self, message):
        self.p.stdin.write(json.dumps(message) + "\n")
        self.p.stdin.flush()

    def rpc(self, method, params, timeout=90):
        self.n += 1
        self.send({"jsonrpc": "2.0", "id": self.n, "method": method, "params": params})
        end = time.time() + timeout
        while True:
            try:
                d = json.loads(self.q.get(timeout=max(0.1, end - time.time())))
            except queue.Empty:
                fail("MCP timeout: " + method)
            except ValueError:
                continue
            if d.get("id") == self.n and ("result" in d or "error" in d):
                return d

    def studios(self, tries=1, only=None, limit=20):
        """Windows report in one by one, some after 10 s, so wait for every open window, or just for your own (only)."""
        end = time.time() + max(limit, tries)
        while True:
            d = self.rpc("tools/call", {"name": "list_roblox_studios", "arguments": {}})
            try:
                found = json.loads(d["result"]["content"][0]["text"])["studios"]
            except (KeyError, ValueError, IndexError):
                found = []
            wanted = open_windows() & ({only.file} if only else {s.file for s in ALL})
            if wanted <= {s.get("file") for s in found} or time.time() > end:
                return found
            time.sleep(0.7)

    def sees(self, slot):
        """This window as Studio reports it right now, without waiting for the other windows."""
        d = self.rpc("tools/call", {"name": "list_roblox_studios", "arguments": {}})
        try:
            found = json.loads(d["result"]["content"][0]["text"])["studios"]
        except (KeyError, ValueError, IndexError):
            return None
        return next((s for s in found if s.get("file") == slot.file), None)

    def ours(self, slot, tries=6):
        for i in range(tries):
            for s in self.studios(only=slot):
                if s.get("file") == slot.file:
                    return s
            if i < tries - 1:
                time.sleep(1)
        return None

    def tool(self, name, args, studio=None, timeout=90):
        if studio:
            args = dict(args, studio_id=studio["id"])
        d = self.rpc("tools/call", {"name": name, "arguments": args}, timeout)
        if "error" in d:
            return False, [{"type": "text", "text": json.dumps(d["error"])}]
        return not d["result"].get("isError"), d["result"].get("content", [])


def text_of(content):
    return "\n".join(c.get("text", "") for c in content if c.get("type") == "text")


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def user_busy(studios):
    """The owner plays when they reserved Studio, or when play mode runs and none of us started it."""
    if os.path.exists(USER):
        return True
    ours = {s.file: s for s in ALL}
    for s in studios:
        if s.get("file") and s.get("mode") not in (None, "Edit"):
            if s["file"] not in ours or not os.path.exists(ours[s["file"]].play):
                return True
    return False


def set_play(mcp, studio, slot, on):
    if on:
        with open(slot.play, "w") as f:
            f.write("{}")
    ok, out = mcp.tool("start_stop_play", {"is_start": on}, studio, 120)
    if on != ok and os.path.exists(slot.play):  # failed start or successful stop
        os.remove(slot.play)
    return ok, text_of(out)


def pick(studios, agent):
    """A free window for the agent, or the reason why there is none."""
    open_files = {s.get("file") for s in studios}
    soonest, usable = None, []
    for slot in ALL:
        lock = read(slot.lock)
        if lock and lock["agent"] == agent:
            return slot, ""
        if lock and lock["until"] > time.time():
            soonest = min(soonest or lock["until"], lock["until"])
        elif slot.file in open_files:
            usable.insert(0, slot)
        elif free_gb() >= MIN_FREE_GB:
            usable.append(slot)
    if usable:
        return usable[0], ""
    return None, "all windows busy for %d s more" % ((soonest or time.time()) - time.time())


def take(agent, minutes):
    os.makedirs(QUEUE, exist_ok=True)
    minutes = min(12.0 if agent.lower() in LONG else 5.0, minutes)
    ticket = os.path.join(QUEUE, "%d_%s" % (time.time() * 1000, re.sub(r"\W", "", agent)))
    start, told = time.time(), ""
    mcp = Mcp()
    try:
        while time.time() - start < WAIT_LIMIT:
            with open(ticket, "w") as f:
                f.write(str(time.time()))
            alive = []
            for t in sorted(os.listdir(QUEUE), key=lambda n: (n.split("_")[-1].lower() not in FIRST, n)):
                try:
                    if time.time() - os.path.getmtime(os.path.join(QUEUE, t)) < 60:
                        alive.append(t)
                    else:
                        os.remove(os.path.join(QUEUE, t))
                except OSError:
                    pass
            why = ""
            if alive and alive[0] != os.path.basename(ticket):
                why = "queue: %d before you" % alive.index(os.path.basename(ticket))
            else:
                studios = mcp.studios(3, limit=3)
                if user_busy(studios):
                    why = "the owner is using Studio"
                else:
                    slot, why = pick(studios, agent)
                    if slot:
                        studio = next((s for s in studios if s.get("file") == slot.file), None)
                        if studio and studio.get("mode") != "Edit":
                            set_play(mcp, studio, slot, False)
                        if os.path.exists(slot.lock):
                            os.remove(slot.lock)
                        try:
                            fd = os.open(slot.lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
                        except FileExistsError:
                            continue
                        with os.fdopen(fd, "w") as f:
                            json.dump({"agent": agent, "until": time.time() + minutes * 60}, f)
                        print("Studio window %d is yours, %s, for %g min%s" % (
                            slot.n, agent, minutes, "" if studio else ". It is closed: start with reload"))
                        return
            if why.split(" for ")[0] != told:
                told = why.split(" for ")[0]
                print("waiting: " + why, flush=True)
            time.sleep(4)
    finally:
        if os.path.exists(ticket):
            os.remove(ticket)
    fail("queue timeout", 5)


def guard(agent):
    for slot in ALL:
        lock = read(slot.lock)
        if lock and lock["agent"] == agent and lock["until"] > time.time():
            return slot
    fail("You do not hold Studio. Run: python tools/studio.py take %s" % agent, 4)


def window_pids():
    """{title: pid} of every visible Studio main window."""
    found = {}
    proto = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

    def each(handle, _):
        handle = ctypes.c_void_p(handle)
        text = ctypes.create_unicode_buffer(400)
        ctypes.windll.user32.GetWindowTextW(handle, text, 400)
        if text.value.endswith("Roblox Studio") and ctypes.windll.user32.IsWindowVisible(handle):
            pid = ctypes.c_ulong()
            ctypes.windll.user32.GetWindowThreadProcessId(handle, ctypes.byref(pid))
            found[pid.value] = (text.value, handle.value)
        return True
    ctypes.windll.user32.EnumWindows(proto(each), None)
    return found


def close_window(slot):
    """Ends only the Studio process that shows this slot's place, or the one we started for it that lost its place."""
    known = read(slot.pid) or {}
    for pid, (title, handle) in window_pids().items():
        mine = title.lower().startswith(slot.place.lower() + " ")  # full path: never another project's game.rbxl
        orphan = title == "Roblox Studio" and known.get("pid") == pid
        if not (mine or orphan):
            continue
        ctypes.windll.user32.PostMessageW(ctypes.c_void_p(handle), 0x10, 0, 0)
        process = ctypes.windll.kernel32.OpenProcess(0x100001, False, pid)  # SYNCHRONIZE | TERMINATE
        if process:
            if ctypes.windll.kernel32.WaitForSingleObject(process, 8000) != 0:
                ctypes.windll.kernel32.TerminateProcess(process, 0)
                ctypes.windll.kernel32.WaitForSingleObject(process, 5000)
            ctypes.windll.kernel32.CloseHandle(process)


def reload_place(mcp, slot):
    """Restarts only this window, so a slow Studio never holds up the others."""
    fresh = slot.place + ".new.rbxl"
    r = subprocess.run([ROJO, "build", ROOT, "-o", fresh], capture_output=True, text=True)
    if r.returncode:
        fail("rojo build failed:\n" + r.stdout + r.stderr)
    for attempt in range(2):
        try:
            studio = mcp.sees(slot)
            if studio:
                if studio.get("mode") != "Edit":
                    set_play(mcp, studio, slot, False)
                mcp.tool("save_place", {}, studio, 15)  # avoids the save prompt; the file is replaced right after
        except SystemExit:
            print("the old window did not answer, restarting it")
        close_window(slot)
        shutil.copyfile(fresh, slot.place)
        started = subprocess.Popen([newest("RobloxStudioBeta.exe"), slot.place], creationflags=subprocess.DETACHED_PROCESS)
        with open(slot.pid, "w") as f:
            json.dump({"pid": started.pid}, f)
        end = time.time() + 60
        while time.time() < end:
            if mcp.sees(slot):
                print("reloaded")
                return
            time.sleep(1)
    fail("Studio did not come back with " + slot.file)


def main(a):
    if not a:
        fail(__doc__)
    cmd = a[0]
    os.makedirs(STATE, exist_ok=True)
    if cmd == "user":
        if a[1:] == ["on"]:
            open(USER, "w").close()
        elif os.path.exists(USER):
            os.remove(USER)
        return print("Studio reserved for the owner" if os.path.exists(USER) else "Studio open for agents")
    if cmd == "status":
        return print(json.dumps({"windows": {s.n: read(s.lock) for s in ALL}, "user": os.path.exists(USER),
                                 "waiting": sorted(os.listdir(QUEUE)) if os.path.isdir(QUEUE) else [],
                                 "studios": [(s.get("file"), s.get("mode")) for s in Mcp().studios(5)]}, indent=1))
    if cmd == "tools":
        for t in Mcp().rpc("tools/list", {})["result"]["tools"]:
            if t["name"] in ALLOWED and (len(a) < 2 or a[1] == t["name"]):
                print(t["name"] if len(a) < 2 else json.dumps(t, indent=1))
        return
    if len(a) < 2:
        fail(__doc__)
    agent, rest = a[1], a[2:]
    if cmd == "take":
        return take(agent, float(rest[0]) if rest else 5)
    slot = guard(agent)
    mcp = Mcp()
    if cmd == "reload":
        if user_busy(mcp.studios(only=slot)):
            fail("The owner is using Studio. Stop and wait with: take", 3)
        return reload_place(mcp, slot)
    studio = mcp.ours(slot)
    if user_busy(mcp.studios(only=slot)):
        fail("The owner is using Studio. Stop and wait with: take", 3)
    if cmd == "release":
        if studio and studio.get("mode") != "Edit":
            set_play(mcp, studio, slot, False)
        os.remove(slot.lock)
        return print("released")
    if not studio:
        fail(slot.file + " is not open in Studio. Run: reload")
    if cmd in ("play", "stop"):
        ok, out = set_play(mcp, studio, slot, cmd == "play")
    elif cmd == "log":
        ok, content = mcp.tool("get_console_output", {}, studio)
        out = text_of(content)
        if rest:
            out = "\n".join(l for l in out.splitlines() if re.search(rest[0], l))
    elif cmd == "luau":
        with open(rest[1], encoding="utf-8") as f:
            ok, content = mcp.tool("execute_luau", {"code": f.read(), "datamodel_type": rest[0]}, studio)
        out = text_of(content)
    elif cmd in ("shot", "call"):
        if cmd == "shot":
            args = {"capture_id": "ScreenCapture_1"}
            if len(rest) >= 7:
                v = [float(x) for x in rest[1:7]]
                args.update(camera_position=v[:3], look_at_position=v[3:])
            name, target = "screen_capture", os.path.abspath(rest[0])
        else:
            name, target = rest[0], os.path.join(STATE, "call%d" % slot.n)
            if name not in ALLOWED:
                fail(name + " is not allowed in this project")
            with open(rest[1], encoding="utf-8") as f:
                args = json.load(f)
        ok, content = mcp.tool(name, args, studio, 180)
        out = text_of(content)
        for c in content:
            if c.get("type") == "image":
                with open(target if cmd == "shot" else target + ".png", "wb") as f:
                    f.write(base64.b64decode(c["data"]))
                out += "\nsaved " + (target if cmd == "shot" else target + ".png")
    else:
        fail(__doc__)
    print(out)
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    main(sys.argv[1:])
