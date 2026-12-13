# Wydajność

Pomiar: `python tools/perf.py <imię> <etykieta> 6 [level1|level2|level3]` po `reload` i `play`. Dzieli czas skryptów na moduły (ScriptProfilerService), liczy wywołania rysowania i ruszające się części.
**Nie patrz na klatki w Studio.** Okno bez fokusu dostaje stałe 66,7 ms na klatkę (15 kl./s), także przy jednej fabryce. Stąd wzięło się 14,8 kl./s.

| 6 pełnych fabryk, widok z działki | przed | poziom 3 (komputer) | poziom 2 (telefon) | poziom 1 (słaby telefon) |
| --- | --- | --- | --- | --- |
| skrypty klienta, ms na klatkę | 6,28 | 4,24 | 3,68 | 3,02 |
| w tym skrypty samego Robloxa | 0,79 | 0,69 | 0,63 | 0,60 |
| części ruszane w klatce | 881 | 676 | 550 | 434 |
| wywołania rysowania | 205 | 198 | 198 | 194 |
| trójkąty (tys., waha się z klientami) | 388 | 395 | 363 | 325 |

Moduły przed → poziom 3 (ms): Monsters 2,42 → 1,56, FactoryFx 1,11 → 1,09, WorldFx 0,65 → 0,03 (Głodomór poza ekranem stoi), Holiday 0,58 → 0,40, Guide 0,42 → 0,16. Serwer: 0,03 ms.
Symulowany telefon w Studio: start na poziomie 2, skrypty 3,19 ms. Obiekty w świecie co minutę przy 6 fabrykach: 9284, 9590, 9661, 9633, 9519 (4 minuty, bez wzrostu).
Jedna fabryka: 4,64 ms i 195 wywołań, czyli sąsiedzi prawie nic nie dokładają. Pomiary różnią się między próbami o kilkanaście procent, bo na komputerze pracuje wiele programów.

## Jak działa `src/client/Quality`
- Start: ekran dotykowy 2, reszta 3. Średnia klatka dłuższa niż 24 ms przez 6 s obniża poziom, 40 s płynnej gry podnosi, ale nigdy do poziomu, który już zawiódł. W Studio poziom się nie zmienia sam, ustawia go lokalny atrybut `workspace.QualityLevel`.
- `Quality.interval(camera, pozycja, promień)`: co ile sekund ruszać rzecz, 0 co klatkę, nil poza ekranem. `Quality.guests(n)`: ilu klientów pokazać (100%, 60%, 35%).
- Poziom 1 wyłącza też cienie, poświatę i lampy na mapie. Obraz jest wtedy jaśniejszy i bardziej płaski.

## Sprawdzone i odrzucone
- Scalanie brył i ukrywanie modułów: ukrycie całych fabryk (2604 części) zmienia liczbę wywołań o ok. 15, bo silnik sam grupuje jednakowe bryły.
- Chowanie drobnych odległych części: 1954 ukryte dają 10% mniej trójkątów i tyle samo wywołań.
- StreamingEnabled: wyłączone. Mapa to ok. 5700 części, a moduły trzymają odwołania do wszystkich działek.

## Czego nie wiadomo bez telefonu
Liczba klatek, nagrzewanie, pamięć i czas karty graficznej. Cienie w Studio nie były rysowane (0 wywołań), więc ich koszt jest nieznany. Próg 24 ms i podział na poziomy to założenia. Pierwsza próba: średni telefon, 6 pełnych fabryk, 10 minut, F9 lub MicroProfiler.
