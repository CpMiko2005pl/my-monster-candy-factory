"""Run independent Lune VMs, retaining the seed and shrinking a failing action sequence."""
import argparse
import itertools
import json
import os
from pathlib import Path
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor

ROOT = Path(__file__).resolve().parents[1]
BIN = Path(os.getenv("ROBLOX_TOOLS", ROOT.parent / "narzedzia" / "bin"))
LUNE = BIN / ("lune.exe" if os.name == "nt" else "lune")
ROUNDS = 1080


def ranges(actions):
    groups = itertools.groupby(enumerate(actions), lambda pair: pair[1] - pair[0])
    result = []
    for _, group in groups:
        ids = [v for _, v in group]
        result.append(f"{ids[0]}-{ids[-1]}")
    return ",".join(result) or "none"


def execute(seed, selected=None, trace=False):
    cmd = [LUNE, "run", "tests/soak/Run.luau", str(seed), str(ROUNDS)]
    if selected is not None:
        cmd.append(selected)
    result = subprocess.run(cmd, cwd=ROOT, capture_output=True, encoding="utf-8", errors="replace")
    if trace:
        for line in result.stdout.splitlines():
            if line.startswith("action "):
                print(line)
    if result.returncode:
        return None, result.stdout + result.stderr
    return json.loads(result.stdout.splitlines()[-1]), ""


def failure(log):
    return re.search(r"FAIL (\d+) (\d+) (\d+) (\d+) (.+)", log)


def shrink(seed, log, exact):
    match = failure(log)
    if not match:
        print(f"seed={seed} initialization failure", log)
        return
    _, number, player, action, reason = match.groups()
    end = max(0, (int(number) - 1) * 6 + int(player))
    signature = reason.split(" expected ")[0]
    print(f"seed={seed} round={number} player={player} roll={action} {reason}", flush=True)

    def repeats(ids):
        test = failure(execute(seed, ranges(ids))[1])
        return test and test[5].split(" expected ")[0] == signature

    source = list(range(1, end + 1))
    if not repeats(source):
        print("The original failure did not recur with selection enabled.", flush=True)
        return
    ids = source
    width = len(ids)
    while width:
        i = 0
        while i < len(ids):
            trial = ids[:i] + ids[i + width:]
            if repeats(trial):
                ids = trial
                i = 0
            else:
                i += width
        width //= 2
    print(f"seed={seed} reduced={len(ids)} --seed {seed} --keep {ranges(ids)}", flush=True)
    execute(seed, ranges(ids), trace=True)
    if exact:
        for length in range(len(ids)):
            for trial in itertools.combinations(source, length):
                if repeats(trial):
                    print(f"shortest --seed {seed} --keep {ranges(trial)}")
                    execute(seed, ranges(trial), trace=True)
                    return
        print("shortest confirmed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=int)
    parser.add_argument("--keep", help="replay selected action ranges, numbering from 1")
    parser.add_argument("--fast", action="store_true", help="skip exhaustive shortest proof after reduction")
    parser.add_argument("--jobs", type=int, default=min(6, os.cpu_count() or 1))
    args = parser.parse_args()
    if args.seed is not None and not 1 <= args.seed < 2147483647:
        parser.error("seed must be between 1 and 2147483646")
    if args.keep and not args.seed:
        parser.error("--keep requires --seed")
    if args.keep and not re.fullmatch(r"none|\d+-\d+(,\d+-\d+)*", args.keep):
        parser.error("example: --keep 1-3,7-7")
    seeds = [args.seed] if args.seed else range(1, 201)
    rows = []
    failed = []
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for seed, (stats, log) in zip(seeds, pool.map(lambda s: execute(s, args.keep, bool(args.keep)), seeds)):
            if log:
                print(seed, log if args.keep else log.splitlines()[0], flush=True)
                failed.append((seed, log))
            else:
                stats["seed"] = seed
                rows.append(stats)
            if seed % 20 == 0:
                print(f"{seed} completed", flush=True)
    if rows:
        sums = ("calls writes errors delays suspended grants replays rain gifts holiday codes quests "
                "buys collections tips upgrades pets rebirths joins blocks crashes loss rollback "
                "lostBuys lostRebirths").split()
        totals = {k: sum(row.get(k, 0) for row in rows) for k in sums}
        peaks = {k: max(row[k] for row in rows) for k in
                 "peak budget commitPeak commitBudget loss age history retained crashRefs".split()}
        worst = {k: max(rows, key=lambda row: row[k])["seed"] for k in peaks}
        means = {k: [round(sum(col)/len(rows), 2) for col in zip(*(row[k] for row in rows))]
                 for k in ("heap", "tables")}
        print(json.dumps(dict(passed=len(rows), totals=totals, maxima=peaks, means=means, seeds=worst,
                              over=sum(row["budget"] > 1 for row in rows)), indent=2))
    if failed:
        if not args.keep:
            for seed, log in failed:
                shrink(seed, log, not args.fast)
        raise SystemExit(1)


if __name__ == "__main__":
    main()
