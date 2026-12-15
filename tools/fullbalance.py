"""Plays the whole game on paper with every bonus switched on at once. Reads the real config files.

  python tools/fullbalance.py                      table for the files as they are
  python tools/fullbalance.py --set purchases.rebirth.priceGrowth=1.15 --set catalog.large.minutes=30
  python tools/fullbalance.py --quote-floor reset  what if the pack quote floor were cleared on rebirth
  python tools/fullbalance.py --runs 8 --seeds 2   quicker, rougher

Players: casual, active, active with 3 friends, payer (all passes, shop when stuck), payer without packs,
and a free player who comes back once a day for 20 minutes for 2 weeks.
Bonuses: rebirth, Golden Recipes (incl. mastery), pets, album, friends, 2x pass, VIP, Gobbler rain (paid and free),
gourmet tips, daily gift, holiday calendar, daily quests, offline income, coin packs.
--set takes group.path=value, groups: purchases (rebirth.*, <order>.price), feature, recipes, pets, social, benefits,
catalog.<id>.minutes. Exit code 1 when a target is missed.
"""
import argparse, json, math, os, random, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import playtime  # noqa: E402
import recipes_sim  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
ROOT = playtime.ROOT
SHARED = os.path.join(ROOT, "src", "shared")
MAX_INT = 2.0**53 - 1
# Seed noise of a 5-run average is about 0.5 min and the casual player looks at the pads only every `visit` seconds,
# so the payer's shortest run may be 0.5 min under the floor and the casual player's wait one visit over the limit.
# Targets (minutes): first rebirth of the active player (casual at most CASUAL_HIGH), shortest run at all, free player's longest wait, payer speed-up.
FIRST_LOW, FIRST_HIGH, RUN_FLOOR, STAND_STILL, PAYER_MAX = 30.0, 40.0, 8.0, 240.0, 2.5
CASUAL_HIGH = 50.0

# click / surprise: average income share from tapping (server cap 40%, Frenzy up to 3x for 12 s) and from
# surprises (server cap 20%) while the player is online. Assumed behaviour, not data. level_gap: seconds per
# level buying moment (one machine, up to 5 levels); the casual player buys everything worth it at each visit.
PROFILES = {
    "casual": dict(name="zwykly", visit=30, walk=8, tips=0.5, strat="rowny", click=1.05, surprise=1.05, level_gap=30, level_items=99),
    "active": dict(name="aktywny", visit=0, walk=5, tips=1.0, strat="szybki", click=1.3, surprise=1.15, level_gap=4, level_items=1),
    "friends": dict(name="aktywny+3 znajomych", visit=0, walk=5, tips=1.0, strat="szybki", friends=3, click=1.3, surprise=1.15, level_gap=4, level_items=1),
    "payer": dict(name="placacy (wszystko)", visit=0, walk=5, tips=1.0, strat="szybki", passes=True, peek=120, shop=("rain", "small", "large"), click=1.3, surprise=1.15, level_gap=4, level_items=1),
    "payer_np": dict(name="placacy bez paczek", visit=0, walk=5, tips=1.0, strat="szybki", passes=True, peek=120, shop=("rain",), click=1.3, surprise=1.15, level_gap=4, level_items=1),
    # Opens the shop right after each rebirth and buys both packs: shows what the saved quote floor is worth.
    "payer_start": dict(name="placacy: paczki od razu", visit=0, walk=5, tips=1.0, strat="szybki", passes=True, peek=120, start_shop=("small", "large"), click=1.3, surprise=1.15, level_gap=4, level_items=1),
    "daily": dict(name="raz dziennie 20 min", visit=0, walk=5, tips=1.0, strat="szybki", sessions=14, length=1200, click=1.3, surprise=1.15, level_gap=4, level_items=1),
}


def read(*path):
    with open(os.path.join(SHARED, *path), encoding="utf-8") as f:
        return f.read()


def numbers(text):
    return [float(v) for v in re.findall(r"[\d.]+", text)]


def load_config():
    data, feature = playtime.load()
    pets = read("PetConfig.luau")
    social = read("SocialConfig.luau")
    settings = read("Settings.luau")
    found = re.search(r"benefits = \{ double = (\d+), vip = ([\d.]+), speed = (\d+) \}", settings).groups()
    benefits = dict(zip(("double", "vip", "speed"), map(float, found)))
    benefits["base"] = float(re.search(r"baseSpeed = (\d+)", settings).group(1))
    catalog = {m[0]: dict(minutes=float(m[1]), enabled=m[2] != "false")
               for m in re.findall(r'id = "(\w+)", robloxId = 0, price = \d+, pass = false, minutes = (\d+)(?:, enabled = (\w+))?', read("ShopCatalog.luau"))}
    species = re.findall(r'species\("\w+", "\w+", (\d)', read("MonsterSpecies.luau"))
    quests = read("Quests", "Config.luau")
    short, long_ = (float(x) for x in re.search(r"local short, long = ([\d.]+), (\d+)", quests).groups())
    with open(os.path.join(SHARED, "Recipes", "Config.json"), encoding="utf-8") as f:
        recipes = json.load(f)
    return dict(
        purchases=data,
        feature=feature,
        recipes=recipes,
        pets=dict(bonus=float(re.search(r"bonus = ([\d.]+)", pets).group(1)),
                  list=[(g, float(n)) for g, n in re.findall(r'pet\("\w+", "\w+", "(\w+)", (\d+),', pets)]),
        social=dict(friendBonus=float(re.search(r"friendBonus = ([\d.]+)", social).group(1)),
                    friendCap=int(re.search(r"friendCap = (\d+)", social).group(1))),
        benefits=benefits,
        catalog=catalog,
        gifts=numbers(re.search(r"gifts = table.freeze\(\{([^}]*)\}", read("FeatureConfig.luau")).group(1)),
        holiday=numbers(re.search(r"gifts = table.freeze\(\{([^}]*)\}", read("HolidayConfig.luau")).group(1)),
        pages=[int(p) for p in species],
        quest_minutes=2 * short + long_,
    )


def override(cfg, spec):
    path, value = spec.split("=")
    keys = path.split(".")
    node = cfg
    if keys[0] == "purchases" and keys[1].isdigit():
        node = next(p for p in cfg["purchases"]["purchases"] if p["order"] == int(keys[1]))
        keys = keys[2:]
    elif keys[0] == "purchases":
        node, keys = cfg["purchases"], keys[1:]
    else:
        node, keys = cfg[keys[0]], keys[1:]
    for k in keys[:-1]:
        node = node[int(k)] if isinstance(node, list) else node[k]
    node[keys[-1]] = float(value)


class Player:
    """One player's whole save plus the server's Gobbler, advanced in small time steps."""

    def __init__(self, cfg, kind, seed, floor="keep"):
        self.cfg, self.kind, self.style = cfg, kind, PROFILES[kind]
        self.rnd = random.Random(seed)
        self.items = cfg["purchases"]["purchases"]
        self.r = cfg["purchases"]["rebirth"]
        self.f = cfg["feature"]
        self.rec = cfg["recipes"]
        self.floor_mode = floor
        self.order, self.mode = recipes_sim.strategies(self.rec)[
            "szybki (po kolei)" if self.style["strat"] == "szybki" else "rowny (wszystko po trochu)"
        ][:2]
        self.levels, self.free, self.done = {}, 0, 0
        self.lv_rules = cfg["purchases"].get("levels")
        self.lv = [1] * len(self.items)
        self.level_moments = []
        self.album = set()
        self.quotes = {"small": 0.0, "large": 0.0}
        self.coins = self.pile = 0.0
        self.clock = 0.0  # time spent playing
        self.runs, self.events, self.src = [], [], {}
        self.run_start = 0.0
        self.peak = (1.0, {})
        self.max_rate = self.max_pack = 0.0
        self.fx = recipes_sim.effects(self.rec, self.levels, 0)
        self.fresh()
        self.new_server()
        self.last_event = self.last_pad = 0.0
        self.gap = self.padgap = 0.0
        self.bought_in_run = set()
        b = cfg["benefits"]
        self.passes = dict(income=b["double"] * b["vip"], speed=b["speed"]) if self.style.get("passes") else dict(income=1.0, speed=b["base"])
        self.friends = self.style.get("friends", 0)

    # --- state helpers ---
    def fresh(self):
        n = int(self.fx["startCount"])
        self.count = n
        self.lv = [1] * len(self.items)
        self.machines = sum(1 for p in self.items[:n] if p["kind"] == "machine")
        self.recount()

    # --- machine levels (src/shared/Levels) ---
    def marks(self, level):
        return sum(level >= m for m in self.lv_rules["marks"]) if self.lv_rules else 0

    def factor(self, i, level):
        r = self.lv_rules
        if not r:
            return 1.0 if self.items[i]["kind"] == "machine" else 0.0
        if self.items[i]["kind"] == "machine":
            return (1 + r["step"] * (level - 1)) * 2 ** self.marks(level)
        return r["gateStep"] * (level - 1) * 2 ** self.marks(level)

    def recount(self):
        got = range(self.count)
        self.base = sum(self.items[i]["value"] * self.factor(i, self.lv[i]) for i in got if self.items[i]["kind"] == "machine")
        self.mult = math.prod(self.items[i]["value"] for i in got if self.items[i]["kind"] != "machine")
        self.pool = sum(self.factor(i, self.lv[i]) for i in got if self.items[i]["kind"] != "machine")

    def raw(self, base=None, pool=None):
        return (self.base if base is None else base) * self.mult * (1 + (self.pool if pool is None else pool))

    def cap(self, i):
        r = self.lv_rules
        return max(r["per"], min(r["max"], r["per"] * (self.count - i))) if r and i < self.count else 1

    def level_cost(self, i, level):
        g = self.lv_rules["growth"] ** (level - 1)
        return math.ceil(math.ceil(self.items[i]["level"] * g) * self.fx["priceMult"])

    def gain_of(self, i, levels):
        """Raw income added by `levels` more levels of item i."""
        L = self.lv[i]
        d = self.factor(i, L + levels) - self.factor(i, L)
        if self.items[i]["kind"] == "machine":
            return self.raw(base=self.base + self.items[i]["value"] * d) - self.raw()
        return self.raw(pool=self.pool + d) - self.raw()

    def level_options(self, coins):
        """(payback s per raw coin, index, price of +1) of every level that fits under the cap."""
        out = []
        for i in range(self.count):
            L, cap = self.lv[i], self.cap(i)
            if L >= cap:
                continue
            k = self.level_cost(i, L)
            g = self.gain_of(i, 1)
            pay = k / g if g > 0 else math.inf
            nxt = [m for m in self.lv_rules["marks"] if m > L]
            if nxt and nxt[0] - L <= 6 and nxt[0] <= cap:
                total = sum(self.level_cost(i, L + j) for j in range(nxt[0] - L))
                pay = min(pay, total / self.gain_of(i, nxt[0] - L))
            out.append((pay, i, k))
        return out

    def buy_levels(self, t, rate, coins_needed):
        """Smart buyer: a level is worth it when it pays back within 1.5x the wait for the next pad plus 20 s."""
        if not self.lv_rules or rate <= 0:
            return False
        scale = rate / self.raw()
        wait = max(0.0, coins_needed - self.coins) / rate
        bought = 0
        for _ in range(self.style["level_items"]):
            opts = [o for o in self.level_options(self.coins) if o[2] <= self.coins and o[0] / scale <= 1.5 * wait + 20]
            if not opts:
                break
            _, i, _ = min(opts)
            n = 0
            while n < 5 and self.lv[i] < self.cap(i) and self.level_cost(i, self.lv[i]) <= self.coins:
                self.coins -= self.level_cost(i, self.lv[i])
                self.lv[i] += 1
                n += 1
            self.recount()
            bought += n
        if bought:
            self.level_moments.append((self.clock, self.done))
            self.gap = max(self.gap, self.clock - self.last_event)
            self.last_event = self.clock
        return bought > 0

    def new_server(self):
        self.fill = self.rain_end = 0.0
        self.next_order = None

    def pages(self):
        full = 0
        for page in set(self.cfg["pages"]):
            if all(i in self.album for i, pg in enumerate(self.cfg["pages"]) if pg == page):
                full += 1
        return full

    def owned_pets(self):
        pages, n = self.pages(), 0
        for goal, need in self.cfg["pets"]["list"]:
            have = pages if goal == "pages" else self.done if goal == "rebirths" else (need if self.done > 0 else self.count)
            n += have >= need
        return n

    def parts(self, t, online=True):
        s = self.cfg["social"]
        return {
            "rebirth": 1 + self.r["incomeBonus"] * min(self.done, self.r.get("rebirthCap", math.inf)),
            "recipes": self.fx["incomeMult"],
            "pets": 1 + self.cfg["pets"]["bonus"] * self.owned_pets(),
            "album": 1 + self.cfg["feature"]["pageBonus"] * self.pages(),
            "passes": self.passes["income"],
            "friends": 1 + s["friendBonus"] * min(self.friends, s["friendCap"]) if online else 1.0,
            "rain": self.f["rainMultiplier"] if (online and t < self.rain_end) else 1.0,
            "clicks": self.style.get("click", 1.0) if online else 1.0,
            "surprises": self.style.get("surprise", 1.0) if online else 1.0,
        }

    def rate(self, t, online=True):
        return self.raw() * math.prod(self.parts(t, online).values())

    def walk(self):
        return self.style["walk"] / (self.passes["speed"] * self.fx["walkSpeed"] / self.cfg["benefits"]["base"])

    def gain(self, kind, amount):
        self.coins += amount
        self.src[kind] = self.src.get(kind, 0.0) + amount

    def price(self, p):
        if not p["price"]:
            return 0
        grown = self.r["priceGrowth"] ** min(self.done, self.r.get("rebirthCap", math.inf))
        return math.ceil(math.ceil(p["price"] * grown) * self.fx["priceMult"])

    def mark(self, number):
        self.events.append((self.clock, self.done, number))
        self.gap = max(self.gap, self.clock - self.last_event)
        self.last_event = self.clock
        self.padgap = max(self.padgap, self.clock - self.last_pad)
        self.last_pad = self.clock

    # --- shop ---
    def open_shop(self, rate):
        """Quote is requested when the shop opens: the highest one ever shown is a permanent minimum payout."""
        for name, item in self.cfg["catalog"].items():
            self.quotes[name] = max(self.quotes[name], math.floor(rate * 60 * item["minutes"]))

    def buy(self, what, t, rate):
        self.bought_in_run.add(what)
        self.open_shop(rate)
        if what == "rain":
            self.rain_end = max(t, self.rain_end) + self.f["rainSeconds"] + self.fx["rainSecondsAdd"]
        else:
            current = math.floor(rate * 60 * self.cfg["catalog"][what]["minutes"])
            amount = max(current, self.quotes[what])
            self.max_pack = max(self.max_pack, amount)
            self.gain("pack", amount)

    def shop(self, t, rate):
        """Impatient payer: the next unbought product of his list, one per call."""
        for what in self.style.get("shop", ()):
            if what not in self.bought_in_run:
                self.buy(what, t, rate)
                return

    # --- one session ---
    def step_size(self):
        age = self.clock - self.run_start
        return 0.5 if age < 1200 else 1.0 if age < 3600 else 3.0 if age < 14400 else 10.0

    def session(self, length, runs):
        f, st = self.f, self.style
        end = self.clock + length
        ready = self.clock + self.walk()
        session_start = self.clock
        quest_at = session_start + 600
        self.next_peek = session_start
        self.last_event = self.last_pad = self.clock
        while self.clock < end and len(self.runs) < runs:
            dt = self.step_size()
            self.clock += dt
            t = self.clock
            rate = self.rate(t)
            if t - dt < self.rain_end:
                pass
            self.pile += rate * dt
            self.max_rate = max(self.max_rate, rate)
            if rate > 0:
                self.fill += dt / self.fx["fillMult"]
                if self.fill >= f["fillSeconds"] - 1e-9:
                    self.fill = 0.0
                    self.rain_end = max(t, self.rain_end) + f["rainSeconds"] + self.fx["rainSecondsAdd"]
            if self.machines and (self.next_order is None or t >= self.next_order):
                if self.next_order is not None and self.rnd.random() < st["tips"]:
                    self.gain("tip", math.floor(rate * f["tipSeconds"] * self.fx["tipMult"]))
                    self.album.add(self.rnd.randrange(len(self.cfg["pages"])))
                gap = self.rnd.randint(int(f["orderMin"]), int(f["orderMax"])) * self.fx["orderMult"]
                self.next_order = t + max(gap, f["orderLifetime"] + 1)
            if st.get("peek") and t >= self.next_peek:
                self.next_peek = t + st["peek"]
                self.open_shop(rate)
            if t >= quest_at:
                quest_at += 86400
                self.gain("quest", max(self.cfg["quest_minutes"] * 60 * rate, self.cfg["quest_minutes"] * 120))
            parts = self.parts(t)
            total = math.prod(parts.values())
            if total > self.peak[0]:
                self.peak = (total, parts)
            if t < ready:
                continue
            collected = math.floor(self.pile)
            self.pile -= collected
            self.gain("collect", collected)
            bought = False
            if self.count == len(self.items):
                self.done += 1
                self.runs.append((t - self.run_start) / 60)
                self.run_start = t
                self.coins = self.pile = 0.0
                self.free += recipes_sim.grant(self.rec, self.done)
                self.free = recipes_sim.spend(self.rec, self.levels, self.free, self.order, self.mode)
                self.fx = recipes_sim.effects(self.rec, self.levels, self.done)
                self.fresh()
                self.bought_in_run = set()
                if self.floor_mode == "reset":
                    self.quotes = {k: 0.0 for k in self.quotes}
                self.mark(0)
                bought = True
                for what in st.get("start_shop", ()):
                    self.buy(what, t, self.rate(t))
            else:
                p = self.items[self.count]
                cost = self.price(p)
                levelled = False
                if self.coins >= cost:
                    self.coins -= cost
                    self.count += 1
                    if p["kind"] == "machine":
                        self.machines += 1
                    self.recount()
                    self.mark(self.count)
                    bought = True
                else:
                    levelled = self.buy_levels(t, rate, cost)
                    if not levelled and rate > 0 and (cost - self.coins) / rate > 60:
                        self.shop(t, rate)
                if levelled:
                    ready = t + max(st["level_gap"], dt)
                    continue
            ready = t + (self.walk() if bought else max(st["visit"], dt))
        return self.clock - session_start


def run_player(cfg, kind, seed, runs, floor):
    p = Player(cfg, kind, seed, floor)
    st = p.style
    if "sessions" not in st:
        p.session(12 * 3600 * 20, runs)
        return p
    f = cfg["feature"]
    for day in range(st["sessions"]):
        if day:
            away = 86400 - st["length"]
            off = p.rate(p.clock, online=False)
            limit = f["offlineLimit"] + p.fx["offlineLimitAdd"]
            frac = f["offlineFraction"] + p.fx["offlineFractionAdd"]
            p.gain("offline", math.floor(off * frac * min(away, limit)))
            p.new_server()
        p.gain("gift", cfg["gifts"][day % len(cfg["gifts"])])
        p.gain("holiday", cfg["holiday"][day] if day < len(cfg["holiday"]) else 0)
        used = p.session(st["length"], 10**6)
        p.sessions_done = day + 1
    return p


def mean(rows):
    return [sum(c) / len(c) for c in zip(*rows)]


def fmt_shares(parts):
    total = math.log(math.prod(parts.values()))
    pairs = [(k, math.log(v) / total * 100) for k, v in parts.items() if v > 1.0001]
    return " ".join("%s %.0f%%" % (k, s) for k, s in sorted(pairs, key=lambda x: -x[1]))


def late(cfg, rebirth):
    """Run length (min), longest wait (s) and top income of an active player at `rebirth`, recipes spent in the
    best order: one simulated run (machine levels make the old closed formula useless)."""
    rec = cfg["recipes"]
    levels, free = {}, 0
    order, mode = recipes_sim.strategies(rec)["szybki (po kolei)"][:2]
    for n in range(1, rebirth + 1):
        free = recipes_sim.spend(rec, levels, free + recipes_sim.grant(rec, n), order, mode)
    p = Player(cfg, "active", rebirth)
    p.levels, p.done = levels, rebirth
    p.fx = recipes_sim.effects(rec, levels, rebirth)
    p.fresh()
    p.session(24 * 3600, 1)
    return (p.runs[0] if p.runs else math.inf), p.gap, p.max_rate, p.fx


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--runs", type=int, default=15)
    ap.add_argument("--seeds", type=int, default=5)
    ap.add_argument("--set", action="append", default=[], metavar="PATH=VALUE")
    ap.add_argument("--quote-floor", choices=["keep", "reset"], default="keep")
    ap.add_argument("--packs", action="store_true", help="play the coin packs even when ShopCatalog has enabled = false")
    args = ap.parse_args()
    cfg = load_config()
    for spec in args.set:
        override(cfg, spec)
    cfg["purchases"]["purchases"].sort(key=lambda p: p["order"])
    packs = [k for k, v in cfg["catalog"].items() if v["enabled"] or args.packs]
    for style in PROFILES.values():
        for key in ("shop", "start_shop"):
            if key in style:
                style[key] = tuple(w for w in style[key] if w not in cfg["catalog"] or w in packs)
    for kind in [k for k, v in PROFILES.items() if "start_shop" in v and not v["start_shop"]]:
        del PROFILES[kind]
    if len(packs) < len(cfg["catalog"]):
        print("Paczki monet wylaczone w ShopCatalog (enabled = false): nie sa grane. --packs je wlacza.\n")
    results = {}
    for kind in PROFILES:
        results[kind] = [run_player(cfg, kind, s, args.runs, args.quote_floor) for s in range(args.seeds)]

    print("Czas kolejnych przejsc w minutach (srednia z %d ziaren, przejscie 1 = bez przepisow)" % args.seeds)
    print("%-22s %s" % ("gracz", " ".join("%5d" % n for n in range(1, args.runs + 1))))
    for kind, sims in results.items():
        cells = []
        for n in range(args.runs):
            got = [s.runs[n] for s in sims if len(s.runs) > n]
            cells.append("%5.1f" % (sum(got) / len(got)) if len(got) == len(sims) else "    -")
        print("%-22s %s" % (PROFILES[kind]["name"], " ".join(cells)))
    daily = results["daily"]
    print("raz dziennie: %.1f rebirth w 14 dni, zakupow po 14 dniach: %.0f" % (
        sum(s.done for s in daily) / len(daily), sum(len(s.events) for s in daily) / len(daily)))

    print("\nzakupy/10m = zakupy fabryki + momenty kupowania poziomow w pierwszych 10 min gry")
    print("%-22s %9s %9s %10s %10s  udzial premii w najwiekszym mnozniku (log)" % ("gracz", "1.rebirth", "zakupy/10m", "przerwa s", "max mnozn."))
    summary = {}
    for kind, sims in results.items():
        first = [s.runs[0] for s in sims if s.runs]
        ten = sum(sum(1 for e in s.events if e[0] <= 600) for s in sims) / len(sims)
        lv10 = sum(sum(1 for e in s.level_moments if e[0] <= 600) for s in sims) / len(sims)
        gap = max(s.gap for s in sims)
        best = max(sims, key=lambda s: s.peak[0])
        summary[kind] = dict(first=sum(first) / len(first) if first else math.inf, gap=gap, ten=ten, peak=best.peak[0], lv10=lv10)
        print("%-22s %8s %5.0f+%-4.0f %10.0f %10.1f  %s" % (
            PROFILES[kind]["name"], "%.1f" % summary[kind]["first"] if first else "-", ten, lv10, gap, best.peak[0], fmt_shares(best.peak[1])))

    print("\nZrodla monet (udzial wszystkich zarobionych monet, srednia):")
    for kind, sims in results.items():
        tot = {}
        for s in sims:
            for k, v in s.src.items():
                tot[k] = tot.get(k, 0.0) + v
        whole = sum(tot.values()) or 1.0
        print("%-22s %s" % (PROFILES[kind]["name"], " ".join("%s %.1f%%" % (k, v / whole * 100) for k, v in sorted(tot.items(), key=lambda x: -x[1]))))

    pay = results["payer"]
    maxpack = max(s.max_pack for s in pay)
    worstfirst = [min(s.runs[1:]) for s in pay if len(s.runs) > 1]
    print("\nPaczki: najwieksza wyplata %.3g monet (%.1fx cena calej fabryki w przejsciu 2)" % (
        maxpack, maxpack / (sum(p["price"] for p in cfg["purchases"]["purchases"]) * cfg["purchases"]["rebirth"]["priceGrowth"])))
    print("\nDaleko: dlugosc przejscia aktywnego (min) / najdluzsze czekanie (s) / najwiekszy dochod na s, jedno przejscie symulowane")
    far = []
    for n in (5, 10, 15, 20, 30, 40, 50):
        minutes, wait, rate, fx = late(cfg, n)
        far.append((n, minutes, wait, rate))
        print("  rebirth %2d: %8.0f min, %8.0f s, %.3g monet/s" % (n, minutes, wait, rate))
    f, r = cfg["feature"], cfg["purchases"]["rebirth"]
    top = far[-1][3] * cfg["benefits"]["double"] * cfg["benefits"]["vip"] * (1 + cfg["social"]["friendBonus"] * cfg["social"]["friendCap"]) * f["rainMultiplier"]
    biggest = max(
        ("cena", max(p["price"] for p in cfg["purchases"]["purchases"]) * r["priceGrowth"] ** min(50, r.get("rebirthCap", 50))),
        ("stos", top * f["fillSeconds"]),
        ("duza paczka", top * 60 * cfg["catalog"]["large"]["minutes"] if "large" in packs else 0),
        ("offline", top * (f["offlineFraction"] + 0.2) * (f["offlineLimit"] + 7200)),
        key=lambda x: x[1])
    print("Najwieksza liczba po 50 rebirth: %s %.3g = %.2g%% z 2^53" % (biggest[0], biggest[1], biggest[1] / MAX_INT * 100))

    bad = []

    def table(kind):
        rows = []
        for n in range(args.runs):
            got = [x.runs[n] for x in results[kind] if len(x.runs) > n]
            rows.append(sum(got) / len(got) if len(got) == len(results[kind]) else math.nan)
        return rows

    # With machine levels the target is the active player (docs/AKCJA.md); the casual one may take longer.
    if not FIRST_LOW <= summary["active"]["first"] <= FIRST_HIGH:
        bad.append("1. rebirth aktywnego %.1f min poza %d-%d" % (summary["active"]["first"], FIRST_LOW, FIRST_HIGH))
    if summary["casual"]["first"] > CASUAL_HIGH:
        bad.append("1. rebirth zwyklego %.1f min > %d" % (summary["casual"]["first"], CASUAL_HIGH))
    for kind in [k for k in ("payer", "payer_np", "payer_start") if k in PROFILES]:
        shortest = min(x for x in table(kind) if x == x)
        if shortest < RUN_FLOOR - 0.5:
            bad.append("%s: najkrotsze przejscie (srednia ziaren) %.1f min < %d" % (PROFILES[kind]["name"], shortest, RUN_FLOOR))
    for kind in ("casual", "active", "friends", "daily"):
        if summary[kind]["gap"] > STAND_STILL + PROFILES[kind]["visit"]:
            bad.append("%s stoi w miejscu %.0f s > %d" % (PROFILES[kind]["name"], summary[kind]["gap"], STAND_STILL))
    free, paid = table("active"), table("payer")
    ratio = free[0] / paid[0]
    whole = sum(free) / sum(paid)
    print("\nPlacacy szybszy od aktywnego: %.2fx w 1. przejsciu, %.2fx w %d przejsciach (cel najwyzej %.1fx)" % (ratio, whole, args.runs, PAYER_MAX))
    if max(ratio, whole) > PAYER_MAX * 1.1:
        bad.append("placacy %.2fx / %.2fx szybszy" % (ratio, whole))
    if far[-1][2] > STAND_STILL:
        bad.append("po 50 rebirth najdluzsze czekanie %.0f s, przejscie %.0f min (aktywny)" % (far[-1][2], far[-1][1]))
    if biggest[1] > MAX_INT:
        bad.append("liczba przekracza 2^53")
    for line in bad:
        print("BLAD:", line)
    if not bad:
        print("Wszystkie cele spelnione.")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
