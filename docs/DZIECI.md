# Boty-dzieci: jak gra czuje się minuta po minucie

`python tools/kids.py` gra pięcioma botami-dziećmi po 45 minut na 10 ziarnach na **prawdziwym kodzie serwera** w Lune (`tests/kids/Run.luau` na `tests/abuse_harness.luau` — tym samym harnessie, z którego powstał `tests/soak/World`; soak dzieli ceny przez 1500, więc do pomiaru tempa gry się nie nadaje, tu ceny są prawdziwe z `src/shared/Purchases.json`). Boty kupują przez stawanie na płytkach (też `PadA1/PadA2`), zbierają przez wejście na stos, klikają pakietami `Tap` jak klient (co 0,25 s, najwyżej 5 w pakiecie), ulepszają żądaniem `LevelUp`, łapią niespodzianki żądaniem `Catch` po dobiegnięciu w miejsce z `Surprises/Path`, obsługują smakosza z wiadomości `GourmetOrder`. Misje, Szał i taśma do kasy liczy serwer. Chodzenie trwa dystans/16 (prędkość postaci), reakcja na niespodziankę 0,8–2 s, na smakosza 1–3 s; dokładne reguły każdego bota są w tabeli `cfg` w `tests/kids/Run.luau`. Jedno uruchomienie całości trwa kilkanaście sekund; surowe linie czasu co 30 s lądują w `tests/kids/timeline.csv` (plik generowany, nie w repo).

Boty: **klikacz** (5–8 dotknięć/s, kupuje najtańszą rzecz: zakup fabryki albo poziom), **ulepszacz** (1,5 dotknięcia/s, wszystko wydaje na „Ulepsz wszystko" z panelu — budżet = cały portfel, potem +1 o najlepszym zysku za monetę, jak `src/client/Levels`), **zbieracz** (0,5 dotknięcia/s, co chwila chodzi do stosu, kupuje tylko zakupy fabryki, poziom tylko gdy każe misja), **roztargniony** (2 dotknięcia/s, kupuje rozsądnie, ale co 20–60 s znika na 30–90 s zostawiając włączoną grę), **maluch** (klika losowo 0–5/s, kupuje losową rzecz w zasięgu portfela, połowę kart misji ignoruje).

„Nowa rzecz" = zakup, poziom, ukończona misja, złapana niespodzianka, start Szału albo rebirth. „Nuda" = czas bez żadnej nowej rzeczy; u roztargnionego liczony w czasie faktycznej obecności (bez nieobecności). „Utknął" = nic nie da się kupić nawet po zebraniu całego stosu. „W zasięgu" w tabelach liczy tylko rzeczy do **kupienia** za portfel (zakupy z płytek + poziom każdej kupionej rzeczy); cel z `docs/AKCJA.md` mówi o rzeczach „do kupienia **lub zrobienia**", więc klikanie, misja i smakosz podnoszą prawdziwą liczbę ponad tę z tabeli.

<!-- KIDS:START -->
| Bot | taśma do kasy | 1. rebirth | szczyt zakupów/poziomów w 45 min | najdłuższa nuda (mediana / najgorsze ziarno) | nud >30 s | najdłużej nic nie stać (mediana / najgorzej) | od 3. minuty ≥3 rzeczy w zasięgu |
| --- | --- | --- | --- | --- | --- | --- | --- |
| klikacz | 2,6 min | 44,3 min (4/10) | 23 / 1493 | 50 s / 94 s | 4 | 96 s / 122 s | 37% próbek |
| ulepszacz | 3,4 min | — (0/10) | 21 / 1295 | 66 s / 95 s | 12 | 130 s / 135 s | 39% próbek |
| zbieracz | 5,9 min | — (0/10) | 15 / 440 | 91 s / 163 s | 30 | 5 s / 19 s | 99% próbek |
| roztargniony | 5,7 min | — (0/10) | 16 / 690 | 40 s / 47 s | 4 | 13 s / 24 s | 95% próbek |
| maluch | 4,8 min | — (0/10) | 14 / 450 | 34 s / 39 s | 2 | 2 s / 4 s | 100% próbek |

Najgorsza przerwa bez nowej rzeczy w fazie gry (mediana ziaren, s) i typowa liczba rzeczy w zasięgu portfela:

| Bot | 0-5 min | 5-10 min | 10-20 min | 20-45 min |
| --- | --- | --- | --- | --- |
| klikacz | 12 s / 0 | 17 s / 2 | 24 s / 0 | 26 s / 0 |
| ulepszacz | 15 s / 0 | 28 s / 1 | 34 s / 1 | 51 s / 1 |
| zbieracz | 39 s / 3 | 58 s / 5 | 69 s / 8 | 64 s / 12 |
| roztargniony | 4 s / 2 | 16 s / 6 | 34 s / 9 | 28 s / 12 |
| maluch | 6 s / 3 | 25 s / 6 | 6 s / 9 | 22 s / 12 |

Zakupy fabryki i utknięcia (mediana ziaren):

| Bot | najdłuższa przerwa między zakupami fabryki (czas gry) | czekanie po ostatnim zakupie do końca | najdłuższe utknięcie zaczyna się |
| --- | --- | --- | --- |
| klikacz | 218 s (najgorzej 232 s) | 60 s (najgorzej 156 s) | 22,4 min, przy 16 zakupach |
| ulepszacz | 264 s (najgorzej 303 s) | 92 s (najgorzej 123 s) | 20,3 min, przy 14 zakupach |
| zbieracz | 394 s (najgorzej 520 s) | 84 s (najgorzej 356 s) | 0,0 min, przy 1 zakupach |
| roztargniony | 148 s (najgorzej 223 s) | 78 s (najgorzej 185 s) | 2,7 min, przy 3 zakupach |
| maluch | 414 s (najgorzej 534 s) | 244 s (najgorzej 374 s) | 0,0 min, przy 1 zakupach |

Gwiazdki (mediana ziaren; sklep kupowany od najtańszej rzeczy):

| Bot | zdobyte w 10 min | pierwsza rzecz w sklepie | cały sklep |
| --- | --- | --- | --- |
| klikacz | 10 | 8,2 min | nie w 45 min |
| ulepszacz | 10 | 8,5 min | nie w 45 min |
| zbieracz | 10 | 8,3 min | nie w 45 min |
| roztargniony | 6 | 9,6 min | nie w 45 min |
| maluch | 8 | 8,5 min | nie w 45 min |
<!-- KIDS:END -->

Tabele wyżej są po zmianach Szybkie z 16.12 (smaki wcześniej, `levels.per` 6, nowe ceny późniejszych zakupów, karmienie Głodomora). Od tej wersji boty idą na plac, gdy brzuch stoi na 80% (`FeedPhase = "feed"`), i stukają „Nakarm mnie!” (2–5 dotknięć/s), bo bez tego serwer nie daje deszczu; `tests/abuse_harness.luau` ładuje do tego serwerowy `Feed`. Przed zmianami ten sam pomiar dawał: ulepszacz utknięcie 122 s (7/10 ziaren), zbieracz przerwa między zakupami fabryki 1122 s; po zmianach 120 s (5/10) i 560 s. Wnioski niżej opisują stan sprzed 16.12.

Stan 16.12 (Balans3): boty przytrzymują „Ulepsz” 2 s (klikacz, roztargniony), kupują cały sklep gwiazdek od najtańszej rzeczy, a przerwa między zakupami fabryki liczy się w czasie obecności; osobna kolumna pokazuje czekanie po ostatnim zakupie do końca próby (zbieracz bez poziomów stoi po 8. zakupie ok. 25 min, tego nie naprawią ceny, patrz `docs/BALANS.md`, Akcja 2). Liczby niżej w „Wnioskach” opisują stan sprzed tych zmian.

Mediana liczby nowych rzeczy w 45 min: klikacz 1430, ulepszacz 1482, maluch 604, roztargniony 276 (w czasie obecności), zbieracz 105.

## Utknięcie: łagodna podpowiedź (16.12, Utknięcie)

Zbieracz po 8. zakupie czekał ok. 25 min na 9. (630000 przy dochodzie ok. 190/s), bo nie kupuje poziomów; maluch kupuje losowo i ma przerwy do 7–9 min. Prawdziwe dzieci grają podobnie, więc gra sama pokazuje, co robić, bez nacisku na wydawanie Robuxów.

- **Reguły** (`src/shared/Nudge/init.luau`, czysta funkcja `Nudge.decide`, ta sama w kliencie i w botach): „utknął” = nic nie kupione (płytka, poziom maszyny, rzecz ze sklepu gwiazdek) od `idle` = 40 s. Najwyżej jedna podpowiedź naraz i nie częściej niż co `gap` = 60 s, bez reakcji znika po `hold` = 25 s. Kolejność: poziom, na który starcza monet („⬆ Ulepsz maszynę!”) → rzecz w sklepie gwiazdek, na którą starcza gwiazdek → „Idź nakarmić Głodomora!”, gdy trwa karmienie → „Klikaj taśmę, żeby szybciej zarobić!” (tylko gdy nie widać już ręki „Klikaj taśmę i maszyny!”). Nic nie mówi o pieniądzach ani Robuxach.
- **Klient** (`src/client/Nudge`, wpięty w `init.client.luau`): co 0,25 s liczy sygnaturę zakupów (liczba zakupów, poziomy `Lv_*`, `Star_*`, rebirthy), a „stać na poziom” bierze z `Levels/Offers.list` (to samo „Najbardziej się opłaca” co w panelu; `Offers.snapshot` jest wspólny z `Levels`). Karta pod kartą misji (pod rzędem `event`, przy karmieniu pod paskiem brzucha), zgłoszona do `Ui/Layout` jako `nudge`. Ręka (ciemne kółko z 👆/👇) wskazuje przycisk „⬆ Ulepsz” przy najbardziej opłacalnej maszynie, gdy ta tabliczka jest na ekranie, a inaczej przycisk „↑ Ulepsz” przy HUD. Znika po kupnie, po dotknięciu taśmy (Combo > 0, rodzaj „tap”), gdy skończy się karmienie, albo po 25 s. Bez migania, tylko łagodne pojawienie się i podskok ręki.
- **Teksty** w 9 językach: `src/shared/Nudge/Text.luau` (test `tests/nudge.luau`: reguły, priorytet, 9 języków, brak zapasowego angielskiego).
- **Boty** (`tests/kids/Run.luau`, `stepNudge`): zbieracz i maluch (`nudge = 0.5`) reagują na podpowiedź z szansą 50% po 1–5 s: „poziom” = przytrzymują „⬆ Ulepsz” najbardziej opłacalnej maszyny 6 s (`HINT_HOLD`), „karmienie” = idą na plac, „taśma” = 15 s klikają 3/s. Pozostałe boty bez zmian (ich liczby po zmianie są identyczne). Maluch nigdy nie czeka 40 s z poziomem w zasięgu, więc podpowiedź prawie go nie rusza (jego przerwy to czekanie na zakup płytki).

Zbieracz, mediana 10 ziaren po 45 min (przed = tabele z commitu b7faeb7):

| | przed | po |
| --- | --- | --- |
| zakupy fabryki / poziomy | 8 / 12 | 15 / 440 |
| czekanie po ostatnim zakupie do końca | 1538 s (najgorzej 1563) | 84 s (najgorzej 356) |
| najdłuższa przerwa między zakupami fabryki | 316 s (najgorzej 376) | 394 s (najgorzej 520) |
| najdłuższa nuda (nic nowego) | 110 s (najgorzej 174) | 91 s (najgorzej 163) |
| nud >30 s w 45 min | 36 | 30 |
| taśma do kasy | 7,4 min | 5,9 min |

Cel „najdłuższa przerwa zbieracza poniżej ok. 5 min” jest spełniony dla czekania po ostatnim zakupie (25 min → 1,4 min), ale nie dla przerw między zakupami: zbieracz dochodzi teraz do 15 zakupów zamiast 8, a przerwa przed 9. zakupem (630 tys.) to dalej 6–7 min (przerwy 8. → 9. w próbach: 344–433 s). Próbowałem `idle` 35, `gap` 40, reakcji 80% i przytrzymania 8 s: ok. 370–480 s, więc to ściana cen, nie zachowania; tańszy zakup 9. to decyzja Balansu. `tools/fullbalance.py`: wszystkie cele spełnione, bez zmian (nie ruszałem cen ani modelu).

Sprawdzone w Studio (PC 1450 × 764 i iPhone XR): karta „Ulepsz maszynę!” po ok. 40 s bez zakupów z ręką na przycisku „↑ Ulepsz” (`.agenci/zrzuty/utkniecie/pc_a.png`, `pc_b.png`, `sheet_ph_c.jpg`, `sheet_ph_d.jpg`), konsola bez błędów. Nie widziałem: rodzajów „gwiazdki”, „karmienie” i „taśma” w grze (pokrywa je tylko test reguł), ręki na tabliczce przy maszynie (w próbie tabliczek nie było na ekranie, zadziałał zapasowy przycisk HUD), prawdziwego dziecka ani telefonu.

**Tabliczka „⭐ Gwiazdkowy sklep” na telefonie** (`src/client/Stars/World.luau`, tylko rozmiar i wysokość): na telefonie ma 150 × 44 zamiast 168 × 48, a co klatkę zsuwa się po budce (z 5,8 do najniżej 3,4 studa nad ladą, najwyżej 12 studów/s), gdy zasłaniałaby kartę misji. Pomiar na 24 pozach kamery w odległości 12 studów od gracza przy straganie, iPhone XR: dawniej (168 × 48, 5,8) zachodziła na kartę w 4 z 15 widocznych ujęć, teraz w 0 z 15. Zrzutów samej tabliczki nie ma: BillboardGui nie rysuje się w zrzutach Studio (jak w sekcji Jasno), więc wynik pochodzi z pomiaru rzutowania.

## Taśma do kasy: przed i po

Przy `levels.beltAt = 9` ten sam pomiar dawał taśmę po: klikacz 10,4 min, ulepszacz 10,7 min, zbieracz nigdy (0/10), roztargniony 29,3 min, maluch 15,6 min — przy celu z AKCJA.md „ok. 4 minut" i 4,4 min u mądrego gracza modelu. Dziecko kupujące poziomy dochodzi do 9. zakupu znacznie później niż model. W trakcie tej pracy Szybkie wdrożył `beltAt 9 → 5` (76ba0db, ta sama zmiana, którą proponował Projektant w `docs/GRYWALNOSC.md`); tabela wyżej jest już po zmianie: 3,1 / 3,6 / 9,3 / 6,9 / 4,9 min. Mój pomiar przed/po potwierdza ją niezależnie (uwaga: pomiar „po" objął też równoległą poprawkę Szybkie „dotknięcie warte co najmniej 1 monetę" w `Clicks`, która weszła między pomiarami jako abdc081, więc część przyspieszenia klikacza na starcie jest jej). `tools/fullbalance.py` taśmy nie modeluje, więc jego wyniki są bez zmian (aktywny klikający 32,3 min, wszystkie cele spełnione), `tools/check.py` i soak (ziarna 1 i 33 pełne, do tego `soak_short` w check.py) przechodzą.

## Wnioski

- **Nikt nie łamie gospodarki.** Najszybszy jest ulepszacz: 1. rebirth mediana 43,7 min (7/10 ziaren); klikacz po 45 min ma 23/24 zakupy. Mądry gracz `fullbalance.py` (32,3 min) jest szybszy od każdego dziecka, choć klikacz klika 5–8 razy na sekundę. Dzieci tracą na chodzeniu, panelu i gorszych wyborach, nie zyskują na klikaniu ponad model.
- **Klikacz się nie nudzi, ale fabryka rośnie wolniej niż portfel.** Najdłuższa nuda mediana 37 s, poziomy wpadają co kilka sekund, natomiast przerwa między zakupami fabryki sięga 190 s: najtańsze przyciski to często poziomy o małym zysku (z cennika: poziomy bramek przy `levels.gateStep = 0,02`), więc dziecko „kupuje cały czas", a fabryka stoi. To wniosek z cennika i czasów zakupów, składu jego zakupów osobno nie zliczałem.
- **Ulepszacz jako jedyny naprawdę utykał**: w 10/10 ziaren dłużej niż 2 min nic nie mógł kupić (mediana 146 s, najgorzej 170 s), najdłuższe utknięcie zaczyna się mediana w 22. minucie przy 14 zakupach — wszystkie poziomy dobijają limitu `levels.per = 5` na zakup, a następny zakup fabryki jest drogi. Nudę w tym czasie łagodzą misje, Szał i niespodzianki (najgorsza przerwa mediana 70 s), ale portfel w próbkach od początku gry najczęściej nie wystarcza na nic (mediana rzeczy w zasięgu 0 we wszystkich fazach), bo „Ulepsz wszystko" opróżnia go od razu.
- **Zbieracz pokazuje ścianę dla dziecka, które nie używa poziomów.** Po 45 min ma 7 zakupów i 12 poziomów (tylko z misji), przerwa między zakupami fabryki mediana 1102 s (~18 min), 34 przerwy bez nowej rzeczy ponad 30 s. Ściana jest po 6. zakupie: dochód ~37/s (dwie maszyny o wartości 2 i 6 razy mnożniki zakupów 2, 3, 5, 6), a zakup 7 kosztuje 75 000, czyli ok. 2000 s samego dochodu. Nie „utykał" według definicji (tanie poziomy były w zasięgu — on ich po prostu nie kupuje), więc to bardziej nauka obsługi panelu niż sama cena; misja wstępna nr 2 każe ulepszyć i złoty przycisk „Ulepsz" istnieje. Jeśli Balans zechce złagodzić samą ścianę, kandydaci w `src/shared/Purchases.json`: cena zakupu 7 (`purchases` order 7, 75 000 → np. 40–50 tys.) albo wartość maszyny 4 (order 4, `value` 6 → 9). Każda rusza czasy `fullbalance.py` (aktywny 32,3 min przy celu 30–40), więc sam ich nie zmieniałem — to nie jest oczywista jedna liczba.
- **Roztargniony po powrocie nigdy nie czeka**: bez czasu nieobecności najdłuższa nuda to 12 s mediany (najgorzej 14 s), bo stos urośnięty pod nieobecność od razu zamienia się w zakupy. Jego problem to tylko tempo (11 zakupów, taśma w 6,9 min po zmianie) — gra wybacza znikanie.
- **Maluch grający losowo radzi sobie dobrze** (15 zakupów, najgorsza nuda mediana 12 s): losowe zakupy trafiają też w poziomy, a ignorowanie połowy misji nie boli, bo karty i tak często kończą się przy okazji. Prawdziwe dziecko nie musi rozumieć gry, żeby coś się działo.
- **Początek (0–5 min) jest najchudszy w rzeczy do kupienia**: mediana w zasięgu portfela to 0–3 zależnie od bota. Częściowo to artefakt pomiaru (aktywny gracz wydaje od razu, więc próbka łapie pusty portfel), a cel AKCJA.md liczy też rzeczy do zrobienia. Mimo to u zbieracza najgorsze przerwy sięgają 38 s w pierwszych 5 minutach i 46 s w kolejnych pięciu, głównie przed 2. i 3. zakupem (140 i 300 monet przy dochodzie 2–5/s).

## Propozycje liczb (poza wdrożoną taśmą)

1. `src/shared/Purchases.json`, zakup order 7 (`chili_machine`): `price` 75000 → 40–50 tys. albo zakup order 4: `value` 6 → 9 — ściana zbieracza po 6. zakupie. Do przeliczenia w `fullbalance.py` przez Balans, sam nie ruszałem.
2. `src/shared/Purchases.json`, `levels.per` 5 → 6 — ulepszacz miałby więcej małych zakupów przed ścianą limitu; wzmacnia jednak dochód z poziomów u wszystkich, więc też tylko razem z `fullbalance.py`.
3. Bez propozycji: czasy rebirth dzieci (43,7 min najszybszy) nie wymagają przyspieszania cen końcówki; to mądry gracz modelu jest punktem odniesienia 30–40 min i dzieci mieszczące się za nim są zgodne z celem.

## Czego nie sprawdzono

Jeden gracz na serwerze: bez znajomych, Głodomora karmionego przez innych i wspólnej piniaty z cudzymi trafieniami. Boty nie odbierają prezentu dnia ani zadań dziennych (`ClaimGift` pierwszego dnia to 10 monet) i nie wydają Złotych Przepisów po rebirth, więc po 1. rebirth są trochę wolniejsze od prawdziwego dziecka. `Commerce` w harnessie abuse jest atrapą (bez sklepu i przepustek) — płacącego dziecka nie mierzyłem. Czasy chodzenia, reakcji i częstości decyzji to założenia zapisane w `tests/kids/Run.luau`, nie dane z prawdziwych dzieci; Studio i telefon poza zakresem tego zadania.
