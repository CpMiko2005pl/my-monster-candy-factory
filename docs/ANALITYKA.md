# Analityka i liczby na żywo

## Podłączenie (serwer)
- `local a = Analytics.Events.new({ service = game:GetService("AnalyticsService"), enums = Enum, clock = os.clock, players = function() return #Players:GetPlayers() end })`, potem co 1 s `a.flush()`.
- Po wczytaniu zapisu `a.join(player, data)`. W `PlayerRemoving` i przed Kick: `a.leave(player)` (przy `BindToClose` dla każdego).
- `a.purchase(player, count, id, cena, saldoPo)`, `a.earn(player, "collect"|"tip"|"gift"|"offline"|"pack", kwota, saldoPo)`, `a.rebirth(player, rebirths, coinsPrzedZerem)`.
- `a.shopOpen(player)`, `a.order(player, "offered"|"served"|"missed")`, `a.saveError(player, "load"|"autosave"|"final"|"purchase")`.
- Otwarcia sklepu klient dziś serwerowi nie zgłasza (brak zdarzenia w `LACZNIK.md`): potrzebne np. `ShopOpened` przez Guard.
- `local live = LiveConfig.new(FeatureConfig, Purchases)`, `task.spawn(live.connect, game:GetService("ConfigService"), task.wait)`.
- Moduły z Shared czytają pliki wprost, więc liczby na żywo działają tylko przez: `Economy.rate(live.economy(), p)`; `Gourmet.serve(o, t, id, live.tipRate(stawka))`; `o = live.schedule(przed, Gourmet.tick(przed, t, u, v, n), t, u)`; `live.income(Gobbler.income(...), g, t)`; `g = live.rain(g, Gobbler.feed/rain(g, ...), t)` (z `feed` bierz też drugi wynik osobno).

## Co zobaczysz w Creator Hub (tylko opublikowana gra, nie Studio)
- Lejek onboarding: join, free_machine, first_collect, purchase_2/5/12, first_rebirth; pole 1 = minuta od wejścia. Tylko gracze bez rebirth.
- `session_end` (wartość = sekundy; pola: liczba zakupów, rebirth, czas): gdzie gracze odchodzą także między krokami lejka.
- Ekonomia `Coins`: źródła collect, gourmet_tip, daily_gift, offline_income, coin_pack; wydatki = id zakupu i rebirth_reset.
- Liczniki `shop_open`, `gourmet`, `save_error`, `rebirth`; sumuj wartość, nie liczbę zdarzeń.
- Bez nazw, UserId i tekstów błędów. Limit Roblox 120 + 20×CCU/min; bierzemy najwyżej 18/min na gracza, źródła i liczniki sumujemy 60 s. Po błędzie usługi 3 próby, potem zdarzenie przepada.

## Klucze ConfigService (Creator Hub → Configs; poza granicami zostaje wartość z plików)
`tip_seconds` 5–60, `order_min_seconds` 25–180, `order_max_seconds` 25–240 (min ≤ max), `rain_multiplier` 1–3, `rain_seconds` 30–300, `rebirth_income_bonus` 0.1–1.5.
Cen na żywo nie ma.

## Symulacja: `python tools/playtime.py` (napiwki i deszcz 2x; bez przepustek, albumu, prezentów, offline)
| Gracz (minuta rebirth 1 / 5) | dziś | propozycja | przerwy > 4 min, dziś → propozycja |
| --- | --- | --- | --- |
| aktywny (obsługuje wszystko) | 26 / 100 | 36 / 136 | 0 → 0 |
| zwykły (zagląda co 30 s, połowa zamówień) | 33 / 128 | 44 / 172 | 0 → do 2 po 248 s (zakupy 15, 18, 21) |
| zostawia włączoną (5 min gry, potem co 10 min) | 66 / 365 | 86 / 415 | 35 → 40, po ok. 10 min (to rytm wizyt) |

## Propozycja (nie wdrożona, `Purchases.json` nie jest mój)
Nowe ceny zakupów 13–24 (`--wait 250`; 1–12 bez zmian, więc pierwsze 10 minut zostaje):
560000, 670000, 2300000, 3500000, 4800000, 20000000, 23000000, 35000000, 160000000, 240000000, 310000000, 460000000.
Na kopii: `balance.py` przechodzi (bez bonusów 59 min zamiast 43, najdłuższe czekanie 256 s), testy economy, purchases, features_balance i session też. Zapas w `features_balance` mały (3514 z 3600 s).
Po wdrożeniu poprawić w `DESIGN.md` „ok. 43 min”. Samo mnożenie cen ×1,5 odpada: czekanie 371 s i `balance.py` pada.
