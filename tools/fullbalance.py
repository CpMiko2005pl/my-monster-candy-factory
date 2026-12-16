"""Plays the whole game on paper with every bonus switched on at once. Reads the real config files.

  python tools/fullbalance.py                      table for the files as they are
  python tools/fullbalance.py --set purchases.rebirth.priceGrowth=1.15 --set catalog.large.minutes=30
  python tools/fullbalance.py --quote-floor reset  what if the pack quote floor were cleared on rebirth
  python tools/fullbalance.py --runs 8 --seeds 2   quicker, rougher

Players: casual (looks every 30 s, taps little), active clicker (4 taps/s), calmer active (2 taps/s), active with 3 friends,
payer (all passes, shop when stuck), payer without packs, and a free player who comes back once a day for 20 minutes
for 2 weeks. Clicking (src/shared/Clicks), surprises (src/shared/Surprises) and missions (src/shared/Missions) are
read from the real files: the click bonus is measured by a port of the server rules, surprises from their budget,
missions are played card by card (goal kinds, timeouts, rewards).
Bonuses: rebirth, Golden Recipes (incl. mastery), pets, album, friends, 2x pass, VIP, Gobbler rain (paid and free),
gourmet tips, daily gift, holiday calendar, daily quests, offline income, coin packs.
--scale price=1.05 multiplies that field (price, level) of every purchase.
--set takes group.path=value, groups: purchases (rebirth.*, <order>.price), feature, recipes, pets, social, benefits,
catalog.<id>.minutes, missions.<reward|gift|every|timeout>, clicks.<key>, surprises.<key>. Exit code 1 when a target is missed.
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
FIRST_LOW, FIRST_HIGH, RUN_FLOOR, STAND_STILL, PAYER_MAX = 30.0, 40.0, 8.0, 150.0, 2.5
CASUAL_LOW, CASUAL_HIGH = 40.0, 55.0
EARLY_EVERY = 15.0  # first 10 minutes: something to buy at least every 15 s on average (active players)
MISSION_SHARE = 0.15  # missions may pay at most about this share of all coins
BIG_SHARE = 0.34  # biggest number after 50 rebirths (worst case, every bonus at once) at most a third of 2^53

# taps = taps per second the player makes while playing (the server counts at most Clicks.tapsPerSecond), catch = share of
# surprises he reaches in time. The income factors "click" and "surprise" are derived from the real config in derive().
# Assumed behaviour, not data. level_gap: seconds per level buying moment (one machine, up to 5 levels); the casual
# player buys everything worth it at each visit.
# Holding the Upgrade button (src/client/Levels/Widgets.luau, hold = true) buys a level again and again, faster and faster:
# `hold` is how many seconds a player keeps his finger down per buying moment, `aim` the seconds to find the next machine.
# taps: tapping works on the belt and on the machines, holding a finger taps Clicks.holdPerSecond times a second, so the
# calmer players now tap a little more than before (casual 1 -> 1.5, calm 1.5 -> 2 taps/s; assumption, not data).
# hearts: hearts per 10 minutes the player receives from neighbours (Neighbors/Config: heartBonusSeconds of income each).
PROFILES = {
    "casual": dict(name="zwykly", visit=30, walk=8, tips=0.5, strat="rowny", taps=1.5, catch=0.4, level_gap=30, level_items=99, hold=2.0, aim=1.0),
    "calm": dict(name="aktywny spokojny", visit=0, walk=5, tips=1.0, strat="szybki", taps=2, catch=0.6, level_gap=4, level_items=1, hold=2.0, aim=2.0),
    "active": dict(name="aktywny klikajacy", visit=0, walk=5, tips=1.0, strat="szybki", taps=3, catch=0.85, level_gap=4, level_items=1, hold=2.0, aim=1.0),
    "friends": dict(name="aktywny+3 znajomych", visit=0, walk=5, tips=1.0, strat="szybki", friends=3, hearts=1.5, taps=3, catch=0.85, level_gap=4, level_items=1, hold=2.0, aim=1.0),
    "payer": dict(name="placacy (wszystko)", visit=0, walk=5, tips=1.0, strat="szybki", passes=True, peek=120, shop=("rain", "small", "large"), taps=3, catch=0.85, level_gap=4, level_items=1, hold=2.0, aim=1.0),
    "payer_np": dict(name="placacy bez paczek", visit=0, walk=5, tips=1.0, strat="szybki", passes=True, peek=120, shop=("rain",), taps=3, catch=0.85, level_gap=4, level_items=1, hold=2.0, aim=1.0),
    # Opens the shop right after each rebirth and buys both packs: shows what the saved quote floor is worth.
    "payer_start": dict(name="placacy: paczki od razu", visit=0, walk=5, tips=1.0, strat="szybki", passes=True, peek=120, start_shop=("small", "large"), taps=3, catch=0.85, level_gap=4, level_items=1, hold=2.0, aim=1.0),
    "daily": dict(name="raz dziennie 20 min", visit=0, walk=5, tips=1.0, strat="szybki", sessions=14, length=1200, taps=3, catch=0.85, level_gap=4, level_items=1, hold=2.0, aim=1.0),
}


def hold_levels(seconds, delay=0.39, gap=0.5, speedup=0.8, floor=0.16):
    """Levels bought by holding the Upgrade button for `seconds`: the schedule of src/client/Levels/Widgets.luau."""
    t, n = delay, 0
    while t <= seconds:
        n += 1
        t += gap
        gap = max(floor, gap * speedup)
    return max(1, n)


def read(*path):
    with open(os.path.join(SHARED, *path), encoding="utf-8") as f:
        return f.read()


def numbers(text):
    return [float(v) for v in re.findall(r"[\d.]+", text)]


def luau_numbers(text):
    return {k: float(v) for k, v in re.findall(r"(\w+) = (-?[\d.]+)", text)}


def click_extra(cc, pps, seconds=1800.0, rate=100.0):
    """Extra income share (of a steady income `rate`) that tapping `pps` times per second pays: a port of
    src/shared/Clicks/Logic.luau + src/server/Clicks/Service.luau (packets, token bucket, bank, coin floors, combo,
    Frenzy). With a tiny `rate`, share x rate is what the coin floors alone pay per second."""
    packets = min(cc["sendPerSecond"], pps)

    def floored(seconds_, coins):
        return max(seconds_, cc.get(coins, 0.0) / rate)
    dt, per, carry_n = 1.0 / packets, pps / packets, 0.0
    s = dict(combo=0.0, at=0.0, last=-1e9, until=0.0, cool=0.0, fevers=0, tokens=cc["burst"], bank=cc["bank"] * 0.5, carry=0.0)
    now = coins = 0.0
    last = 0.0

    def settle(t):
        if t <= s["at"]:
            return
        if t < s["until"]:
            s["combo"] = cc["comboMax"] * (s["until"] - t) / cc["feverSeconds"]
        else:
            if s["at"] < s["until"]:
                s["combo"], s["at"] = 0.0, s["until"]
            start = max(s["at"], s["last"] + cc["grace"])
            if t > start and s["combo"] > 0:
                s["combo"] = max(0.0, s["combo"] - cc["decay"] * (t - start))
        s["at"] = t

    while now < seconds:
        now += dt
        carry_n += per
        n = int(carry_n)
        carry_n -= n
        if n < 1:
            continue
        gap = max(now - last, 0.0)
        last = now
        settle(now)
        s["tokens"] = min(cc["burst"], s["tokens"] + gap * cc["tapsPerSecond"])
        hot = now < s["until"]
        size = max(cc["bank"], cc.get("feverMinTapCoins", 0.0) / rate)
        cap = floored(cc["feverCap"], "feverMinCapCoins") if hot else floored(cc["cap"], "minCapCoins")
        s["bank"] = min(size, s["bank"] + gap * cap)
        k = max(0, min(n, int(cc["maxPerPacket"]), int(s["tokens"])))
        s["tokens"] -= k
        if k == 0:
            continue
        each = floored(cc["feverTapSeconds"], "feverMinTapCoins") if now < s["until"] else floored(cc["tapSeconds"], "minTapCoins")
        sec = min(k * each, s["bank"])
        s["bank"] -= sec
        s["carry"] += sec * rate
        whole = math.floor(s["carry"])
        s["carry"] -= whole
        coins += whole
        s["last"] = now
        if now < s["until"] or now < s["cool"]:
            continue
        gain = cc["gain"] * (cc["pityGain"] if s["fevers"] == 0 and now >= cc["pityAfter"] else 1)
        s["combo"] += gain * k
        if s["fevers"] == 0 and now >= cc["guaranteeAfter"]:
            s["combo"] = cc["comboMax"]
        if s["combo"] >= cc["comboMax"]:
            s["combo"], s["until"] = cc["comboMax"], now + cc["feverSeconds"]
            s["cool"] = s["until"] + cc["cooldown"]
            s["fevers"] += 1
    return coins / (rate * seconds)


def surprise_extra(sc, feed=None, fill=600.0):
    """Income share the server hands out through surprises when a player catches every one (budget and payout rules of
    src/server/Surprises): events every minGap..maxGap s pay `seconds` of income, limited to share - partyShare of the pile,
    the piñata every `period` s and the Gobbler feeding reward (Feed rewardSeconds once per belly) share partyShare."""
    kinds = [sc["seconds"][k] for k in sc["kinds"]]
    single = min(sc["share"] - sc["partyShare"], (sum(kinds) / len(kinds)) / ((sc["minGap"] + sc["maxGap"]) / 2))
    feeding = feed["rewardSeconds"] / (feed["salesShare"] * fill) if feed else 0.0
    party = min(sc["partyShare"], sc["seconds"]["Pinata"] / sc["period"] + feeding)
    return single + party


def load_missions():
    t = read("Missions", "init.luau")
    names = lambda key: re.findall(r'"(\w+)"', re.search(r"local %s = \{([^}]*)\}" % key, t).group(1))
    num = lambda key: float(re.search(r"(?:local |M\.)%s = ([\d.]+)" % key, t).group(1))
    return dict(
        intro=names("intro"), pool=names("pool"),
        goals={k: float(v) for k, v in re.findall(r"(\w+) = (\d+)", re.search(r"local goals:[^\n]*= \{([^}]*)\}", t).group(1))},
        easy=[float(x) for x in re.search(r"local easy = \{([^}]*)\}", t).group(1).split(",")],
        timeout=num("timeout"), horizon=num("horizon"), every=num("giftEvery"), reward=num("rewardSeconds"), gift=num("giftSeconds"),
        intro_seconds=[float(x) for x in re.search(r"M\.introSeconds = \{([^}]*)\}", t).group(1).split(",")])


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
        stars=dict(luau_numbers(read("Stars", "Config.luau")),
                   prices={k: int(v) for k, v in re.findall(r"(\w+) = \{ price = (\d+), tradeable = (?:true|false)", read("Stars", "Config.luau"))}),
        neighbors=luau_numbers(read("Neighbors", "Config.luau")),
        feed=luau_numbers(read("Feed", "Config.luau")),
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
        missions=load_missions(),
        clicks=luau_numbers(re.sub(r"scale = \{[^}]*\}", "", read("Clicks", "Config.luau"))),
        surprises=dict(luau_numbers(re.sub(r"seconds = \{[^}]*\}", "", read("Surprises", "Config.luau"))),
                       seconds=luau_numbers(re.search(r"seconds = \{([^}]*)\}", read("Surprises", "Config.luau")).group(1)),
                       kinds=re.findall(r'"(\w+)"', re.search(r"kinds = \{([^}]*)\}", read("Surprises", "Config.luau")).group(1))),
    )


def derive(cfg):
    """Income factors of the profiles from the real click and surprise rules."""
    full = surprise_extra(cfg["surprises"], cfg.get("feed"), cfg["feature"]["fillSeconds"])
    cache = {}
    for st in PROFILES.values():
        pps = min(st["taps"], cfg["clicks"]["tapsPerSecond"])
        if pps not in cache:
            tiny = 0.01
            cache[pps] = (1.0 + click_extra(cfg["clicks"], pps), click_extra(cfg["clicks"], pps, rate=tiny) * tiny)
        st["click"], st["click_floor"] = cache[pps]
        st["surprise"] = 1.0 + full * st["catch"]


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
        self.star_rng = random.Random(seed + 500)
        self.star_items = set()
        self.stars = self.stars10 = self.feeds = 0
        self.shop_first = self.shop_done = None
        self.next_heart = self.rnd.uniform(0.5, 1.5) * 600 / cfg_hearts if (cfg_hearts := PROFILES[kind].get("hearts")) else math.inf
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
        self.mission = None
        self.missions_done, self.mission_times, self.mission_felt = 0, [], []
        self.taps_carry = 0.0
        self.gap10 = 0.0
        self.src10 = None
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
            while n < hold_levels(self.style["hold"]) and self.lv[i] < self.cap(i) and self.level_cost(i, self.lv[i]) <= self.coins:
                self.coins -= self.level_cost(i, self.lv[i])
                self.lv[i] += 1
                n += 1
            self.recount()
            bought += n
            self.mission_event("level", 1)
        if bought:
            self.level_moments.append((self.clock, self.done))
            self.gap = max(self.gap, self.clock - self.last_event)
            if self.clock <= 600:
                self.gap10 = max(self.gap10, self.clock - self.last_event)
            self.last_event = self.clock
        return bought > 0

    def new_server(self):
        self.fill = self.rain_end = 0.0
        self.feed_at = None
        self.next_order = None
        self.next_surprise = self.clock + self.cfg["surprises"]["first"]
        self.frenzy = dict(combo=0.0, until=0.0, cool=0.0, fevers=0, joined=self.clock)

    # --- missions (src/shared/Missions): the card chain, played with the same rules ---
    def base_rate(self, t):
        """Income the server hands to Missions: everything except the average click and surprise bonus."""
        parts = self.parts(t)
        return self.raw() * math.prod(v for k, v in parts.items() if k not in ("clicks", "surprises"))

    def mission_reward(self, index, rate):
        m = self.cfg["missions"]
        if index <= len(m["intro_seconds"]):
            return math.floor(rate * m["intro_seconds"][index - 1])
        return math.floor(rate * (m["gift"] if index % m["every"] == 0 else m["reward"]))

    def mission_available(self, kind, need, rate):
        m = self.cfg["missions"]
        budget = self.coins + self.pile + m["horizon"] * rate
        if kind == "buy":
            return self.count < len(self.items) and self.price(self.items[self.count]) <= budget
        if kind == "level":
            if not self.lv_rules:
                return False
            costs = sorted(o[2] for o in self.level_options(0))
            return bool(costs) and costs[0] * need <= budget
        return True

    def mission_make(self, index, previous=None, fallback=False):
        m = self.cfg["missions"]
        rate = self.base_rate(self.clock)
        intro, pool, goals, easy = m["intro"], m["pool"], m["goals"], m["easy"]
        kind = intro[index - 1] if index <= len(intro) else None
        n = easy[index - 1] if kind else 0
        if fallback or (kind and not self.mission_available(kind, n, rate)):
            kind = "collect" if previous == "tap" else "tap"
            n = goals[kind]
        elif not kind:
            for offset in range(len(pool)):
                cand = pool[(index - len(intro) - 1 + offset) % len(pool)]
                if cand != previous and self.mission_available(cand, goals[cand], rate):
                    kind = cand
                    break
            n = goals[kind]
        goal = max(1, math.floor(n * rate)) if kind == "collect" else n
        return dict(index=index, kind=kind, done=0.0, goal=goal, elapsed=0.0, reward=self.mission_reward(index, rate), since=self.clock)

    def mission_event(self, event, amount):
        if self.count == 0 or amount <= 0:
            return
        m = self.mission
        if m is None:
            self.mission = self.mission_make(1)
            return
        cfg = self.cfg["missions"]
        if event == "online":
            if m["kind"] not in ("tap", "collect"):
                m["elapsed"] += amount
                if m["elapsed"] >= cfg["timeout"]:
                    self.mission = self.mission_make(m["index"], m["kind"], True)
        elif event == m["kind"]:
            m["done"] += amount
            if m["done"] >= m["goal"]:
                self.mission_felt.append((m["reward"], self.price(self.items[min(self.count, len(self.items) - 1)])))
                self.gain("mission", m["reward"])
                self.missions_done += 1
                self.mission_times.append(self.clock)
                self.mission = self.mission_make(m["index"] + 1, m["kind"])

    def mission_rebirth(self):
        """Rebirth keeps number and progress, the reward and a collect goal follow the new factory."""
        m = self.mission
        if m is None:
            return
        rate = self.base_rate(self.clock)
        m["reward"] = self.mission_reward(m["index"], rate)
        if m["kind"] == "collect":
            goal = max(1, math.floor((self.cfg["missions"]["easy"][m["index"] - 1] if m["index"] <= len(self.cfg["missions"]["intro"]) else self.cfg["missions"]["goals"]["collect"]) * rate))
            m["done"] = math.floor(m["done"] / m["goal"] * goal)
            m["goal"] = goal

    def award_star(self, source):
        cfg = self.cfg["stars"]
        if cfg.get("disabled"):
            return
        self.stars += cfg[source]
        self.feeds += int(source == "feed")
        if self.clock <= 600:
            self.stars10 += cfg[source]
        # The kid buys the shop in price order (the catalogue order): decorations first, then the useful ones.
        for item, price in cfg["prices"].items():
            if item not in self.star_items:
                if self.stars >= price:
                    self.stars -= price
                    self.star_items.add(item)
                    if self.shop_first is None:
                        self.shop_first = self.clock
                    if len(self.star_items) == len(cfg["prices"]):
                        self.shop_done = self.clock
                break

    def click_and_surprise(self, dt):
        """Taps (progress of tap and Frenzy cards) and surprises caught by the average player of this profile."""
        c, st, f = self.cfg["clicks"], self.style, self.frenzy
        pps = min(st["taps"], c["tapsPerSecond"])
        t = self.clock
        self.taps_carry += pps * dt
        whole = int(self.taps_carry)
        self.taps_carry -= whole
        self.mission_event("tap", whole)
        if pps > 0:
            # Bar fills by gain per tap and drains by decay while the finger rests longer than the grace time.
            idle = max(0.0, 1.0 - pps * c["grace"])
            if t < f["until"]:
                f["combo"] = c["comboMax"] * (f["until"] - t) / c["feverSeconds"]
            elif t >= f["cool"]:
                gain = c["gain"] * (c["pityGain"] if f["fevers"] == 0 and t - f["joined"] >= c["pityAfter"] else 1)
                f["combo"] = min(c["comboMax"], max(0.0, f["combo"] + (pps * gain - c["decay"] * idle) * dt))
                first = f["fevers"] == 0 and t - f["joined"] >= c["guaranteeAfter"]
                if f["combo"] >= c["comboMax"] or first:
                    f["until"], f["combo"] = t + c["feverSeconds"], c["comboMax"]
                    f["cool"] = f["until"] + c["cooldown"]
                    f["fevers"] += 1
                    self.mission_event("fever", 1)
        sc = self.cfg["surprises"]
        while t >= self.next_surprise:
            self.next_surprise += self.rnd.uniform(sc["minGap"], sc["maxGap"])
            if self.rnd.random() < self.style["catch"]:
                self.mission_event("catch", 1)
                if self.star_rng.choice(sc["kinds"]) == "Gourmet":
                    self.award_star("gourmet")
        self.mission_event("online", dt)

    def gourmet_species(self):
        """src/server/Orders.luau + Album.missing: a species still missing on the lowest unfinished page, else any."""
        pages = self.cfg["pages"]
        missing = [i for i in range(len(pages)) if i not in self.album]
        if not missing:
            return self.rnd.randrange(len(pages))
        low = min(pages[i] for i in missing)
        return self.rnd.choice([i for i in missing if pages[i] == low])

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
        parts = self.parts(t, online)
        total = self.raw() * math.prod(parts.values())
        if online and total > 0 and self.style.get("click_floor"):
            # Coin floors of clicking (Clicks/Config minTapCoins, minCapCoins): never less than they pay alone.
            total = max(total, total / parts["clicks"] + self.style["click_floor"])
        return total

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
        if self.clock <= 600:
            self.gap10 = max(self.gap10, self.clock - self.last_event)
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
            # Peak income without the Gobbler rain: the biggest-number check multiplies the rain in once itself.
            self.max_rate = max(self.max_rate, rate / (self.f["rainMultiplier"] if t < self.rain_end else 1.0))
            if rate > 0:
                # Gobbler (src/shared/Feed): sales fill the belly to salesShare, then the player walks to the plaza
                # and feeds the rest by tapping; the full belly starts the rain.
                fd = self.cfg["feed"]
                self.fill = min(self.fill + dt / self.fx["fillMult"], fd["salesShare"] * f["fillSeconds"])
                if self.fill >= fd["salesShare"] * f["fillSeconds"] - 1e-9:
                    if self.feed_at is None:
                        taps = (1 - fd["salesShare"]) * f["fillSeconds"] / (fd["perTapSeconds"] + (self.cfg["stars"]["scoopSeconds"] if "scoop" in self.star_items else 0))
                        speed = min(fd["maxTapsPerSecond"], max(2.0, st["taps"]))
                        self.feed_at = t + st["visit"] / 2 + 3 * self.walk() + taps / speed
                    if t >= self.feed_at:
                        self.fill, self.feed_at = 0.0, None
                        self.award_star("feed")
                        # Magnet: candies of the rain are caught from candyReach + magnetRadius studs instead of candyReach;
                        # a kid who missed a third of them at 5 studs misses far fewer at 9 (reach grows, so the miss share shrinks by 5/9).
                        miss = (1 - st["catch"]) * (self.cfg["stars"]["candyReach"] / (self.cfg["stars"]["candyReach"] + self.cfg["stars"]["magnetRadius"]) if "magnet" in self.star_items else 1.0)
                        if self.star_rng.random() < 1 - miss:
                            self.award_star("catch")
                        self.rain_end = max(t, self.rain_end) + f["rainSeconds"] + self.fx["rainSecondsAdd"]
            if self.machines and (self.next_order is None or t >= self.next_order):
                if self.next_order is not None and self.rnd.random() < st["tips"]:
                    self.gain("tip", math.floor(rate * f["tipSeconds"] * self.fx["tipMult"]))
                    self.mission_event("gourmet", 1)
                    self.album.add(self.gourmet_species())
                gap = self.rnd.randint(int(f["orderMin"]), int(f["orderMax"])) * self.fx["orderMult"]
                self.next_order = t + max(gap, f["orderLifetime"] + 1)
            if t >= self.next_heart:
                self.next_heart = t + self.rnd.uniform(0.5, 1.5) * 600 / st["hearts"]
                self.gain("heart", math.floor(rate * self.cfg["neighbors"]["heartBonusSeconds"]))
            if st.get("peek") and t >= self.next_peek:
                self.next_peek = t + st["peek"]
                self.open_shop(rate)
            if t >= quest_at:
                quest_at += 86400
                self.gain("quest", max(self.cfg["quest_minutes"] * 60 * rate, self.cfg["quest_minutes"] * 120))
            self.click_and_surprise(dt)
            if self.src10 is None and t >= 600:
                self.src10 = dict(self.src)
            parts = self.parts(t)
            total = math.prod(parts.values())
            if total > self.peak[0]:
                self.peak = (total, parts)
            if t < ready:
                continue
            collected = math.floor(self.pile)
            self.pile -= collected
            self.gain("collect", collected)
            self.mission_event("collect", collected)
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
                self.mission_rebirth()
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
                    self.mission_event("buy", 1)
                    bought = True
                else:
                    levelled = self.buy_levels(t, rate, cost)
                    if not levelled and rate > 0 and (cost - self.coins) / rate > 60:
                        self.shop(t, rate)
                if levelled:
                    ready = t + max(st["level_gap"] if st["visit"] else st["hold"] + st["aim"], dt)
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
    ap.add_argument("--scale", action="append", default=[], metavar="FIELD=FACTOR", help="multiply a field of every purchase (price or level)")
    ap.add_argument("--quote-floor", choices=["keep", "reset"], default="keep")
    ap.add_argument("--packs", action="store_true", help="play the coin packs even when ShopCatalog has enabled = false")
    args = ap.parse_args()
    cfg = load_config()
    for spec in args.set:
        override(cfg, spec)
    for spec in args.scale:
        field, factor = spec.split("=")
        for item in cfg["purchases"]["purchases"]:
            if item.get(field):
                item[field] = item[field] * float(factor)
    cfg["purchases"]["purchases"].sort(key=lambda p: p["order"])
    derive(cfg)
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
        gap10 = max(s.gap10 for s in sims)
        tot = [sum(s.src.values()) or 1.0 for s in sims]
        share = sum(s.src.get("mission", 0.0) / t for s, t in zip(sims, tot)) / len(sims)
        share10 = sum((s.src10 or s.src).get("mission", 0.0) / (sum((s.src10 or s.src).values()) or 1.0) for s in sims) / len(sims)
        per10 = sum(sum(1 for x in s.mission_times if x <= 600) for s in sims) / len(sims)
        felt = [r / c for s in sims for r, c in s.mission_felt if c > 0]
        summary[kind] = dict(first=sum(first) / len(first) if first else math.inf, gap=gap, ten=ten, peak=best.peak[0], lv10=lv10,
                             gap10=gap10, share=share, share10=share10, per10=per10, felt=sum(felt) / len(felt) if felt else 0.0)
        print("%-22s %8s %5.0f+%-4.0f %10.0f %10.1f  %s" % (
            PROFILES[kind]["name"], "%.1f" % summary[kind]["first"] if first else "-", ten, lv10, gap, best.peak[0], fmt_shares(best.peak[1])))

    print("\nKlikanie, niespodzianki, misje (z prawdziwych plikow konfiguracji):")
    print("%-22s %8s %8s %9s %9s %9s %9s %9s" % ("gracz", "klik x", "niesp. x", "kupno/10m", "przerwa10", "misji/10m", "misje %", "misje %10m"))
    for kind in results:
        st, sm = PROFILES[kind], summary[kind]
        print("%-22s %8.2f %8.2f %9.1f %9.0f %9.1f %8.1f%% %9.1f%%" % (
            st["name"], st["click"], st["surprise"], 600.0 / max(1.0, sm["ten"] + sm["lv10"]), sm["gap10"], sm["per10"], sm["share"] * 100, sm["share10"] * 100))
    print("nagroda misji w ulamku ceny nastepnego zakupu (srednia): " + ", ".join("%s %.0f%%" % (PROFILES[k]["name"], summary[k]["felt"] * 100) for k in ("casual", "active")))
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
    items = cfg["purchases"]["purchases"]
    lvr = cfg["purchases"].get("levels")
    top_level = max((p["level"] * lvr["growth"] ** (min(lvr["max"], lvr["per"] * (len(items) - i)) - 1) for i, p in enumerate(items) if "level" in p), default=0) if lvr else 0
    biggest = max(
        ("poziom", top_level),
        ("cena", max(p["price"] for p in cfg["purchases"]["purchases"]) * r["priceGrowth"] ** min(50, r.get("rebirthCap", 50))),
        ("stos", top * f["fillSeconds"]),
        ("duza paczka", top * 60 * cfg["catalog"]["large"]["minutes"] if "large" in packs else 0),
        ("offline", top * (f["offlineFraction"] + 0.2) * (f["offlineLimit"] + 7200)),
        key=lambda x: x[1])
    print("Najwieksza liczba po 50 rebirth: %s %.3g = %.2g%% z 2^53" % (biggest[0], biggest[1], biggest[1] / MAX_INT * 100))

    bad = []
    # Turbo increases the payout ceiling, never the minting budget. The base model already spends it.
    sc = cfg["surprises"]
    boosted = dict(sc, seconds={k: v + (0 if k == "Pinata" else cfg["stars"]["turboSeconds"]) for k, v in sc["seconds"].items()})
    if surprise_extra(boosted) != surprise_extra(sc):
        bad.append("Recalculate surprise income for Turbo")
    baseline = dict(cfg, stars=dict(cfg["stars"], disabled=True))
    active = results["active"]
    base = [run_player(baseline, "active", s, args.runs, args.quote_floor) for s in range(args.seeds)]
    speed = 1 - sum(sum(p.runs) for p in active) / sum(sum(p.runs) for p in base)
    print("Gwiazdki: %.1f / 10 min, karmienie co %.1f min, pierwsze bez ulepszen %.1f min, skrocenie wszystkich %.2f%%" % (
        sum(p.stars10 for p in active) / len(active), sum(p.clock for p in active) / max(1, sum(p.feeds for p in active)) / 60,
        sum(p.runs[0] for p in base) / len(base), speed * 100))
    if speed > 0.10:
        bad.append("Stars accelerate rebirth by more than 10%")
    for kind in ("casual", "calm", "active"):
        sims = results[kind]
        firsts = [x.shop_first for x in sims if x.shop_first is not None]
        dones = [x.shop_done for x in sims if x.shop_done is not None]
        print("  %-18s gwiazdki w 10 min %.1f, pierwsza rzecz w sklepie po %s min, caly sklep po %s min (%d/%d ziaren)" % (
            PROFILES[kind]["name"], sum(x.stars10 for x in sims) / len(sims),
            "%.1f" % (sum(firsts) / len(firsts) / 60) if firsts else "-", "%.0f" % (sum(dones) / len(dones) / 60) if dones else "-", len(dones), len(sims)))
    fr = results["friends"]
    print("  serduszka (znajomi): %.1f%% monet przez serduszka, 1. rebirth %.1f min" % (
        sum(x.src.get("heart", 0.0) / (sum(x.src.values()) or 1.0) for x in fr) / len(fr) * 100, sum(x.runs[0] for x in fr) / len(fr)))
    if not 10 <= sum(p.stars10 for p in active) / len(active) <= 15:
        bad.append("gwiazdki w 10 min %.1f poza 10-15" % (sum(p.stars10 for p in active) / len(active)))

    def table(kind):
        rows = []
        for n in range(args.runs):
            got = [x.runs[n] for x in results[kind] if len(x.runs) > n]
            rows.append(sum(got) / len(got) if len(got) == len(results[kind]) else math.nan)
        return rows

    # With machine levels the target is the active player (docs/AKCJA.md); the casual one may take longer.
    if not FIRST_LOW <= summary["active"]["first"] <= FIRST_HIGH:
        bad.append("1. rebirth aktywnego %.1f min poza %d-%d" % (summary["active"]["first"], FIRST_LOW, FIRST_HIGH))
    if not CASUAL_LOW <= summary["casual"]["first"] <= CASUAL_HIGH:
        bad.append("1. rebirth zwyklego %.1f min poza %d-%d" % (summary["casual"]["first"], CASUAL_LOW, CASUAL_HIGH))
    if summary["calm"]["first"] > CASUAL_HIGH:
        bad.append("1. rebirth spokojnego aktywnego %.1f min > %d" % (summary["calm"]["first"], CASUAL_HIGH))
    for kind in ("active", "friends", "payer", "payer_np", "payer_start"):
        if kind in summary:
            every = 600.0 / max(1.0, summary[kind]["ten"] + summary[kind]["lv10"])
            if every > EARLY_EVERY:
                bad.append("%s: w 10 min zakup co %.1f s > %d" % (PROFILES[kind]["name"], every, EARLY_EVERY))
    for kind in summary:
        if summary[kind]["share"] > MISSION_SHARE or summary[kind]["share10"] > MISSION_SHARE:
            bad.append("%s: misje %.1f%% (pierwsze 10 min %.1f%%) wszystkich monet > %d%%" % (
                PROFILES[kind]["name"], summary[kind]["share"] * 100, summary[kind]["share10"] * 100, MISSION_SHARE * 100))
    for kind in [k for k in ("payer", "payer_np", "payer_start") if k in PROFILES]:
        shortest = min(x for x in table(kind) if x == x)
        if shortest < RUN_FLOOR - 0.5:
            bad.append("%s: najkrotsze przejscie (srednia ziaren) %.1f min < %d" % (PROFILES[kind]["name"], shortest, RUN_FLOOR))
    for kind in ("casual", "calm", "active", "friends", "daily"):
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
    if biggest[1] > MAX_INT * BIG_SHARE:
        bad.append("najwieksza liczba %.3g = %.0f%% z 2^53 > %d%%" % (biggest[1], biggest[1] / MAX_INT * 100, BIG_SHARE * 100))
    for line in bad:
        print("BLAD:", line)
    if not bad:
        print("Wszystkie cele spelnione.")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
