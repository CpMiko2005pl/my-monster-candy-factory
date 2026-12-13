"""Simulates the purchase path from src/shared/Purchases.json and flags boring gaps.

  python tools/balance.py            table of the first run + length of the first rebirths
"""
import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = json.load(open(os.path.join(ROOT, "src", "shared", "Purchases.json"), encoding="utf-8"))
WALK = 5  # seconds to collect the cash and reach the next pad
LONG_GAP = 270


def run(rebirths, bonus=1.0):
    r = DATA["rebirth"]
    rebirths = min(rebirths, r.get("rebirthCap", 1e9))
    gain = (1 + r["incomeBonus"] * rebirths) * bonus
    grow = r["priceGrowth"] ** rebirths
    add, mul, cash, clock, rows = 0.0, 1.0, 0.0, 0.0, []
    for p in sorted(DATA["purchases"], key=lambda x: x["order"]):
        rate, price = add * mul * gain, p["price"] * grow
        if price > cash and rate <= 0:
            sys.exit("soft lock at " + p["id"])
        gap = max(WALK, (price - cash) / rate if rate else 0)
        cash += rate * gap - price
        clock += gap
        if p["kind"] == "machine":
            add += p["value"]
        else:
            mul *= p["value"]
        rows.append((p, gap, clock, add * mul * gain))
    return rows


def main():
    rows = run(0)
    print("%-22s %12s %7s %8s %12s" % ("purchase", "price", "wait s", "at min", "income/s"))
    for p, gap, clock, rate in rows:
        print("%-22s %12d %7.0f %8.1f %12.0f%s" % (p["id"], p["price"], gap, clock / 60, rate,
                                                   "  <- too long" if gap > LONG_GAP else ""))
    print("bought in the first 10 min: %d" % sum(1 for r in rows if r[2] <= 600))
    print("run length in minutes by rebirth: " + ", ".join("%d: %.0f" % (n, run(n)[-1][2] / 60) for n in range(9)))
    print("first run with a 2x pass: %.0f min" % (run(0, 2)[-1][2] / 60))
    sys.exit(1 if any(r[1] > LONG_GAP for r in rows) else 0)


if __name__ == "__main__":
    main()
