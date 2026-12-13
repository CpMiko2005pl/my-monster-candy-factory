"""Plays the game in Studio by itself and says what is broken.

  python tools/e2e.py <agent> [pc|phone|all]   (default all; windows are taken and released by the script)

One line per step: OK / FAIL / SKIP. Report and screenshot sheet: .agenci/zrzuty/e2e/.
Exit code: 0 no FAIL, 1 something failed. A run waits for a free window, so give it up to an hour.
"""
import os, sys, time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "e2e"))
sys.stdout.reconfigure(encoding="utf-8", errors="replace")

from driver import LUAU, ROOT, SHOTS, Abort, Fail, Report, Studio
from steps import WINDOWS, Game

LEAK_SECONDS = 180
PHONES = ["Samsung Galaxy A06", "iPhone 16"]


def start(studio, game, device=False):
    """Fresh build, optionally on a simulated phone, then play."""
    studio.opened = False

    def reload():
        code, out = studio.cmd("reload", studio.agent)
        if code:  # a busy machine can exceed the MCP timeout once; reload opens a closed window again
            studio.cmd("reload", studio.agent, check=True)
        studio.opened = True
        return "za drugim razem: " + out[-120:] if code else ""

    def set_device():
        got = studio.luau("Edit", "device", names=PHONES if device else None)
        if got.get("error"):
            raise Fail(got["error"])
        return "%s %sx%s" % (got["device"], got.get("width"), got.get("height")) if device else "zwykły ekran"

    def play():
        studio.cmd("play", studio.agent, check=True)
        time.sleep(3)
        return ""

    if not studio.step("przeładowanie gry", reload, 60):
        return False
    if not studio.step("ekran: " + ("telefon" if device else "komputer"), set_device) and device:
        return False
    studio.step("hak testowy (tylko w otwartym miejscu)", lambda: hook(studio, True))
    return studio.step("start gry", play, 30) and studio.step("wejście", game.enter, 20)


def hook(studio, on):
    source = None
    if on:
        with open(os.path.join(LUAU, "hook_server.luau"), encoding="utf-8") as f:
            source = f.read()
    studio.luau("Edit", "hook", source=source)
    return ""


def console(studio):
    def read():
        seen, errors, warnings = set(), [], []
        for side in ("Server", "Client"):
            for entry in studio.luau(side, "console")["entries"]:
                if entry["text"] not in seen:
                    seen.add(entry["text"])
                    (errors if entry["error"] else warnings).append(entry["text"].replace("\n", " "))
        for text in warnings:
            studio.report.add("WARN", studio.phase + ": konsola", text)
        if errors:
            raise Fail("%d błędów: %s" % (len(errors), " | ".join(errors[:6])))
        return "0 błędów, %d ostrzeżeń" % len(warnings)

    studio.step("konsola", read)


def measure(studio, seconds=4):
    client = studio.luau("Client", "measure", seconds=seconds)
    server = studio.luau("Server", "measure", seconds=0)
    return client, server


def run_pc(studio, game):
    if not start(studio, game):
        return
    studio.step("sterowanie klawiaturą", game.keyboard)
    studio.step("darmowa maszyna", lambda: game.buy(1), 40)
    studio.shot("first_machine")
    studio.step("zebranie monet", lambda: game.collect(20), 40)
    for n in range(2, 7):
        studio.step("zakup %d" % n, lambda: game.buy(n), 40)
    studio.shot("six_purchases")
    for key in WINDOWS:
        studio.step("okno " + key, lambda: game.window(key), 45)
    studio.step("układ przycisków", lambda: game.layout(False), 45)
    studio.step("nadużycia z klienta", game.hostile)
    studio.step("przyspieszenie do 24 zakupów (tylko test)", game.accelerate, 90)
    studio.step("zrzut pełnej fabryki", lambda: game.factory_shot("full_factory"))

    sample = {}

    def first():
        sample["a"], sample["at"] = measure(studio), time.time()
        c, s = sample["a"]
        if "frameAvg" not in c:
            raise Fail("brak klatek w pomiarze")
        text = "klatka śr. %.1f ms, p95 %.1f, max %.0f; render CPU %.1f ms, GPU %.1f ms; części %d (serwer %d); " \
               "pamięć Studio %s MB; obiekty %d, gui %d" % (
                   c["frameAvg"], c["frame95"], c["frameMax"], c.get("renderCpu", -1), c.get("renderGpu", -1),
                   c["parts"], s["parts"], c.get("memory"), c["objects"], c["gui"])
        if 60 < c["frameAvg"] < 70 and c["frame95"] < 72:
            text += " (okno Studio w tle ma limit 15 kl./s, czas klatki nic nie mówi o grze)"
        if c["frame95"] > 100:
            raise Fail("klatki się tną: " + text)
        return text

    studio.step("pomiar (pełna fabryka)", first, 40)
    studio.step("smakosz", game.gourmet, 45)

    def leak():
        if "a" not in sample:
            raise Fail("brak pierwszego pomiaru")
        wait = sample["at"] + LEAK_SECONDS - time.time()
        # keep enough of the window for the rebirth steps
        wait = min(wait, studio.left() - 110)
        if wait > 0:
            time.sleep(wait)
        (c1, s1), (c2, s2) = sample["a"], measure(studio)
        lines, grown = [], []
        for label, before, after in (("obiekty klienta", c1["objects"], c2["objects"]), ("gui", c1["gui"], c2["gui"]),
                                     ("obiekty serwera", s1["objects"], s2["objects"])):
            lines.append("%s %d→%d" % (label, before, after))
            if after - before > max(60, before * 0.08):
                grown.append(label)
        lines.append("pamięć %s→%s MB" % (c1.get("memory"), c2.get("memory")))
        span = time.time() - sample["at"]
        text = "po %.0f s: %s" % (span, ", ".join(lines))
        if grown:
            raise Fail("rośnie %s; %s" % (", ".join(grown), text))
        if span < LEAK_SECONDS - 5:
            raise Fail("okno za krótkie na 3 minuty; " + text)
        return text

    studio.step("wycieki (3 min)", leak, 90)
    studio.step("rebirth z potwierdzeniem", game.rebirth, 40)
    studio.step("stan po rebirth", game.after_rebirth, 30)
    def after_shot():
        if game.server().get("Rebirths") != 1:
            raise Skip("nie było rebirth")
        game.factory_shot("after_rebirth")

    studio.step("zrzut po rebirth", after_shot)
    console(studio)


def cleanup(studio):
    """Leave the window without play mode, test hook or simulated phone."""
    if not studio.held or not getattr(studio, "opened", False) or studio.left() < -30:
        return

    def restore():
        studio.cmd("stop", studio.agent)
        hook(studio, False)
        got = studio.luau("Edit", "device", names=None)
        if got["device"] != "default":
            raise Fail("symulator został na " + got["device"])
        return ""

    studio.step("sprzątanie (stop, zwykły ekran)", restore, -30)


def run_phone(studio, game):
    if not start(studio, game, device=True):
        return
    studio.shot("hud")
    studio.step("darmowa maszyna", lambda: game.buy(1), 40)
    studio.shot("first_machine")
    for key in WINDOWS:
        studio.step("okno " + key, lambda: game.window(key), 45)
    studio.step("układ przycisków", lambda: game.layout(True), 45)
    console(studio)


def phase(studio, name, minutes, body):
    studio.phase = name
    try:
        studio.take(minutes)
        body(studio, Game(studio))
    except Abort as e:
        studio.report.add("FAIL", name + ": przerwano", str(e))
    except Fail as e:
        studio.report.add("FAIL", name, str(e))
    except Exception as e:
        studio.report.add("FAIL", name, "błąd automatu: %r" % e)
    finally:
        try:
            cleanup(studio)
        except Abort as e:
            studio.report.add("FAIL", name + ": sprzątanie", str(e))
        studio.release()


def sheet(shots, path):
    from PIL import Image, ImageDraw
    if not shots:
        return False
    width, columns = 480, 4
    tiles = []
    for label, file in shots:
        image = Image.open(file).convert("RGB")
        image.thumbnail((width, width))
        tile = Image.new("RGB", (width, image.height + 18), (30, 26, 60))
        tile.paste(image, ((width - image.width) // 2, 18))
        ImageDraw.Draw(tile).text((6, 3), label, fill=(255, 255, 255))
        tiles.append(tile)
    height = max(t.height for t in tiles)
    out = Image.new("RGB", (width * columns + 4 * (columns - 1), (height + 4) * ((len(tiles) + columns - 1) // columns)))
    for i, tile in enumerate(tiles):
        out.paste(tile, ((i % columns) * (width + 4), (i // columns) * (height + 4)))
    out.save(path, quality=82)
    for _, file in shots:
        os.remove(file)
    return True


def main(argv):
    if not argv or argv[0].startswith("-") or (len(argv) > 1 and argv[1] not in ("pc", "phone", "all")):
        print(__doc__)
        return 2
    which = argv[1] if len(argv) > 1 else "all"
    report, stamp = Report(), time.strftime("%m%d_%H%M")
    studio = Studio(argv[0], report)
    try:
        if which in ("pc", "all"):
            phase(studio, "pc", 12, run_pc)
        if which in ("phone", "all"):
            phase(studio, "telefon", 8, run_phone)
    finally:
        picture = os.path.join(SHOTS, "arkusz_%s.jpg" % stamp)
        try:
            made = sheet(studio.shots, picture)
        except Exception as e:
            made = False
            report.add("FAIL", "arkusz zrzutów", repr(e))
        counts = {k: sum(1 for r in report.rows if r[0] == k) for k in ("OK", "FAIL", "SKIP", "WARN")}
        summary = "  ".join("%s %d" % kv for kv in counts.items())
        text = os.path.join(SHOTS, "raport_%s.txt" % stamp)
        with open(text, "w", encoding="utf-8") as f:
            f.write("e2e %s, %s\n" % (time.strftime("%Y-%m-%d %H:%M"), which))
            f.writelines("%-5s %s%s\n" % (s, n, "  — " + w if w else "") for s, n, w in report.rows)
            f.write(summary + "\n")
        print("\n" + summary)
        print("raport: " + os.path.relpath(text, ROOT))
        if made:
            print("arkusz: " + os.path.relpath(picture, ROOT))
    return 1 if report.failed() else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
