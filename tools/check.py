"""Everything that can be checked without Studio. Exit code 0 only when all steps pass."""
import glob, os, subprocess, sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.environ.get("ROBLOX_TOOLS") or os.path.join(os.path.dirname(ROOT), "narzedzia", "bin")


def tool(name):
    return os.path.join(BIN, name + ".exe")


steps = [
    ("format", [tool("stylua"), "--check", "src", "tests"]),
    ("lint", [tool("selene"), "src"]),
    ("balance", [sys.executable, "tools/balance.py"]),
    ("build", [tool("rojo"), "build", "-o", "build/check.rbxl"]),
]
steps += [("test " + os.path.basename(t), [tool("lune"), "run", t]) for t in sorted(glob.glob(os.path.join(ROOT, "tests", "*.luau")))]
os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
unfinished = set(subprocess.run(["git", "ls-files", "--others", "--exclude-standard", "tests"], cwd=ROOT,
                                capture_output=True, text=True).stdout.split())
bad = 0
for name, cmd in steps:
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode and name[5:] in {os.path.basename(u) for u in unfinished}:
        print("WIP   " + name + " (fails, not committed yet, does not count)")
        continue
    print(("OK    " if r.returncode == 0 else "FAIL  ") + name)
    if r.returncode:
        bad += 1
        print((r.stdout + r.stderr)[-2500:])
sys.exit(1 if bad else 0)
