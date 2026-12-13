"""The only way agents may touch Roblox Studio. One Studio, one agent at a time.

  python tools/studio.py take <agent> [minutes]   wait in the queue, then own Studio (default 8, max 15 min)
  python tools/studio.py release <agent>          stop play mode and hand Studio over
  python tools/studio.py reload <agent>           rojo build + reopen build/game.rbxl in Studio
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
import base64, glob, json, os, queue, re, subprocess, sys, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATE = os.path.join(ROOT, ".studio")
LOCK, PLAY = os.path.join(STATE, "lock.json"), os.path.join(STATE, "play.json")
USER, QUEUE = os.path.join(STATE, "USER"), os.path.join(STATE, "queue")
PLACE = os.path.join(ROOT, "build", "game.rbxl")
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

    def studios(self, tries=1):
        for i in range(tries):
            d = self.rpc("tools/call", {"name": "list_roblox_studios", "arguments": {}})
            try:
                found = json.loads(d["result"]["content"][0]["text"])["studios"]
            except (KeyError, ValueError, IndexError):
                found = []
            if found or i == tries - 1:
                return found
            time.sleep(1)

    def ours(self, tries=6):
        for s in self.studios(tries):
            if s.get("file") == "game.rbxl" or s.get("name") == "game.rbxl":
                return s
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


def user_busy(studio):
    """The owner plays when they reserved Studio, or when play mode runs and none of us started it."""
    if os.path.exists(USER):
        return True
    return bool(studio) and studio.get("mode") not in (None, "Edit") and not os.path.exists(PLAY)


def set_play(mcp, studio, on):
    if on:
        with open(PLAY, "w") as f:
            f.write("{}")
    ok, out = mcp.tool("start_stop_play", {"is_start": on}, studio, 120)
    if not on and ok and os.path.exists(PLAY):
        os.remove(PLAY)
    if on and not ok:
        os.remove(PLAY)
    return ok, text_of(out)


def take(agent, minutes):
    os.makedirs(QUEUE, exist_ok=True)
    minutes = min(15.0, minutes)
    ticket = os.path.join(QUEUE, "%d_%s" % (time.time() * 1000, re.sub(r"\W", "", agent)))
    start, told = time.time(), ""
    mcp = Mcp()
    try:
        while time.time() - start < WAIT_LIMIT:
            with open(ticket, "w") as f:
                f.write(str(time.time()))
            alive = []
            for t in sorted(os.listdir(QUEUE)):
                try:
                    if time.time() - os.path.getmtime(os.path.join(QUEUE, t)) < 60:
                        alive.append(t)
                    else:
                        os.remove(os.path.join(QUEUE, t))
                except OSError:
                    pass
            lock = read(LOCK)
            expired = lock and lock["until"] < time.time()
            if lock and lock["agent"] == agent:
                expired = True
            why = ""
            if alive and alive[0] != os.path.basename(ticket):
                why = "queue: %d before you" % alive.index(os.path.basename(ticket))
            elif lock and not expired:
                why = "held by %s for %d s more" % (lock["agent"], lock["until"] - time.time())
            else:
                studio = mcp.ours(1)
                if user_busy(studio):
                    why = "the owner is using Studio"
                else:
                    if studio and studio.get("mode") != "Edit":
                        set_play(mcp, studio, False)
                    if lock:
                        os.remove(LOCK)
                    try:
                        fd = os.open(LOCK, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
                    except FileExistsError:
                        continue
                    with os.fdopen(fd, "w") as f:
                        json.dump({"agent": agent, "until": time.time() + minutes * 60}, f)
                    print("Studio is yours, %s, for %g min" % (agent, minutes))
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
    lock = read(LOCK)
    if not lock or lock["agent"] != agent or lock["until"] < time.time():
        fail("You do not hold Studio. Run: python tools/studio.py take %s" % agent, 4)


def reload_place(mcp):
    studio = mcp.ours(3)
    if studio:
        if studio.get("mode") != "Edit":
            set_play(mcp, studio, False)
            time.sleep(2)
        mcp.tool("save_place", {}, studio)  # avoids the save prompt; the file is rebuilt right after
        ok, out = mcp.tool("close_place", {}, studio, 100)
        if not ok:
            fail("close_place: " + text_of(out))
    r = subprocess.run([ROJO, "build", ROOT, "-o", PLACE], capture_output=True, text=True)
    if r.returncode:
        fail("rojo build failed:\n" + r.stdout + r.stderr)
    empty = None
    for _ in range(10 if studio else 1):
        empty = next((s for s in mcp.studios(2) if not s.get("file") and not s.get("placeId")), None)
        if empty:
            break
        time.sleep(1)
    if empty and studio:
        ok, out = mcp.tool("open_place", {"file_path": PLACE}, empty, 120)
        if not ok:
            fail("open_place: " + text_of(out))
    else:
        subprocess.Popen([newest("RobloxStudioBeta.exe"), PLACE], creationflags=subprocess.DETACHED_PROCESS)
    if not mcp.ours(60):
        fail("Studio did not come back with game.rbxl")
    print("reloaded")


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
        return print(json.dumps({"lock": read(LOCK), "user": os.path.exists(USER), "studios": Mcp().studios(5)}, indent=1))
    if cmd == "tools":
        for t in Mcp().rpc("tools/list", {})["result"]["tools"]:
            if t["name"] in ALLOWED and (len(a) < 2 or a[1] == t["name"]):
                print(t["name"] if len(a) < 2 else json.dumps(t, indent=1))
        return
    if len(a) < 2:
        fail(__doc__)
    agent, rest = a[1], a[2:]
    if cmd == "take":
        return take(agent, float(rest[0]) if rest else 8)
    guard(agent)
    mcp = Mcp()
    studio = mcp.ours()
    if user_busy(studio):
        fail("The owner is using Studio. Stop and wait with: take", 3)
    if cmd == "release":
        if studio and studio.get("mode") != "Edit":
            set_play(mcp, studio, False)
        os.remove(LOCK)
        return print("released")
    if cmd == "reload":
        return reload_place(mcp)
    if not studio:
        fail("game.rbxl is not open in Studio. Run: reload")
    if cmd in ("play", "stop"):
        ok, out = set_play(mcp, studio, cmd == "play")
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
            name, target = rest[0], os.path.join(STATE, "call")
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
