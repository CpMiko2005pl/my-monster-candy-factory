"""Five child bots playing 45 minutes each on the real server in Lune (tests/kids/Run.luau).

  python tools/kids.py                     5 bots x 10 seeds x 45 min, table to stdout
  python tools/kids.py --write             also refresh the generated tables in docs/DZIECI.md
  python tools/kids.py --seeds 3 --minutes 10 --bots klikacz,maluch   quicker, rougher

Raw timelines (one row per bot/seed/30 s of game time) land in tests/kids/timeline.csv.
Exit code 1 when any single run fails or a bot makes no progress at all.
"""
import argparse
import csv
import json
import os
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
ROOT = Path(__file__).resolve().parents[1]
BIN = Path(os.getenv("ROBLOX_TOOLS", ROOT.parent / "narzedzia" / "bin"))
LUNE = BIN / ("lune.exe" if os.name == "nt" else "lune")
BOTS = ["klikacz", "ulepszacz", "zbieracz", "roztargniony", "maluch"]
PHASES = [(0, 300, "0-5 min"), (300, 600, "5-10 min"), (600, 1200, "10-20 min"), (1200, 10**9, "20-45 min")]


def run_one(task):
    bot, seed, minutes = task
    cmd = [str(LUNE), "run", "tests/kids/Run.luau", bot, str(seed), str(minutes)]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, encoding="utf-8", errors="replace")
    if r.returncode:
        raise SystemExit(f"FAIL {bot} seed={seed}: {r.stdout[-500:]} {r.stderr[-500:]}")
    return json.loads(r.stdout.strip().splitlines()[-1])


def med(values):
    return statistics.median(values) if values else None


def fmt_min(seconds):
    if seconds is None:
        return "—"
    return f"{seconds / 60:.1f} min".replace(".", ",")


def phase_stats(runs):
    """Per phase: median over seeds of (worst seconds-since-new-thing, median affordable things)."""
    out = []
    for lo, hi, _ in PHASES:
        worst, afford = [], []
        for run in runs:
            rows = [r for r in run["timeline"] if lo <= r["t"] < hi]
            if rows:
                worst.append(max(r["sinceNovel"] for r in rows))
                afford.append(statistics.median(r["afford"] for r in rows))
        out.append((med(worst), med(afford)))
    return out


def summarize(runs):
    belts = [r["beltAt"] for r in runs if r["beltAt"] >= 0]
    rebirths = [r["rebirthAt"] for r in runs if r["rebirthAt"] >= 0]
    late = [r for run in runs for r in run["timeline"] if r["t"] >= 180]
    three = sum(1 for r in late if r["afford"] >= 3) / len(late) if late else 0
    return dict(
        belt=(med(belts), len(belts)),
        rebirth=(med(rebirths), len(rebirths)),
        count=med([r.get("peakCount", r["finalCount"]) for r in runs]),
        levels=med([r.get("peakLevels", r["finalLevels"]) for r in runs]),
        max_gap=med([r["maxGap"] for r in runs]),
        worst_gap=max(r["maxGap"] for r in runs),
        over30=med([r["gapsOver30"] for r in runs]),
        stuck=med([r["maxStuck"] for r in runs]),
        worst_stuck=max(r["maxStuck"] for r in runs),
        stuck_runs=sum(1 for r in runs if r["maxStuck"] > 120),
        three=three,
        novelties=med([r["novelties"] for r in runs]),
        phases=phase_stats(runs),
        factory_gap=med([factory_gap(r) for r in runs]),
        factory_gap_worst=max(factory_gap(r) for r in runs),
        factory_tail=med([factory_tail(r) for r in runs]),
        factory_tail_worst=max(factory_tail(r) for r in runs),
        stars10=med([r["starsAt10"] for r in runs if r.get("starsAt10", -1) >= 0]),
        star_first=med([r["starFirstAt"] for r in runs if r.get("starFirstAt", -1) >= 0]),
        star_first_n=sum(1 for r in runs if r.get("starFirstAt", -1) >= 0),
        star_all=med([r["starAllAt"] for r in runs if r.get("starAllAt", -1) >= 0]),
        star_all_n=sum(1 for r in runs if r.get("starAllAt", -1) >= 0),
        stuck_at=med([r["stuckAt"] for r in runs if r.get("stuckAt", -1) >= 0]),
        stuck_count=med([r["stuckCount"] for r in runs if r.get("stuckAt", -1) >= 0]),
    )


def factory_gap(run):
    """Longest wait between factory purchases of the first run, seconds of time actually spent playing (buyPresent:
    the absent child's away time is cut out), and the wait after the last one until the end of the run (tail)."""
    times = [0] + list(run.get("buyPresent", run.get("buyTimes", [])))[:24]
    return max((b - a for a, b in zip(times, times[1:])), default=0)


def factory_tail(run):
    times = list(run.get("buyPresent", run.get("buyTimes", [])))[:24]
    end = run.get("presentSeconds", run["minutes"] * 60)
    return end - times[-1] if times and len(times) < 24 else 0


def tables(summaries, seeds, minutes):
    lines = [
        f"| Bot | taśma do kasy | 1. rebirth | szczyt zakupów/poziomów w {minutes} min | najdłuższa nuda (mediana / najgorsze ziarno) | nud >30 s | najdłużej nic nie stać (mediana / najgorzej) | od 3. minuty ≥3 rzeczy w zasięgu |",
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for bot in BOTS:
        if bot not in summaries:
            continue
        s = summaries[bot]
        belt = fmt_min(s["belt"][0]) + (f" ({s['belt'][1]}/{seeds})" if s["belt"][1] < seeds else "")
        reb = fmt_min(s["rebirth"][0]) + (f" ({s['rebirth'][1]}/{seeds})" if s["rebirth"][1] < seeds else "")
        lines.append(
            f"| {bot} | {belt} | {reb} | {s['count']:.0f} / {s['levels']:.0f} | "
            f"{s['max_gap']:.0f} s / {s['worst_gap']:.0f} s | {s['over30']:.0f} | "
            f"{s['stuck']:.0f} s / {s['worst_stuck']:.0f} s | {s['three'] * 100:.0f}% próbek |"
        )
    lines += [
        "",
        "Najgorsza przerwa bez nowej rzeczy w fazie gry (mediana ziaren, s) i typowa liczba rzeczy w zasięgu portfela:",
        "",
        "| Bot | " + " | ".join(name for _, _, name in PHASES) + " |",
        "| --- | " + " | ".join("---" for _ in PHASES) + " |",
    ]
    for bot in BOTS:
        if bot not in summaries:
            continue
        cells = []
        for worst, afford in summaries[bot]["phases"]:
            cells.append("—" if worst is None else f"{worst:.0f} s / {afford:.0f}")
        lines.append(f"| {bot} | " + " | ".join(cells) + " |")
    lines += [
        "",
        "Zakupy fabryki i utknięcia (mediana ziaren):",
        "",
        "| Bot | najdłuższa przerwa między zakupami fabryki (czas gry) | czekanie po ostatnim zakupie do końca | najdłuższe utknięcie zaczyna się |",
        "| --- | --- | --- | --- |",
    ]
    for bot in BOTS:
        if bot not in summaries:
            continue
        s = summaries[bot]
        stuck = "—" if s["stuck_at"] is None else f"{fmt_min(s['stuck_at'])}, przy {s['stuck_count']:.0f} zakupach"
        lines.append(
            f"| {bot} | {s['factory_gap']:.0f} s (najgorzej {s['factory_gap_worst']:.0f} s) | "
            f"{s['factory_tail']:.0f} s (najgorzej {s['factory_tail_worst']:.0f} s) | {stuck} |"
        )
    lines += [
        "",
        "Gwiazdki (mediana ziaren; sklep kupowany od najtańszej rzeczy):",
        "",
        "| Bot | zdobyte w 10 min | pierwsza rzecz w sklepie | cały sklep |",
        "| --- | --- | --- | --- |",
    ]
    for bot in BOTS:
        if bot not in summaries:
            continue
        s = summaries[bot]
        first = "—" if s["star_first"] is None else fmt_min(s["star_first"]) + (f" ({s['star_first_n']}/{seeds})" if s["star_first_n"] < seeds else "")
        done = "—" if s["star_all"] is None else fmt_min(s["star_all"]) + (f" ({s['star_all_n']}/{seeds})" if s["star_all_n"] < seeds else "")
        stars10 = "—" if s["stars10"] is None else f"{s['stars10']:.0f}"
        lines.append(f"| {bot} | {stars10} | {first} | {done if s['star_all_n'] else 'nie w ' + str(minutes) + ' min'} |")
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seeds", type=int, default=10)
    parser.add_argument("--minutes", type=int, default=45)
    parser.add_argument("--bots", default=",".join(BOTS))
    parser.add_argument("--jobs", type=int, default=min(6, os.cpu_count() or 1))
    parser.add_argument("--write", action="store_true", help="refresh generated tables in docs/DZIECI.md")
    args = parser.parse_args()
    bots = [b for b in args.bots.split(",") if b in BOTS]
    tasks = [(bot, seed, args.minutes) for bot in bots for seed in range(1, args.seeds + 1)]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(run_one, tasks))

    out_csv = ROOT / "tests" / "kids" / "timeline.csv"
    fields = ["bot", "seed", "t", "coins", "pile", "income", "count", "levels", "afford", "sinceNovel", "belt", "rebirths", "mission"]
    with open(out_csv, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        for run in results:
            for row in run["timeline"]:
                w.writerow({"bot": run["bot"], "seed": run["seed"], **{k: row[k] for k in fields[2:]}})

    summaries = {}
    for bot in bots:
        runs = [r for r in results if r["bot"] == bot]
        if any(r.get("peakCount", r["finalCount"]) == 0 for r in runs):
            raise SystemExit(f"FAIL {bot}: a seed never bought the free first machine")
        summaries[bot] = summarize(runs)
        s = summaries[bot]
        print(
            f"{bot}: belt={fmt_min(s['belt'][0])} rebirth={fmt_min(s['rebirth'][0])} "
            f"maxGap={s['max_gap']:.0f}s stuck={s['stuck']:.0f}s stuckRuns={s['stuck_runs']} "
            f"novelties={s['novelties']:.0f} "
            f"stars={med([r['earned'] for r in runs])} spent={med([r['spent'] for r in runs])}"
        )
    text = tables(summaries, args.seeds, args.minutes)
    print()
    print(text)
    print(f"\ntimelines: {out_csv} ({len(results)} runs)")
    if args.write:
        doc = ROOT / "docs" / "DZIECI.md"
        body = doc.read_text(encoding="utf-8")
        lo = body.index("<!-- KIDS:START -->") + len("<!-- KIDS:START -->")
        hi = body.index("<!-- KIDS:END -->")
        doc.write_text(body[:lo] + "\n" + text + "\n" + body[hi:], encoding="utf-8")
        print(f"tables written to {doc}")


if __name__ == "__main__":
    main()
