"""What the automated player does. Every step raises Fail or Skip, Studio.step turns that into a line."""
import json, math, os, time

from driver import ROOT, Fail, Skip

with open(os.path.join(ROOT, "src", "shared", "Purchases.json"), encoding="utf-8") as f:
    CONFIG = json.load(f)
ITEMS = CONFIG["purchases"]
MENU = "LocalPlayer.PlayerGui.CandyUI.Safe.HUD.Menu."
PANEL = "LocalPlayer.PlayerGui.CandyUI.Safe.Shade.Panel."
WINDOWS = ["shop", "album", "gift", "rebirth", "settings"]


def price(index, rebirths=0):
    base = ITEMS[index]["price"]
    return math.ceil(base * CONFIG["rebirth"]["priceGrowth"] ** min(rebirths, CONFIG["rebirth"].get("rebirthCap", 1e9))) if base else 0


def income(count, rebirths=0):
    base, mul = 0, 1
    for item in ITEMS[:count]:
        if item["kind"] == "machine":
            base += item["value"]
        else:
            mul *= item["value"]
    return base * mul * (1 + CONFIG["rebirth"]["incomeBonus"] * min(rebirths, CONFIG["rebirth"].get("rebirthCap", 1e9)))


class Game:
    def __init__(self, studio):
        self.s, self.gift_taken = studio, False

    def server(self):
        return self.s.luau("Server", "server_state")

    def client(self):
        return self.s.luau("Client", "client_state")

    def until(self, read, ok, seconds, what):
        end = time.time() + seconds
        while True:
            value = read()
            if ok(value):
                return value
            if time.time() > end:
                raise Fail(what(value) if callable(what) else what)
            time.sleep(0.5)

    # ---- entry and movement
    def enter(self):
        state = self.until(self.server, lambda v: v.get("Ready") is True, 45,
                           lambda v: "gracz nie jest Ready po 45 s: %s" % v)
        if not state.get("plot"):
            raise Fail("gracz nie dostał działki")
        if not state.get("net"):
            raise Fail("brak folderu ReplicatedStorage.Net")
        if state.get("count") != 0 or state.get("Coins") != 0:
            raise Fail("świeży gracz ma count=%s coins=%s" % (state.get("count"), state.get("Coins")))
        off = math.dist(state["pos"], state["origin"])
        if off > 8:
            raise Fail("postać %.0f studów od wejścia na swoją działkę" % off)
        view = self.client()
        if not view["ui"]:
            raise Fail("brak interfejsu CandyUI")
        return "%s, ekran %dx%d" % (state["plot"], *view["viewport"])

    def keyboard(self):
        before = self.server()["pos"]
        self.s.keys([{"action": "keyDown", "key_code": "S"}, {"action": "wait", "wait_time_ms": 700},
                     {"action": "keyUp", "key_code": "S"}, {"action": "wait", "wait_time_ms": 300}])
        after = self.server()["pos"]
        moved = math.dist(before, after)
        if moved < 3:
            raise Fail("klawisz S przesunął postać o %.1f studa" % moved)
        return "S: %.0f studów" % moved

    def walk(self, target):
        goal = [target[0], target[1] + 3, target[2]]
        self.s.walk(goal)
        at = self.server()["pos"]
        flat = math.hypot(at[0] - goal[0], at[2] - goal[2])
        if flat > 4:
            raise Fail("postać nie doszła: cel %s, stoi %s" % ([round(v) for v in goal], [round(v) for v in at]))

    def wait_money(self, need):
        def rich(v):
            return v["Coins"] + v["amount"] >= need
        state = self.server()
        if state["Coins"] >= need:
            return state
        if not rich(state):
            rate = state.get("Income") or 0
            if rate <= 0:
                raise Fail("dochód %s, a potrzeba %d monet" % (rate, need))
            wait = (need - state["Coins"] - state["amount"]) / rate
            if wait > self.s.left() - 60:
                raise Skip("zbieranie %d monet trwałoby %.0f s" % (need, wait))
            time.sleep(wait)
            state = self.until(self.server, rich, 20, lambda v: "monety nie rosną: %s na stosie" % v["amount"])
        return state

    def collect(self, need):
        state = self.wait_money(need)
        if state["Coins"] >= need:
            return "monety już w portfelu"
        before = state["Coins"]
        self.walk(state["Pile"])
        after = self.until(self.server, lambda v: v["Coins"] > before, 5, "stanąłem na stosie, portfel bez zmian")
        if after["Coins"] < need:
            raise Fail("po zebraniu %d monet, potrzeba %d" % (after["Coins"], need))
        return "%d -> %d" % (before, after["Coins"])

    def buy(self, number):
        """Buys item `number` (1-based) on foot."""
        state = self.server()
        if state["count"] >= number:
            return "kupione po drodze (postać przeszła po padzie)"
        if state["count"] != number - 1:
            raise Skip("nie ma poprzedniego zakupu")
        rebirths = state["Rebirths"]
        want = price(number - 1, rebirths)
        if state["price"] != want:
            raise Fail("cena na padzie %s, w Purchases.json %s" % (state["price"], want))
        self.collect(want)
        if self.server()["count"] < number:
            self.walk(self.server()["Pad"])
        try:
            self.until(self.server, lambda v: v["count"] >= number, 3, "")
        except Fail:
            # stood there already: step off and on again
            self.walk(self.server()["origin"])
            self.walk(self.server()["Pad"])
            self.until(self.server, lambda v: v["count"] >= number, 4,
                       lambda v: "stoję na padzie z %d monetami (cena %d), zakupu brak" % (v["Coins"], want))
        state = self.server()
        item = ITEMS[number - 1]["id"]
        if item not in state["built"]:
            raise Fail("kupione, ale brak modelu %s w Factory" % item)
        self.check_income(state, number)
        return "%s za %d, dochód %g/s" % (item, want, state["Income"])

    def check_income(self, state, count):
        want = income(count, state["Rebirths"]) * (2 if state["rain"] else 1)
        want *= state.get("FriendMultiplier") or 1
        if abs(state["Income"] - want) > want * 1e-6:
            raise Fail("dochód %g/s, z Purchases.json wychodzi %g/s" % (state["Income"], want))

    # ---- windows
    def open_window(self, key):
        for attempt in (1, 2):
            self.s.click(MENU + key)
            view = self.client()
            if view["open"]:
                return view, "" if attempt == 1 else "otworzyło się dopiero za drugim kliknięciem"
        raise Fail("kliknięcie przycisku %s nie otwiera okna" % key)

    def close_window(self):
        self.s.click(PANEL + "Header.Close")
        if self.client()["open"]:
            raise Fail("przycisk zamknięcia nie zamyka okna")

    def button(self, view, name, contains=".Panel."):
        for b in view["buttons"]:
            if b["name"] == name and contains in b["path"] + ".":
                return b
        raise Fail("w oknie nie ma przycisku %s" % name)

    def window(self, key):
        view, note = self.open_window(key)
        try:
            self.s.shot(key)
            extra = getattr(self, "in_" + key)(view)
        finally:
            if self.client()["open"]:
                self.close_window()
        return ", ".join(x for x in (note, extra) if x)

    def in_shop(self, view):
        counts = []
        for tab in ("products", "passes"):
            self.s.click(PANEL + "Body." + tab)
            view = self.client()
            buys = [b for b in view["buttons"] if b["name"] == "Buy"]
            if not buys:
                raise Fail("zakładka %s jest pusta" % tab)
            counts.append("%s: %d pozycji" % (tab, len(buys)))
            if tab == "products":
                self.s.shot("shop_products")
        return ", ".join(counts)

    def in_album(self, view):
        first = view["texts"]
        self.s.click(PANEL + "Body.next")
        second = self.client()["texts"]
        if second == first:
            raise Fail("strzałka następnej strony nic nie zmienia")
        self.s.click(PANEL + "Body.prev")
        if self.client()["texts"] != first:
            raise Fail("strzałka wstecz nie wraca na pierwszą stronę")
        return "strony działają"

    def in_gift(self, view):
        action = self.button(view, "Action")
        if not action["active"]:
            raise Fail("świeży gracz nie może odebrać prezentu: %s" % action["text"])
        before = self.server()["Coins"]
        self.s.click(PANEL + "Body.Action")
        got = self.until(self.server, lambda v: v["Coins"] != before, 4, "kliknięcie nie dało prezentu")["Coins"] - before
        self.gift_taken = True
        view = self.client()
        if view["open"] and self.button(view, "Action")["active"]:
            raise Fail("po odebraniu przycisk dalej jest aktywny")
        self.s.click(PANEL + "Body.Action")
        if self.server()["Coins"] != before + got:
            raise Fail("drugie kliknięcie dało drugi prezent")
        return "+%d monet, drugi raz nic" % got

    def in_rebirth(self, view):
        if self.button(view, "Action")["active"]:
            raise Fail("rebirth aktywny bez kompletu")
        self.s.click(PANEL + "Body.Action")
        if self.server()["Rebirths"] != 0:
            raise Fail("rebirth bez kompletu")
        return "zablokowany bez kompletu"

    def in_settings(self, view):
        if "settings" not in self.server():
            raise Skip("hak testowy nie działa, nie widać ustawień na serwerze")
        for key in ("music", "effects", "language"):
            old = self.server()["settings"][key]
            self.s.click(PANEL + "Body.%s.Toggle" % key)
            self.until(self.server, lambda v: v["settings"][key] != old, 3,
                       "przełącznik %s nie zmienia ustawienia na serwerze" % key)
            if key == "language":
                self.s.shot("settings_other_language")
            self.s.click(PANEL + "Body.%s.Toggle" % key)
            self.until(self.server, lambda v: v["settings"][key] == old, 3, "przełącznik %s nie wraca" % key)
        return "3 przełączniki dochodzą do serwera"

    def layout(self, phone):
        """Buttons of the HUD and of every window: at least 44 px, on screen, clear of jump and joystick."""
        problems = []

        def check(view, where):
            safe = view.get("safe")
            panel = view.get("panel")
            for b in view["buttons"]:
                x, y, w, h = b["rect"]
                if ".Items." in b["path"] and panel and y + h > panel[1] + panel[3]:
                    continue  # scrolled out of the list
                label = "%s/%s" % (where, b["name"])
                if w < 43.5 or h < 43.5:
                    problems.append("%s ma %dx%d px" % (label, w, h))
                if safe and (x < safe[0] - 1 or y < safe[1] - 1 or x + w > safe[0] + safe[2] + 1
                             or y + h > safe[1] + safe[3] + 1):
                    problems.append("%s wystaje poza ekran (%d,%d %dx%d)" % (label, x, y, w, h))
                for t in view["touch"]:
                    tx, ty, tw, th = t["rect"]
                    if min(x + w, tx + tw) - max(x, tx) > 8 and min(y + h, ty + th) - max(y, ty) > 8:
                        problems.append("%s leży pod %s" % (label, t["name"]))

        check(self.client(), "HUD")
        for key in WINDOWS:
            view, _ = self.open_window(key)
            check(view, key)
            self.close_window()
        if problems:
            raise Fail("; ".join(sorted(set(problems))[:8]))
        touch = self.client()["touch"]
        return "przyciski ≥44 px i na ekranie" + (", sprawdzone z %d kontrolkami dotyku" % len(touch) if phone else "")

    # ---- hostile client, gourmet, speed-up, rebirth
    def hostile(self):
        before = self.server()
        result = self.s.luau("Client", "hostile")
        if not result.get("net"):
            raise Skip("brak Net")
        after = self.server()
        for key in ("count", "Rebirths", "Coins", "settings"):
            if before.get(key) != after.get(key):
                raise Fail("śmieciowe żądania zmieniły %s: %s -> %s" % (key, before.get(key), after.get(key)))
        return "%d żądań w %d zdarzeń, stan bez zmian" % (result["fired"], result["events"])

    def gourmet(self):
        mods = self.s.luau("Client", "modules")
        missing = [m for m in ("Customers", "Monsters") if not mods.get(m)]
        if missing:
            raise Skip("klient nie ma modułu %s, smakosza nie da się zobaczyć" % ", ".join(missing))
        seconds = int(min(55, self.s.left() - 30))
        found = self.s.luau("Client", "gourmet_wait", seconds=max(5, seconds))
        if found.get("error"):
            raise Fail(found["error"])
        if not found["button"]:
            why = "gui jest, ale niewidoczne" if found.get("hidden") else "brak gui Gourmet"
            raise Fail("przez %d s nie pojawił się przycisk smakosza (%s)" % (seconds, why))
        self.s.shot("gourmet")
        before = self.server()["Coins"]
        self.s.click("LocalPlayer.PlayerGui.Gourmet.Serve")
        after = self.until(self.server, lambda v: v["Coins"] > before, 4, "kliknięcie SERVE nie dało napiwku")
        return "napiwek +%d" % (after["Coins"] - before)

    def accelerate(self):
        result = self.s.luau("Server", "accelerate", target=len(ITEMS))
        if result.get("error"):
            raise Fail("%s (kupione %s)" % (result["error"], result.get("count")))
        state = self.server()
        absent = [i["id"] for i in ITEMS if i["id"] not in state["built"]]
        if absent:
            raise Fail("kupione, ale bez modelu: %s" % ", ".join(absent))
        if state["CanRebirth"] is not True:
            raise Fail("24 zakupy, a CanRebirth=%s" % state["CanRebirth"])
        self.check_income(state, len(ITEMS))
        return "24/24, dochód %g/s" % state["Income"]

    def factory_shot(self, label):
        state = self.server()
        path_args = [str(round(v, 1)) for v in state["cam"] + state["look"]]
        self.s.shot_from(label, path_args)

    def rebirth(self):
        state = self.server()
        if state["count"] != len(ITEMS):
            raise Skip("nie ma kompletu")
        self.walk(state["origin"])
        self.walk(self.server()["Pad"])
        try:
            self.until(self.client, lambda v: v["open"], 4, "")
        except Fail:
            raise Fail("wejście na końcowy pad nie otwiera okna potwierdzenia")
        if self.server()["Rebirths"] != 0:
            raise Fail("rebirth bez potwierdzenia")
        self.s.shot("rebirth_confirm")
        if not self.button(self.client(), "Action")["active"]:
            raise Fail("potwierdzenie zablokowane mimo kompletu")
        self.s.click(PANEL + "Body.Action")
        state = self.until(self.server, lambda v: v["Rebirths"] == 1, 5, "kliknięcie potwierdzenia nie robi rebirth")
        if self.client()["open"]:
            self.close_window()
        if state["count"] != 0 or state["Coins"] != 0 or state["built"] or state["CanRebirth"]:
            raise Fail("po rebirth: count=%s coins=%s modele=%s CanRebirth=%s" %
                       (state["count"], state["Coins"], state["built"], state["CanRebirth"]))
        return "Rebirths=1, fabryka i portfel puste"

    def after_rebirth(self):
        state = self.server()
        if state["Rebirths"] != 1:
            raise Skip("nie było rebirth")
        self.buy(1)
        state = self.server()
        if state["price"] != price(1, 1):
            raise Fail("druga cena po rebirth %s, powinna być %d" % (state["price"], price(1, 1)))
        return "dochód %g/s (+50%%), następna cena %d" % (state["Income"], state["price"])
