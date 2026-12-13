"""Plays the second world (src/shared/Worlds/Ice) on paper and counts how many hours of NEW things it gives.

  python tools/worlds_sim.py                     report for the active and the casual player, exit code 1 on a missed target
  python tools/worlds_sim.py --events            also every new thing with its minute (active player, first seed)
  python tools/worlds_sim.py --balls 120         what if a player rolled a snowball only every 120 s

Same mechanics as tools/playtime.py and tools/recipes_sim.py (tips, Gobbler rain, walking, Golden Recipes), plus snowballs.
A new thing is something the player gets for the first time: a purchase, a monster, a snowman, a pet, a factory look
or a level of a snow recipe. Repeated runs do not count. An hour of novelty: after each new thing at most FRESH minutes
are counted, so waiting does not make the number bigger. The first world is measured with the same ruler.
"""
import argparse, json, math, os, random, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import playtime  # noqa: E402
import recipes_sim  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
ICE = os.path.join(playtime.ROOT, "src", "shared", "Worlds", "Ice")
STEP, SEEDS = 0.5, range(5)
FRESH = 15.0  # minutes
LONGEST = 240.0  # s without a purchase in the first run
GOAL = 30.0  # hours the owner wants
OLD_PETS = [("purchases", 5), ("pages", 1), ("rebirths", 1), ("pages", 2), ("rebirths", 3), ("pages", 3), ("rebirths", 5), ("pages", 4)]
# rolls: seconds between two snowballs as long as the player is waiting for coins anyway
PLAYERS = {"active": dict(rolls=45), "casual": dict(rolls=110)}


def read(name):
    with open(os.path.join(ICE, name), encoding="utf-8") as f:
        return json.load(f)


def number(file, key):
    """A bonus written as `key = 0.01` in src/shared, so this file never holds its own copy."""
    with open(os.path.join(playtime.ROOT, "src", "shared", file), encoding="utf-8") as f:
        return float(re.search(r"\b%s = ([\d.]+)" % key, f.read()).group(1))


PET_BONUS, PAGE_BONUS = number("PetConfig.luau", "bonus"), number("FeatureConfig.luau", "pageBonus")


class World:
    """One player in one world. `ice` switches on snowballs, snowmen, new pages and new pets."""

    def __init__(self, kind, seed, ice, data, feature, golden, world=None, carry=None, rolls=None):
        self.style = playtime.PLAYERS[kind]
        self.rnd = random.Random(seed)
        self.items, self.r, self.f, self.golden = data["purchases"], data["rebirth"], feature, golden
        self.ice, self.w = ice, world
        self.cap = self.r.get("rebirthCap", math.inf)  # each world caps its own rebirths
        self.rolls = rolls or PLAYERS[kind]["rolls"]
        carry = carry or {}
        self.levels = dict(carry.get("levels", {}))
        self.free = carry.get("free", 0)
        self.before = carry.get("rebirths", 0)  # rebirths of the first world, they share the recipe counter
        self.old_mult = carry.get("mult", 1.0)
        self.snow_levels = {}
        self.order, self.mode = recipes_sim.strategies(golden)[
            "szybki (po kolei)" if kind == "active" else "rowny (wszystko po trochu)"][:2]
        self.album, self.pets, self.looks = set(), set(), set()
        self.snowmen, self.progress, self.balls = 0, 0, 0
        self.seen, self.events, self.runs = set(), [], []
        self.t = self.run_start = self.last_buy = self.longest = 0.0
        self.done = 0
        self.first_run_wait = None

    def new(self, what):
        if what not in self.seen:
            self.seen.add(what)
            self.events.append((self.t / 60, what))

    def pages(self):
        return sum(all(p * 6 + i in self.album for i in range(6)) for p in range(4))

    def snow(self, name):
        for u in self.w["recipes"]:
            if u["effects"][0]["name"] == name:
                level = self.snow_levels.get(u["id"], 0)
                return u["effects"][0]["values"][level - 1] if level else 1

    def spend(self):
        self.free += recipes_sim.grant(self.golden, self.before + self.done)
        if self.ice:
            # One snow recipe per rebirth, the rest goes to the old upgrades.
            ready = [u for u in self.w["recipes"] if self.snow_levels.get(u["id"], 0) < len(u["costs"])]
            ready.sort(key=lambda u: self.snow_levels.get(u["id"], 0))
            if ready:
                level = self.snow_levels.get(ready[0]["id"], 0)
                if ready[0]["costs"][level] <= self.free:
                    self.free -= ready[0]["costs"][level]
                    self.snow_levels[ready[0]["id"]] = level + 1
                    self.new("przepis %s %d" % (ready[0]["id"], level + 1))
        old = dict(self.levels)
        self.free = recipes_sim.spend(self.golden, self.levels, self.free, self.order, self.mode)
        if not self.ice:
            for k, v in self.levels.items():
                for n in range(old.get(k, 0) + 1, v + 1):
                    self.new("przepis %s %d" % (k, n))

    def check(self, count):
        if self.ice:
            goals = [(p["goal"], p["need"], "zwierzak " + p["id"]) for p in self.w["pets"]]
            looks = self.w["looks"]
        else:
            goals = [(g, n, "zwierzak %s %d" % (g, n)) for g, n in OLD_PETS]
            looks = [1, 3, 5]
        have = dict(purchases=99 if self.done else count, rebirths=self.done, pages=self.pages(), snowmen=self.snowmen)
        for goal, need, name in goals:
            if have[goal] >= need and name not in self.pets:
                self.pets.add(name)
                self.new(name)
        for n in looks:
            if self.done >= n:
                self.new("wyglad %d" % n)

    def play(self, rebirths=None, hours=40.0, until=None):
        st, f, r = self.style, self.f, self.r
        # Bonuses earned in the first world are frozen during the first ice run, so nobody skips what is new.
        asleep = recipes_sim.effects(self.golden, {}, 0)
        fx = asleep if self.ice else recipes_sim.effects(self.golden, self.levels, self.done)
        coins = pile = fill = rain_end = 0.0

        def fresh():
            n = int(fx["startCount"])
            got = self.items[:n]
            return (n, sum(p["value"] for p in got if p["kind"] == "machine"),
                    math.prod(p["value"] for p in got if p["kind"] != "machine"))

        count, base, mult = fresh()
        ready, order_at, roll_at = st["walk"] / fx["walkSpeed"], None, 20.0
        while self.t < hours * 3600:
            self.t += STEP
            t = self.t
            bonus = fx["incomeMult"] * (self.old_mult if self.done else 1) * (1 + PET_BONUS * len(self.pets)) * (1 + PAGE_BONUS * self.pages())
            if self.ice:
                bonus *= 1 + self.w["snowmanBonus"] * self.snowmen
            rate = base * mult * (1 + r["incomeBonus"] * min(self.done, self.cap)) * bonus
            if t - STEP < rain_end:
                rate *= f["rainMultiplier"]
            pile += rate * STEP
            if rate > 0:
                fill += STEP
                if fill >= f["fillSeconds"] * fx["fillMult"] - 1e-9:
                    fill, rain_end = 0.0, max(t, rain_end) + f["rainSeconds"] + fx["rainSecondsAdd"]
            if rate > 0 and (order_at is None or t >= order_at):
                if order_at is not None and self.rnd.random() < st["tips"]:
                    coins += math.floor(rate * f["tipSeconds"] * fx["tipMult"])
                    open_ = range(24)
                    if self.ice:
                        open_ = [i for i in range(12) if self.done >= self.w["album"]["pages"][i // 6]["rebirths"]]
                    who = self.rnd.choice(list(open_))
                    self.album.add(who)
                    self.new("potwor %d" % (who + 1))
                order_at = t + self.rnd.randint(int(f["orderMin"]), int(f["orderMax"])) * fx["orderMult"]
            if t < ready:
                continue
            coins += math.floor(pile)
            pile -= math.floor(pile)
            acted = False
            if count == len(self.items):
                self.done += 1
                self.runs.append((t - self.run_start) / 60)
                if self.first_run_wait is None:
                    self.first_run_wait = self.longest
                self.run_start = t
                coins = pile = 0.0
                self.spend()
                fx = recipes_sim.effects(self.golden, self.levels, self.before + self.done)
                count, base, mult = fresh()
                self.last_buy = t
                acted = True
            else:
                p = self.items[count]
                price = math.ceil(math.ceil(p["price"] * r["priceGrowth"] ** min(self.done, self.cap)) * fx["priceMult"])
                if coins >= price:
                    coins -= price
                    count += 1
                    if p["kind"] == "machine":
                        base += p["value"]
                    else:
                        mult *= p["value"]
                    self.new("zakup %s" % p["id"])
                    self.longest = max(self.longest, t - self.last_buy)
                    self.last_buy = t
                    acted = True
                elif self.ice and rate > 0 and t >= roll_at:
                    # A full ball: the walk on the snow and the way to the oven, about 10 s at 16 studs/s.
                    s = self.w["snow"]
                    trip = (s["full"] / self.snow("snowGrowMult") + 60) / (16 * fx["walkSpeed"])
                    coins += max(s["payFloor"], math.floor(rate * s["paySeconds"] * self.snow("snowPayMult")))
                    self.balls += 1
                    self.progress += 1
                    if self.snowmen < len(self.w["snowmen"]) and self.progress >= self.w["snowmen"][self.snowmen]["balls"]:
                        self.new("balwan " + self.w["snowmen"][self.snowmen]["id"])
                        self.snowmen, self.progress = self.snowmen + 1, 0
                    roll_at = t + max(self.rolls, trip + s["regrow"] * self.snow("snowRegrowMult"))
                    ready = t + trip
                    self.check(count)
                    continue
            self.check(count)
            ready = t + (st["walk"] / fx["walkSpeed"] if acted else max(st["visit"], STEP))
            if rebirths and self.done >= rebirths:
                break
            if until and until(self):
                break
        return self

    def carry(self):
        mult = (1 + PET_BONUS * len(self.pets)) * (1 + PAGE_BONUS * self.pages())
        return dict(levels=self.levels, free=self.free, rebirths=self.done, mult=mult)


def novelty(events):
    """(hours of novelty, minute of the last new thing, longest break between new things in minutes)."""
    total = last = longest = 0.0
    for minute, _ in events:
        total += min(minute - last, FRESH)
        longest = max(longest, minute - last)
        last = minute
    return total / 60, last, longest


def mean(values):
    values = list(values)
    return sum(values) / len(values)


def no_bonus(data):
    return playtime.no_bonus(data, 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--events", action="store_true")
    ap.add_argument("--balls", type=float)
    args = ap.parse_args()
    old, feature = playtime.load()
    golden, ice, w = recipes_sim.config(), read("Purchases.json"), read("World.json")
    total_new = len(ice["purchases"]) + 12 + len(w["snowmen"]) + len(w["pets"]) + len(w["looks"]) + sum(len(u["costs"]) for u in w["recipes"])
    bad = []
    minutes, wait = no_bonus(ice)
    print("Bez zadnych premii: pierwsze przejscie %.0f min, najdluzsze czekanie %.0f s" % (minutes, wait))
    if wait > LONGEST:
        bad.append("bez premii czeka sie %.0f s" % wait)
    for kind in PLAYERS:
        first = [World(kind, s, False, old, feature, golden).play(hours=30) for s in SEEDS]
        a = [novelty(x.events) for x in first]
        opened, sims, bare = [], [], []
        for s in SEEDS:
            x = World(kind, s, False, old, feature, golden).play(rebirths=w["unlock"])
            opened.append(x.t / 3600)
            y = World(kind, s, True, ice, feature, golden, w, x.carry(), args.balls)
            sims.append(y.play(until=lambda v: len(v.seen) >= total_new))
            bare.append(World(kind, s, True, ice, feature, golden, w, None, 10**9).play(rebirths=1))
        b = [novelty(x.events) for x in sims]
        hours = mean(x[0] for x in b)
        waits = max(x.first_run_wait for x in sims)
        bare_wait = max(x.first_run_wait for x in bare)
        print("\n== gracz %s ==" % playtime.NAMES[kind])
        print("swiat 1, ta sama miara: %.1f h nowosci, ostatnia po %.1f h" % (mean(x[0] for x in a), mean(x[1] for x in a) / 60))
        print("zamrazarka otwiera sie po %.1f h gry" % mean(opened))
        print("swiat 2: %.1f h nowosci (%d nowych rzeczy), ostatnia po %.1f h w swiecie, najdluzsza przerwa miedzy nowosciami %.0f min"
              % (hours, round(mean(len(x.seen) for x in sims)), mean(x[1] for x in b) / 60, max(x[2] for x in b)))
        print("przejscia (min): " + " ".join("%.0f" % mean(x.runs[n] for x in sims) for n in range(min(len(x.runs) for x in sims))))
        print("kul oddanych: %.0f, balwanow %.0f" % (mean(x.balls for x in sims), mean(x.snowmen for x in sims)))
        print("najdluzej bez zakupu w 1. przejsciu: %.0f s (z premiami), %.0f s (bez kul i premii ze swiata 1)" % (waits, bare_wait))
        need = math.ceil((GOAL - mean(x[0] for x in a)) / hours)
        print("do %.0f h nowosci trzeba: swiat 1 + %d takich swiatow jak ten" % (GOAL, need))
        if max(waits, bare_wait) > LONGEST + playtime.PLAYERS[kind]["visit"]:
            bad.append("%s: przerwa %.0f s" % (kind, max(waits, bare_wait)))
        if args.events and kind == "active":
            for minute, what in sims[0].events:
                print("  %6.1f  %s" % (minute, what))
    for line in bad:
        print("BLAD:", line)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
