# Próby testera

Tester gra od pustego profilu przez ok. 5 minut, tak jak dziecko: chodzi po zakupy pieszo, klika maszyny, zbiera stos, podnosi poziomy, obsługuje smakosza i patrzy na niespodzianki. Automat: `.agenci/tester/round.py` (Studio tylko przez `tools/studio.py`), surowe wyniki: `.agenci/tester/runda_*.txt`, zrzuty: `.agenci/zrzuty/tester/`. Co trzecia runda jest na symulatorze telefonu. Ocena 1–5: „czy dziecko by się bawiło” (5 = nie odchodzi od ekranu).

Zliczane są też cele z [AKCJA.md](AKCJA.md): ile zakupów i ulepszeń wpada w 5 minut, czy od 3. minuty są co najmniej 3 rzeczy do zrobienia, czy coś dzieje się samo co 20–40 s i czy ręczne zbieranie kasy kończy się po ok. 4 minutach.

| Runda | Godzina | Commit | Ekran | Zakupy | Poziomy | Ocena |
| --- | --- | --- | --- | --- | --- | --- |

## Runda 0 (bez Studio) — 15.12, przed pierwszą grą

- `python tools/check.py` na commicie startowym rundy 1: wszystkie testy OK (w tym nowe abuse_tap, abuse_catch, abuse_levelup, levels, surprises, clicks). To tylko testy Lune, jeszcze nie gra.
- W repo nie ma `src/client/Levels`: serwer poziomów jest gotowy, ale gracz nie ma czym klikać ulepszeń (robi to PoziomyUI). W rundach poziomy podnoszę tym samym żądaniem `LevelUp`, które wyśle panel, i osobno zaznaczam brak przycisków.
