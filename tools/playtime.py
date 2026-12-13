"""Plays the game on paper as three kinds of player, with gourmet tips and the Glutton's 2x rain.

  python tools/playtime.py                       current numbers from src/shared
  python tools/playtime.py --scale 2 --from 13   what if purchases 13+ cost twice as much
  python tools/playtime.py --wait 260            reprice purchases 13+ to an even wait (s, no bonuses)
  --tip 15  --rain 1.5  --rain-seconds 90        what if the bonuses were different
  --search                                       find price multipliers that hit 35-40 min

Not modelled: passes, album pages, daily gift, offline income.
"""
import argparse, json, math, os, random, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STEP = 0.5
SEEDS = range(5)
PAUSE = 240  # longest acceptable time without anything new
REBIRTHS = 5

# visit: seconds between trips to the pads (0 = always there), walk: seconds per purchase,
# tips: share of gourmet orders served, keen: seconds of active play before walking away
PLAYERS = {
    "active": dict(visit=0, walk=5, tips=1.0, keen=math.inf),
    "casual": dict(visit=30, walk=8, tips=0.5, keen=math.inf),
    # Roblox disconnects after 20 idle minutes, so this one comes back every 10.
    "idle": dict(visit=600, walk=5, tips=1.0, keen=300),
}
NAMES = {"active": "aktywny", "casual": "zwykly", "idle": "zostawia wlaczona"}


def load():
    with open(os.path.join(ROOT, "src", "shared", "Purchases.json"), encoding="utf-8") as f:
        data = json.load(f)
    with open(os.path.join(ROOT, "src", "shared", "FeatureConfig.luau"), encoding="utf-8") as f:
        text = f.read()
    feature = {k: float(v) for k, v in re.findall(r"\b(\w+) = ([\d.]+),", text)}
    data["purchases"].sort(key=lambda p: p["order"])
    return data, feature


def scaled(data, scale, first):
    items = [
        dict(p, price=round(p["price"] * scale) if p["order"] >= first else p["price"]) for p in data["purchases"]
    ]
    return dict(data, purchases=items)


def flattened(data, wait, first=13):
    """Reprices purchases from `first` on so that without bonuses each takes `wait` seconds."""
    items, add, mult = [], 0.0, 1.0
    for p in data["purchases"]:
        if p["order"] >= first:
            price = add * mult * wait
            unit = 10 ** max(int(math.log10(price)) - 1, 0)
            p = dict(p, price=int(round(price / unit) * unit))
        items.append(p)
        if p["kind"] == "machine":
            add += p["value"]
        else:
            mult *= p["value"]
    return dict(data, purchases=items)


def play(data, feature, kind, seed, rebirths=REBIRTHS, horizon=3600):
    """Returns (events, rebirth_times); events = [(time, rebirth, purchase number)]."""
    style, rnd = PLAYERS[kind], random.Random(seed)
    items = data["purchases"]
    r = data["rebirth"]
    coins = pile = fill = rain_end = 0.0
    count = done = 0
    base, mult, machines = 0.0, 1.0, 0
    ready, next_order, t = float(style["walk"]), None, 0.0
    events, marks = [], []
    while t < 12 * 3600 and (t < horizon or done < rebirths):
        t += STEP
        rate = base * mult * (1 + r["incomeBonus"] * min(done, r.get("rebirthCap", 1e9)))
        if t - STEP < rain_end:
            rate *= feature["rainMultiplier"]
        pile += rate * STEP
        if rate > 0:
            # Gobbler.feed counts sales in seconds of the current rate.
            fill += STEP
            if fill >= feature["fillSeconds"] - 1e-9:
                fill = 0.0
                rain_end = max(t, rain_end) + feature["rainSeconds"]
        away = t > style["keen"]
        if machines and (next_order is None or t >= next_order):
            if next_order is not None and not away and rnd.random() < style["tips"]:
                coins += math.floor(rate * feature["tipSeconds"])
            next_order = t + rnd.randint(int(feature["orderMin"]), int(feature["orderMax"]))
        if t < ready:
            continue
        visit = style["visit"] if away or kind != "idle" else 0
        coins += math.floor(pile)
        pile -= math.floor(pile)
        bought = False
        if count == len(items):
            done += 1
            marks.append(t)
            events.append((t, done, 0))
            coins = pile = 0.0
            count, base, mult, machines = 0, 0.0, 1.0, 0
            bought = True
        else:
            p = items[count]
            price = math.ceil(p["price"] * r["priceGrowth"] ** min(done, r.get("rebirthCap", 1e9))) if p["price"] else 0
            if coins >= price:
                coins -= price
                count += 1
                if p["kind"] == "machine":
                    base += p["value"]
                    machines += 1
                else:
                    mult *= p["value"]
                events.append((t, done, count))
                bought = True
        # Keep buying while something is affordable, otherwise wait for the next visit.
        ready = t + (style["walk"] if bought else max(visit, STEP))
    return events, marks


def gaps(events, horizon, rebirths=REBIRTHS):
    """Waits over PAUSE seconds within the first hour or the first `rebirths` runs."""
    result, last = [], 0.0
    for t, run, number in events:
        if (last < horizon or run < rebirths or (run == rebirths and number == 0)) and t - last > PAUSE:
            result.append((t - last, last, run, number))
        last = t
    return result


def first_rebirth(data, feature, kind):
    return sum(play(data, feature, kind, s, 1, 0)[1][0] for s in SEEDS) / len(SEEDS) / 60


def no_bonus(data, rebirths=0, walk=5):
    """The model of tools/balance.py: (run length in minutes, longest wait in seconds)."""
    r = data["rebirth"]
    rebirths = min(rebirths, r.get("rebirthCap", 1e9))
    add, mult, cash, clock, worst = 0.0, 1.0, 0.0, 0.0, 0.0
    for p in data["purchases"]:
        rate = add * mult * (1 + r["incomeBonus"] * rebirths)
        price = p["price"] * r["priceGrowth"] ** rebirths
        gap = max(walk, (price - cash) / rate if rate else 0)
        cash += rate * gap - price
        clock, worst = clock + gap, max(worst, gap)
        if p["kind"] == "machine":
            add += p["value"]
        else:
            mult *= p["value"]
    return clock / 60, worst


def describe(data, run, number):
    if number == 0:
        return "rebirth %d" % run
    return "%s (przejscie %d, zakup %d)" % (data["purchases"][number - 1]["id"], run + 1, number)


def report(data, feature):
    for kind in PLAYERS:
        results = [play(data, feature, kind, s) for s in SEEDS]
        print("\n== %s ==" % NAMES[kind])
        times = []
        for n in range(REBIRTHS):
            reached = [m[n] for _, m in results if len(m) > n]
            times.append("%.0f" % (sum(reached) / len(reached) / 60) if len(reached) == len(results) else "-")
        print("rebirth 1-%d w minucie: %s" % (REBIRTHS, ", ".join(times)))
        hour = sum(sum(1 for e in ev if e[0] <= 3600 and e[2]) for ev, _ in results) / len(results)
        ten = sum(sum(1 for e in ev if e[0] <= 600 and e[2]) for ev, _ in results) / len(results)
        print("zakupy: %.0f w 10 min, %.0f w godzine" % (ten, hour))
        # The seed with the most gaps; seeds differ only by gourmet timing.
        found = max((gaps(events, 3600) for events, _ in results), key=len)
        print("przerwy ponad %d min: %d" % (PAUSE // 60, len(found)))
        for length, start, run, number in found[:12]:
            print("  %4.1f min od %5.1f min, do: %s" % (length / 60, start / 60, describe(data, run, number)))
        if len(found) > 12:
            longest = max(found)
            print("  ... i %d dalszych, najdluzsza %.1f min" % (len(found) - 12, longest[0] / 60))


def search(data, feature):
    print("od  mnoznik  1.rebirth aktywny/zwykly/idle  przerwy akt./zwykly  bez bonusow: min, najdl. s")
    for first in (9, 11, 13, 15, 17, 19):
        low, high = 1.0, 8.0
        for _ in range(12):
            mid = (low + high) / 2
            if first_rebirth(scaled(data, mid, first), feature, "active") < 37:
                low = mid
            else:
                high = mid
        scale = round(high, 2)
        d = scaled(data, scale, first)
        minutes = [first_rebirth(d, feature, k) for k in PLAYERS]
        worst = []
        for kind in ("active", "casual"):
            found = gaps(play(d, feature, kind, 0)[0], 3600)
            worst.append("%d/%.1f" % (len(found), max(found)[0] / 60 if found else 0))
        print(
            "%2d  x%-6.2f %5.1f / %5.1f / %5.1f          %-8s %-8s     %5.1f, %4.0f"
            % (first, scale, *minutes, *worst, *no_bonus(d))
        )


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--scale", type=float, default=1.0)
    ap.add_argument("--from", dest="first", type=int, default=13)
    ap.add_argument("--wait", type=float)
    ap.add_argument("--tip", type=float)
    ap.add_argument("--rain", type=float)
    ap.add_argument("--rain-seconds", type=float)
    ap.add_argument("--search", action="store_true")
    args = ap.parse_args()
    data, feature = load()
    for key, value in (("tipSeconds", args.tip), ("rainMultiplier", args.rain), ("rainSeconds", args.rain_seconds)):
        if value is not None:
            feature[key] = value
    data = scaled(data, args.scale, args.first)
    if args.wait:
        data = flattened(data, args.wait, args.first)
        print("ceny od zakupu %d: %s" % (args.first, ", ".join("%s=%d" % (p["id"], p["price"]) for p in data["purchases"][args.first - 1 :])))
    if args.search:
        search(data, feature)
        return
    report(data, feature)
    print("\nbez bonusow (tools/balance.py): 1. rebirth %.0f min, najdluzsze czekanie %.0f s" % no_bonus(data))


if __name__ == "__main__":
    main()
