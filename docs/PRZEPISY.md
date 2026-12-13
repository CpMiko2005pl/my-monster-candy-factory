# Złote Przepisy (stałe ulepszenia po rebirth)
Logika: `src/shared/Recipes` (+ `Config.json`, `tests/recipes.luau`). Panel: `src/client/RecipeUi`. Liczby: `python tools/recipes_sim.py`.
Za n-ty rebirth: 3 przepisy, potem +1 co 3 rebirthy, najwyżej 6. Tylko za grę. Dziewięć ulepszeń po 3 do 5 poziomów.

## Serwer
1. Zapis ma pole `recipes`. `state, gained = Recipes.load(C, dane.recipes, p.rebirths)` przy wczytaniu: brak pola lub uszkodzone daje `new()`,
   a za dawne rebirthy przepisy wpadają raz (ponowne wywołanie daje 0). Po każdym `Rebirth` zrób `Recipes.sync(C, state, p.rebirths)`.
2. `Recipes.effects(C, state)` oddaje jeden opis (liczby, domyślnie neutralne): `startCount` (po rebirth `p.count = startCount`, monety 0),
   `incomeMult` (mnoży `Economy.rate`, także napiwki i offline), `tipMult` (mnoży napiwek), `priceMult` (`ceil(Economy.price * priceMult)`),
   `orderMult` (mnoży odstęp zamówień smakosza), `fillMult` (mnoży `fillSeconds` Głodomora), `rainSecondsAdd` (do `rainSeconds`),
   `offlineFractionAdd` i `offlineLimitAdd` (do `offlineFraction` i `offlineLimit`), `walkSpeed` (mnoży WalkSpeed). Przelicz po zakupie i rebirth.
3. Żądania klienta (przez Guard, limit częstości): `BuyRecipe(id)` -> `Recipes.buy`, `RefundRecipes()` -> `Recipes.reset(C, state, os.time())`.
   Po każdej zmianie wyślij w `Snapshot` pole `recipes` (cały stan), by klient wywołał `handle.set`. Zapisuj razem z monetami.
4. Serwer odrzuca zwrot, gdy fabryka ma już zakupy (count > 0); przy `start` > 0 to znaczy: tylko zanim kupisz coś ponad start.
5. Zdarzenia analityki: `recipe_buy` (id, poziom), `recipe_refund` (ile). Zwrot raz na dobę UTC (`refundDay`), tylko gdy coś kupiono.

## Klient
`local h = RecipeUi.mount(playerGui, { buy = actions.buyRecipe, refund = actions.refundRecipes, click = actions.click })`.
`h.set(state, os.time())` po każdym Snapshot, `h.toggle()` z przycisku w menu (min. 44 px), `h.setLanguage("pl"|"en")`, `h.destroy()`.
Panel sam nie zmienia stanu: czeka na odpowiedź serwera. Ulepszenie `start` działa od następnego rebirth.

## Dodatkowo
Mistrzostwo (`mastery` w Config): darmowe +4% dochodu za każdy rebirth po szóstym, najwyżej +40%, także bez wydawania przepisów.
Bez niego bierni gracze mieliby 15. przejście ponad 45 min.
