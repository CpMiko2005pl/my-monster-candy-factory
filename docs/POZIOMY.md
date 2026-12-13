# Poziomy maszyn i taśma do kasy

## Stan 13.12 i następny krok
**Działa:** w grze jeszcze nic z tej części. Nie ma wpiętego ani jednego pliku, więc gra zachowuje się jak przedtem. Jest tylko model liczbowy: `python tools/levels_sim.py` (nie jest częścią `check.py`).
**Nie działa / nie zaczęte:** kod serwera i klienta, `LevelUp`, panel „Ulepsz”, progi, kilka płytek naraz, darmowa taśma, zmiana `fullbalance.py`, `BALANS.md`, `Purchases.json` i `tests/soak`. Przepustka `auto` jest nadal w katalogu.

### Co wyszło z modelu
- Bez ograniczenia poziomów gracz, który wydaje wszystko na ulepszenia, nigdy nie odkłada na zakup: pierwszy rebirth 80–140 min zamiast 30. Dotyczy to każdej sprawdzonej ceny.
- Rozwiązanie: limit zależny od postępu, `limit = 5 × (kupione rzeczy − numer rzeczy + 1)`, od 5 do 100. Każdy zakup fabryki odblokowuje +5 poziomów wszystkim starszym maszynom.
- Proponowane liczby: cena poziomu ×1,17, maszyna +10% na poziom, bramka +2% do wspólnej premii bramek, progi 10/25/50/100 podwajają. Ceny startowe poziomu i nowe ceny 24 zakupów wypisuje skrypt.

| Gracz (dochód z klikaniem i premiami) | 1. rebirth | Momenty zakupu w 10 min | Zakupy fabryki w 10 min | Najdłuższe czekanie na zakup |
| --- | --- | --- | --- | --- |
| aktywny, rozsądny (×1,8) | 28,8 min | 113 | 14 | 150 s |
| aktywny, wydaje wszystko, najlepsze najpierw | 30,0 min | 122 | 14 | 160 s |
| aktywny, zawsze najtańsze | 32,8 min | 118 | 14 | 178 s |
| zagląda co 30 s (×1,4) | 39–41 min | 27–30 | 12 | 215 s |
| dochód ×4 (płacący) | 16,9 min | 145 | 17 | 81 s |
| nie kupuje poziomów wcale | nie kończy w 4 h | 7 | 7 | — |

To uproszczony model: jedno przejście, bez deszczu, Przepisów i kolejnych rebirth. Uwagi: kto wydaje wszystko, ma 3 lub więcej rzeczy do kupienia tylko przez 26% czasu (reszta na limicie), więc kilka płytek naraz jest potrzebne. Kto pomija poziomy, utknie, więc przewodnik musi do nich prowadzić.

### Plan wpięcia (jeszcze niesprawdzony)
1. `levels = {max, per, growth, step, gateStep, marks}` i pole `level` (cena) przy każdym zakupie w `Purchases.json`. Czysta logika w `src/shared/Levels`, używana przez `Economy.rate`; konfiguracja bez `levels` (lód) działa po staremu.
2. Zapis `p.levels`, brak pola oznacza poziom 1. Zmieniać przez kopię tabeli, bo `Session.save` kopiuje profil płytko. Zerować w `Economy.rebirth` i przy `RefundRecipes`.
3. `LevelUp(id, 1 | 10 | -1)`: `Settings.cooldowns`, `Requests.valid`, obsługa w `Actions`. Najpierw `step()`, potem tylko `Coins` i `Lv_<id>`, bez pełnego `Snapshot` przy każdym kliknięciu. Testy: `tests/levels*.luau`, `abuse_requests`.
4. Taśma do kasy od 10. zakupu (w modelu 4:00) lub po pierwszym rebirth, bez nowego pola zapisu. Dochód idzie prosto do portfela, stos zbiera małą premię za podejście. `auto`: `enabled = false`. Księga w `tests/soak/Ledger.luau` musi to liczyć.
5. Kilka płytek: `count` zostaje kupionym początkiem listy, rzeczy kupione wcześniej trafiają do `p.ahead = {[id] = true}`. Stare zapisy pozostają ważne bez przenoszenia.
6. Potem progi (wygląd, `Juice`), `fullbalance.py`, `BALANS.md` i próba w Studio od pustego profilu.
