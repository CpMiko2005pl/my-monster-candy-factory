"""Simulates the purchase path from src/shared/Purchases.json and flags boring gaps.

  python tools/balance.py            table of the first run + length of the first rebirths (income x ACTIVE)
"""
import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = json.load(open(os.path.join(ROOT, "src", "shared", "Purchases.json"), encoding="utf-8"))
WALK = 5  # seconds to collect the cash and reach the next pad
LONG_GAP = 270
# Clicking, surprises, tips and rain together, as in tools/levels_sim.py: machine levels are priced for this.
ACTIVE = 1.8


def run(rebirths, bonus=1.0):
    """Active player without other bonuses: buys the next pad when he can, otherwise the machine level that pays
    back soonest (within 1.5x the wait for the pad plus 20 s), up to 5 levels of it every 4 s."""
    r, L = DATA["rebirth"], DATA.get("levels")
    rebirths = min(rebirths, r.get("rebirthCap", 1e9))
    gain = (1 + r["incomeBonus"] * rebirths) * bonus
    grow = r["priceGrowth"] ** rebirths
    items = sorted(DATA["purchases"], key=lambda x: x["order"])
    lv = [1] * len(items)

    def factor(i, level):
        if not L:
            return 1.0 if items[i]["kind"] == "machine" else 0.0
        m = 2 ** sum(level >= x for x in L["marks"])
        return (1 + L["step"] * (level - 1)) * m if items[i]["kind"] == "machine" else L["gateStep"] * (level - 1) * m

    def rate(n, levels):
        add = sum(items[i]["value"] * factor(i, levels[i]) for i in range(n) if items[i]["kind"] == "machine")
        mul, pool = 1.0, 0.0
        for i in range(n):
            if items[i]["kind"] != "machine":
                mul *= items[i]["value"]
                pool += factor(i, levels[i])
        return add * mul * (1 + pool) * gain

    cash, clock, last, rows, n = 0.0, 0.0, 0.0, [], 0
    while n < len(items):
        p = items[n]
        price = p["price"] * grow
        now = rate(n, lv)
        if price > cash and now <= 0:
            sys.exit("soft lock at " + p["id"])
        if cash >= price and clock - last >= WALK:
            cash -= price
            n += 1
            rows.append((p, clock - last, clock, rate(n, lv)))
            last = clock
            continue
        step = 1.0
        if L and n:
            wait = max(0.0, (price - cash) / now)
            best = None
            for i in range(n):
                if lv[i] >= max(L["per"], min(L["max"], L["per"] * (n - i))):
                    continue
                cost = items[i]["level"] * L["growth"] ** (lv[i] - 1)
                lv[i] += 1
                pay = cost / max(1e-12, rate(n, lv) - now)
                lv[i] -= 1
                if cost <= cash and pay <= 1.5 * wait + 20 and (best is None or pay < best[0]):
                    best = (pay, i, cost)
            if best:
                i, k = best[1], 0
                cap = max(L["per"], min(L["max"], L["per"] * (n - i)))
                while k < 5 and lv[i] < cap and items[i]["level"] * L["growth"] ** (lv[i] - 1) <= cash:
                    cash -= items[i]["level"] * L["growth"] ** (lv[i] - 1)
                    lv[i] += 1
                    k += 1
                step = 4.0
        cash += now * step
        clock += step
    return rows


def main():
    rows = run(0, ACTIVE)
    print("%-22s %12s %7s %8s %12s" % ("purchase", "price", "wait s", "at min", "income/s"))
    for p, gap, clock, rate in rows:
        print("%-22s %12d %7.0f %8.1f %12.0f%s" % (p["id"], p["price"], gap, clock / 60, rate,
                                                   "  <- too long" if gap > LONG_GAP else ""))
    print("bought in the first 10 min: %d" % sum(1 for r in rows if r[2] <= 600))
    print("run length in minutes by rebirth: " + ", ".join("%d: %.0f" % (n, run(n, ACTIVE)[-1][2] / 60) for n in range(9)))
    print("first run with a 2x pass: %.0f min" % (run(0, 2 * ACTIVE)[-1][2] / 60))
    sys.exit(1 if any(r[1] > LONG_GAP for r in rows) else 0)


if __name__ == "__main__":
    main()
