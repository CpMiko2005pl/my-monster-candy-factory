# Próby testera

Tester gra od pustego profilu przez ok. 5 minut, tak jak dziecko: chodzi po zakupy pieszo, klika maszyny, zbiera stos, podnosi poziomy, obsługuje smakosza i patrzy na niespodzianki. Automat: `.agenci/tester/round.py` (Studio tylko przez `tools/studio.py`), surowe wyniki: `.agenci/tester/runda_*.txt`, zrzuty: `.agenci/zrzuty/tester/`. Co trzecia runda jest na symulatorze telefonu. Ocena 1–5: „czy dziecko by się bawiło” (5 = nie odchodzi od ekranu).

Zliczane są też cele z [AKCJA.md](AKCJA.md): ile zakupów i ulepszeń wpada w 5 minut, czy od 3. minuty są co najmniej 3 rzeczy do zrobienia, czy coś dzieje się samo co 20–40 s i czy ręczne zbieranie kasy kończy się po ok. 4 minutach.

| Runda | Godzina | Commit | Ekran | Zakupy | Poziomy | Ocena |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 15.12 21:30 | 2d26e3d | komputer | 7 | 12 | 3 |

## Runda 0 (bez Studio) — 15.12, przed pierwszą grą

- `python tools/check.py` na commicie startowym rundy 1: wszystkie testy OK (w tym nowe abuse_tap, abuse_catch, abuse_levelup, levels, surprises, clicks). To tylko testy Lune, jeszcze nie gra.
- W repo nie ma `src/client/Levels`: serwer poziomów jest gotowy, ale gracz nie ma czym klikać ulepszeń (robi to PoziomyUI). W rundach poziomy podnoszę tym samym żądaniem `LevelUp`, które wyśle panel, i osobno zaznaczam brak przycisków.

## Runda 1 — 15.12 21:30, commit 2d26e3d, komputer

Surowy wynik: `.agenci/tester/runda_1215_2130_pc.txt`, arkusz: `.agenci/zrzuty/tester/arkusz_2130.jpg`. Gra trwała ok. 3,6 minuty samej pętli w oknie 5 minut (reszta: build i wejście).

- **Działało:** wejście od pustego profilu (count 0, coins 0), 7 zakupów pieszo, pasek kombo doszedł do 76 i włączył się Cukrowy Szał, smakosz obsłużony 4 razy przez prawdziwy przycisk „Podaj” (+39 do +503), niespodzianka SurpriseMeteor pojawiła się sama z napisem prowadzącym, konsola serwera i klienta bez błędów i bez ostrzeżeń.
- **Liczby AKCJI:** 7 zakupów i 12 kupionych poziomów, czyli ulepszenie średnio co ok. 11 s; na końcu truskawkowa maszyna miała poziom 13, dochód 121,8/s. Cel „ulepszenie co 10–15 s” spełniony, ale automat klikał bez przerwy (140 dotknięć), więc u spokojnego dziecka będzie wolniej. Taśmy do kasy nie sprawdzono, bo włącza się od 10. zakupu, a doszedłem do 7.
- **Brak poziomu dla gracza:** przycisków poziomów jeszcze nie było w tej wersji (PoziomyUI wylądowało o 21:36, po rundzie), więc poziomy kupowałem żądaniem `LevelUp`. Serwer reagował dobrze, ale prawdziwe dziecko nie miało czym tego kliknąć. Runda 2 sprawdzi panel.
- **Znalezisko 1 (zgłoszone Poziomom):** zbieranie stosu działa tylko w chwili wejścia na stos. Kto stoi na stosie i klika maszyny, ten nie zbiera nowo narosłych monet, dopóki nie zejdzie i nie wejdzie znów. W nowej grze stanie w miejscu i klikanie to główny sposób gry, więc dziecko zobaczy rosnący stos pod nogami i pusty portfel. Powtórzenie: kup maszynę, stań na stosie, klikaj maszynę przez minutę: `Amount` rośnie, `Coins` nie. Dowód w surowym wyniku: zakupy 3, 6 i 7 zgłosiły „stanąłem na stosie, portfel bez zmian”, bo postać już na nim stała.
- **Znalezisko 2 (zgłoszone Testom):** `tools/e2e/steps.py` liczy dochód bez poziomów, więc po każdym `LevelUp` zgłasza fałszywy błąd (u mnie „dochód 120,4/s, z Purchases.json wychodzi 97,0/s”). Dochód gry jest dobry: ręcznie z wzoru `Levels.rate` wyszło 120,6/s. Dopóki e2e nie kupuje poziomów, błąd się nie pokaże, ale pierwsza próba z poziomami da czerwony wynik bez winy gry.
- **Niesprawdzone:** kliknięcie myszą prosto w maszynę (automat umie klikać tylko przyciski ekranowe; w rundzie 2 klikam po współrzędnych ekranu), złapanie niespodzianki przez `Catch` (widziałem model, nie klikałem), taśma od 10. zakupu, telefon.
- **Wygląd i nuda:** po pierwszej minucie fabryka żyje: cukierki na taśmie, potwory przy okienku, pasek kombo na dole, stos monet rośnie pod nogami. Pusto jest na starcie (różowa działka i brązowe wzgórze w tle) oraz między zakupami 5–7, gdy przy braku panelu poziomów jedyną czynnością było klikanie tej samej maszyny. Ocena **3/5**: dziecko ma co klikać, ale bez widocznych przycisków ulepszeń po dwóch minutach zaczyna się powtarzalność.
