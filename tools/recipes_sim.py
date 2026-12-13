"""Plays 15 consecutive runs (rebirths) with Golden Recipe choices, on paper.

  python tools/recipes_sim.py                  table of run lengths (minutes) per strategy, active player
  python tools/recipes_sim.py --player casual  the same for the casual player of tools/playtime.py
  python tools/recipes_sim.py --runs 20        more runs

Same mechanics as tools/playtime.py (tips, Gobbler rain, walking); upgrades come from src/shared/Recipes/Config.json.
Exit code 1 when a target is missed: runs 2-6 of the sensible strategies take 15-30 min, no run takes over 45 min,
and no combination of upgrades finishes the factory in under 8 min.
"""
import argparse, json, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import playtime  # noqa: E402

ROOT = playtime.ROOT
STEP = playtime.STEP
SEEDS = range(5)
MIN_FLOOR, SENSIBLE_LOW, SENSIBLE_HIGH, CEILING = 8.0, 15.0, 30.0, 45.0


def config():
    with open(os.path.join(ROOT, "src", "shared", "Recipes", "Config.json"), encoding="utf-8") as f:
        return json.load(f)


def grant(c, n):
    g = c["grant"]
    return min(g["cap"], g["base"] + (n - 1) // g["every"])


def effects(c, levels, granted=0):
    result = {}
    for u in c["upgrades"]:
        level = levels.get(u["id"], 0)
        for e in u["effects"]:
            result[e["name"]] = e["values"][level - 1] if level else e["base"]
    m = c["mastery"]
    result["incomeMult"] *= 1 + min(m["cap"], m["perRebirth"] * max(0, granted - m["after"]))
    return result


def spend(c, levels, free, order, mode):
    """Buys levels in `order`: depth = max one upgrade before the next, breadth = lowest level first."""
    by_id = {u["id"]: u for u in c["upgrades"]}
    while True:
        options = [i for i in order if levels.get(i, 0) < len(by_id[i]["costs"]) and by_id[i]["costs"][levels.get(i, 0)] <= free]
        if not options:
            return free
        pick = options[0] if mode == "depth" else min(options, key=lambda i: (levels.get(i, 0), order.index(i)))
        free -= by_id[pick]["costs"][levels.get(pick, 0)]
        levels[pick] = levels.get(pick, 0) + 1


def lengths(c, data, feature, kind, seed, runs, strategy, fixed=None):
    """Run lengths in minutes. strategy = (order, mode) or None; fixed = levels held from the start (all maxed)."""
    style, rnd = playtime.PLAYERS[kind], random.Random(seed)
    items, r = data["purchases"], data["rebirth"]
    levels = dict(fixed or {})
    free = 0
    fx = effects(c, levels, 0)
    coins = pile = fill = rain_end = 0.0
    done, t, run_start, out = 0, 0.0, 0.0, []

    def fresh():
        count = int(fx["startCount"])
        base = sum(p["value"] for p in items[:count] if p["kind"] == "machine")
        mult = math.prod(p["value"] for p in items[:count] if p["kind"] != "machine")
        return count, base, mult, sum(1 for p in items[:count] if p["kind"] == "machine")

    count, base, mult, machines = fresh()
    ready, next_order = float(style["walk"]) / fx["walkSpeed"], None
    while len(out) < runs and t < 20 * 3600:
        t += STEP
        rate = base * mult * (1 + r["incomeBonus"] * min(done, r.get("rebirthCap", 1e9))) * fx["incomeMult"]
        if t - STEP < rain_end:
            rate *= feature["rainMultiplier"]
        pile += rate * STEP
        if rate > 0:
            fill += STEP
            if fill >= feature["fillSeconds"] * fx["fillMult"] - 1e-9:
                fill = 0.0
                rain_end = max(t, rain_end) + feature["rainSeconds"] + fx["rainSecondsAdd"]
        if machines and (next_order is None or t >= next_order):
            if next_order is not None and rnd.random() < style["tips"]:
                coins += math.floor(rate * feature["tipSeconds"] * fx["tipMult"])
            next_order = t + rnd.randint(int(feature["orderMin"]), int(feature["orderMax"])) * fx["orderMult"]
        if t < ready:
            continue
        coins += math.floor(pile)
        pile -= math.floor(pile)
        bought = False
        if count == len(items):
            done += 1
            out.append((t - run_start) / 60)
            run_start = t
            coins = pile = 0.0
            if strategy:
                free += grant(c, done)
                free = spend(c, levels, free, *strategy)
            fx = effects(c, levels, done)
            count, base, mult, machines = fresh()
            bought = True
        else:
            p = items[count]
            price = math.ceil(math.ceil(p["price"] * r["priceGrowth"] ** min(done, r.get("rebirthCap", 1e9))) * fx["priceMult"]) if p["price"] else 0
            if coins >= price:
                coins -= price
                count += 1
                if p["kind"] == "machine":
                    base += p["value"]
                    machines += 1
                else:
                    mult *= p["value"]
                bought = True
        ready = t + (style["walk"] / fx["walkSpeed"] if bought else max(style["visit"], STEP))
    return out


def strategies(c):
    ids = [u["id"] for u in c["upgrades"]]
    speed = ["belt", "discount", "start", "tips", "window", "runner", "gobbler", "rain", "offline"]
    return {
        "szybki (po kolei)": (speed, "depth", True),
        "rowny (wszystko po trochu)": (speed, "breadth", True),
        "tylko start i taniej": (["start", "discount"] + [i for i in speed if i not in ("start", "discount")], "depth", True),
        "tylko dochod": (["belt", "tips"] + [i for i in speed if i not in ("belt", "tips")], "depth", True),
        "glupi: bez zarobku": (["offline", "rain", "gobbler", "runner", "window"] + [i for i in ids if i not in ("offline", "rain", "gobbler", "runner", "window")], "depth", False),
        "glupi: tylko pod nieobecnosc": (["offline", "rain"], "depth", False),
        "glupi: nic nie kupuje": ([], "depth", False),
    }


def average(rows):
    return [sum(col) / len(col) for col in zip(*rows)]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--player", default="active", choices=["active", "casual"])
    ap.add_argument("--runs", type=int, default=15)
    args = ap.parse_args()
    c = config()
    data, feature = playtime.load()
    bad = []
    print("Dlugosc przejsc w minutach, gracz: %s (przejscie 1 bez przepisow)" % playtime.NAMES[args.player])
    print("%-30s %s" % ("strategia", " ".join("%4d" % n for n in range(1, args.runs + 1))))
    for name, (order, mode, sensible) in strategies(c).items():
        rows = [lengths(c, data, feature, args.player, s, args.runs, (order, mode)) for s in SEEDS]
        row = average(rows)
        print("%-30s %s" % (name, " ".join("%4.0f" % m for m in row)))
        if max(row[1:]) > CEILING:
            bad.append("%s: dluzsze niz %d min (%.0f)" % (name, CEILING, max(row[1:])))
        if sensible and not all(SENSIBLE_LOW <= m <= SENSIBLE_HIGH for m in row[1:6]):
            bad.append("%s: przejscia 2-6 poza %d-%d min" % (name, SENSIBLE_LOW, SENSIBLE_HIGH))
    # The fastest case: everything maxed from the first run on, so no recipe shortage can hide a too-quick factory.
    maxed = {u["id"]: len(u["costs"]) for u in c["upgrades"]}
    rows = [lengths(c, data, feature, "active", s, args.runs, None, maxed) for s in SEEDS]
    row = average(rows)
    print("%-30s %s" % ("wszystko na maksimum od startu", " ".join("%4.0f" % m for m in row)))
    print("najkrotsze przejscie przy maksimum: %.1f min (dolna granica %.0f)" % (min(row), MIN_FLOOR))
    if min(row) < MIN_FLOOR:
        bad.append("maksimum konczy fabryke w %.1f min" % min(row))
    for single in c["upgrades"]:
        part = {single["id"]: len(single["costs"])}
        one = average([lengths(c, data, feature, "active", s, 4, None, part) for s in SEEDS])
        print("  tylko %-9s maks.: przejscia 1-4: %s" % (single["id"], " ".join("%4.1f" % m for m in one)))
    for line in bad:
        print("BLAD:", line)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
