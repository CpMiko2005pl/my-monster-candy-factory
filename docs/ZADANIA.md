# Zadania dzienne i kody
Pliki: `src/shared/Quests`, `src/server/Codes`, `src/client/QuestUi`, testy `tests/quests.luau`, `tests/codes.luau`. Nic nie jest wpięte; wszystko to funkcje czyste (stan w, nowy stan out).
## Zasady
- 3 zadania na dzień UTC (granica co do sekundy): 2 krótkie po 0,5 min dochodu, 1 długie za 1 min, każde o czym innym. 13 zadań w `Quests/Config.luau`.
- Dobór z ziarna dzień + UserId według etapu (`Context`): bez maszyny nie ma zbierania, smakoszy i karmienia; odkrywanie tylko gdy zostało ≥ 6 gatunków; zakupy i rebirth liczy `Pace` z cen. Test przechodzi wszystkie etapy i pilnuje 3..15 min.
- Postęp liczy serwer z własnych zdarzeń (`Daily.record`). Klient wysyła tylko `ClaimQuest(numer)` i `RedeemCode(tekst)`.
- Nagroda = minuty × 60 × dochód z chwili wykonania (min. 2 monety/s), zapisana przy wykonaniu, więc zwlekanie z odbiorem nic nie daje. Odbiór raz. Cofnięty zegar nic nie daje. Nieodebrane wczorajsze wypłaca `roll` przy zmianie dnia, bez kar.
- Stare zapisy: `Daily.load(p.quests)`, `Redeem.load(p.codes)` dają świeży stan, gdy pola brak lub są uszkodzone.
## Wpięcie (Serwer)
1. Zapisuj `quests` i `codes`. Przed każdym wywołaniem `Daily.roll(s, os.time(), ctx, userId)` i dodaj zwrócone monety. `ctx` = {count, rebirths, undiscovered = 24 − album, economy = Purchases.json}.
2. `Daily.record(s, event, amount, rate, os.time())`: `collect` (zebranie >0), `gourmet`, `buy`, `discover` (Album.serve dał nowy stan), `rebirth` (po resecie), `feed` (sekundy sprzedaży gracza = zebrane monety / stawka), `online` (co ≤ 30 s, sekundy).
3. Sieć: `Quests` (S→K, `Daily.view`), `ClaimQuest`(number) → `Daily.claim`, `RedeemCode`(string) → `Redeem.redeem(s, text, os.time(), rate)`, `CodeResult`(reason, coins). Guard: ClaimQuest 0,5 s, RedeemCode 1 s. Monety dodaj razem ze stanem.
4. Kody w `src/server/Codes/List.luau`, trzy przykładowe z `enabled = false`. Wielkość liter bez znaczenia, ≤ 24 znaki, 5 pudeł w 10 min = blokada 5 min, raz na gracza, wyłączony wygląda jak nieistniejący.
## Wpięcie (Klient)
`QuestUi.mount(playerGui, {click, claim, redeem})` daje `setQuests(view)`, `setCodeResult(reason, coins)`, `setLanguage`, `open/close/toggle`, `setLauncherVisible`, `destroy`. Przycisk leży przy prawej krawędzi pod menu, daleko od joysticka.
## Wpływ na pierwszy rebirth (`.agenci/zadania/sim.py`, kopia pętli z `tools/playtime.py`)
Bazowo aktywny 30,8 min, zwykły 36,0 min. Najgorszy moment odbioru wszystkiego naraz:
- dzień zadań (2 min): -3,3% / -5,3%; z kodami (2,5 min): -4,7% / -6,4%;
- dwa dni (bieg przez północ) i kody (4,5 min): -8,7% / -9,4%. Typowo -3,2% / -4,7%.
Budżet kodów to 0,5 min razem (pilnuje test).
