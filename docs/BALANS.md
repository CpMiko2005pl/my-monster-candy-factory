# Akcja 2 (16.12, Balans3): gwiazdki, serduszka, łatwiejsze klikanie, przytrzymanie „Ulepsz”
`python tools/fullbalance.py`: wszystkie cele spełnione. `python tools/kids.py`: patrz niżej, zbieracz i maluch dalej poza celem przerwy między zakupami.

**Co doszło do symulatorów.** `fullbalance.py`: przytrzymanie Ulepsz (harmonogram z `src/client/Levels/Widgets.luau`: pierwszy poziom po 0,39 s, potem co 0,5 s, każda przerwa ×0,8 do 0,16 s; gracz trzyma palec 2 s = 6 poziomów na moment, zamiast stałych 5), łatwiejsze klikanie (taśma i maszyna, przytrzymanie palca = `holdPerSecond` 3/s, więc spokojniejsi gracze stukają więcej: zwykły 1 → 1,5, spokojny 1,5 → 2 dotknięcia/s; to założenie, nie dane), cały sklep gwiazdek kupowany od najtańszej rzeczy (mint, scoop, berry, magnet, bow, lamp, turbo, crown; magnet zmniejsza chybienia cukierka w deszczu o 5/9), serduszka sąsiadów (profil „znajomi”: 1,5 serduszka na 10 min, każde 10 s dochodu z `Neighbors/Config`), `--scale price=1.05` do prób. `kids.py` / `tests/kids/Run.luau`: boty przytrzymują Ulepsz 2 s (klikacz, roztargniony), kupują cały sklep gwiazdek po cenie rosnąco, tabela liczy przerwy w czasie obecności (roztargniony bez nieobecności), czekanie po ostatnim zakupie fabryki do końca próby i czasy gwiazdek. Taśma jako cel dotknięć to ten sam pakiet `Tap` na serwerze, więc w botach nic się nie zmienia; serduszka w botach pominięte (jeden gracz na serwerze).

| Cel | Przed (stary model) | Nowe mechaniki, stare liczby | Po poprawce liczb |
| --- | --- | --- | --- |
| 1. rebirth aktywny klikający (30–40) | 31,0 | 29,2 (za szybko) | 30,3 |
| 1. rebirth spokojny aktywny / zwykły (zwykły 45–55) | 36,5 / 49,0 | 35,0 / 46,3 | 35,5 / 46,8 |
| aktywny + 3 znajomych (serduszka ≈1,3% monet) | 25,3 | 23,9 | 24,1 |
| płacący 1. rebirth, szybszy od aktywnego (cel ≤ ~1,8×) | 17,6 min, 1,76× | 16,6 min, 1,76× | 16,8 min, 1,81× (15 przejść: 1,55×) |
| najdłuższa przerwa zwykłego | 180 s | 210 s | 180 s |
| największa liczba po 50 rebirth | 33% z 2^53 | 34% | 33% |
| gwiazdki w 10 min aktywnej gry (cel 10–15) | 11,0 | 11,0 | 11,0 (spokojny 9,4, zwykły 7,2) |
| pierwsza rzecz w sklepie (mint, 4 ⭐) | 7,2 min | 7,2 | 7,2 min (spokojny 8,0, zwykły 9,1; boty 8–10 min) |
| cały sklep (aktywny / zwykły) | 79 / 111 min | 79 / 111 | 118 / 167 min (96 → 146 ⭐) |
| skrócenie pierwszego rebirthu przez ulepszenia z gwiazdek (cel ≤ 10%) | 0,3% | 0,0% | ≈0% (szum ±0,5%) |
| kids: najdłuższa przerwa między zakupami fabryki, mediana (cel ≤ 4–5 min) | klikacz 214, ulepszacz 258, zbieracz 540, roztargniony 639 (z nieobecnością), maluch 460 s | – | klikacz 218, ulepszacz 264, zbieracz 316, roztargniony 148, maluch 414 s |
| kids: „coś nowego” co < 60 s (mediana najgorszej przerwy) | 30 / 64 / 110 / 42 / 34 s | – | 50 / 66 / 110 / 40 / 34 s |

Poprawki liczb (każda przez model i boty): `Purchases.json` `level` wszystkich 24 rzeczy ×1,1 (pierwszych 9 jeszcze ×1,06): szybsze ulepszanie przytrzymaniem skróciło aktywnego o ok. 1,8 min poniżej celu 30; ceny pozycji 7 i 8 52000 → 38000, 110000 → 68000 (ściana zbieracza: przerwy 7. i 8. zakupu 397 / 540 s → 278 / 311 s, a aktywny traci przy tym ok. 0,4 min, więc poziomy muszą być droższe); pozycje 17, 19, 22, 23 tańsze o 9%, 7%, 8%, 19% (3,3e9 → 3,0e9, 1,5e10 → 1,4e10, 1,9e11 → 1,75e11, 4,2e11 → 3,4e11), bo zwykły stał 210 s przy 23. zakupie (próg 180 s); `Stars/Config.luau` ceny scoop 6 → 8, berry 8 → 10, magnet 10 → 14, bow 12 → 18, lamp 14 → 22, turbo 18 → 30, crown 24 → 40 (cały sklep po ok. 2 h aktywnej gry zamiast 80 min; mint 4 ⭐ zostaje, żeby pierwsza rzecz była po ok. 8 minutach). Rebirth +27% zostaje (próbowałem 0,26 na największą liczbę, ale `tests/pets.luau` ma „+27%” wpisane na stałe).

**Niepewne i poza celem.** (1) Cel aktywnego (≥30) i płacącego (≤1,8×) zostawiają okno ok. 30–30,6 min: aktywny ma 30,3, a szum 5 ziaren to ±0,5 min, więc przy innym ziarnie wynik może być 29,8 albo 1,83×. Płacący jest ograniczony cenami zakupów i chodzeniem, nie poziomami, więc nie przyspiesza razem z aktywnym; obniżyć iloraz bez ruszania przepustek (`benefits`, decyzja koordynatora) się nie da. (2) Zbieracz (nie kupuje poziomów) dochodzi w 45 min tylko do 8. zakupu i potem czeka 1538 s: samą ceną tego nie naprawić, bo zakup 9 kosztuje 630000 przy dochodzie ok. 190/s bez poziomów; to sprawa przewodnika i kart misji „ulepsz”. Jego „coś nowego” to 110 s. (3) Maluch kupuje losowo (po jednej rzeczy z wszystkich w zasięgu), więc przerwa między zakupami fabryki sięga 414 s (najgorzej 534 s) i zależy od losu, nie od cen. (4) Ulepszacz ma „coś nowego” co 66 s (cel < 60 s), tak jak przed zmianami (64 s). (5) Założenie 2 s trzymania i 6 poziomów na moment jest zgadywane; jeśli dzieci trzymają dłużej, aktywny zejdzie poniżej 30 min i trzeba podnieść `level` o kolejne ok. 5%. (6) Magnet w modelu to tylko +1 ⭐ za złapany cukierek w deszczu; Turbo nie zmienia dochodu, bo budżet niespodzianek (15% dochodu) i tak jest wyczerpany. (7) Serduszka tylko w `fullbalance.py`, na żywo między graczami nie sprawdzone.

# Szybkie poprawki 16.12 (Szybkie): GRYWALNOSC.md ★1–★5, 8 i 9
`python tools/fullbalance.py`: wszystkie cele spełnione. 1. rebirth: zwykły 49,0 min, aktywny spokojny 36,5, aktywny klikający 31,1, ze znajomymi 25,3, płacący 17,7; najdłuższa przerwa zwykłego 180 s (150 + wizyta), misje ≤ 15% monet, największa liczba 33% z 2^53, płacący 1,76× / 1,42×. `python tools/kids.py`: żaden bot nie utyka dłużej niż ok. 120 s (ulepszacz mediana 120 s, było 122–146 s), zbieracz bez poziomów czeka na zakup fabryki najdłużej 560 s (było 1122 s), taśma u dzieci 3,2–7,4 min.

| Plik | Klucz | Było | Jest | Po co |
| --- | --- | --- | --- | --- |
| Purchases.json | kolejność zakupów (`order`, nowe `orderVersion` 2 i `legacyOrders`) | limonka 4., chili 7., napój 10. | limonka 3., chili 5., napój 9. (ceny i ceny poziomów zostały przy pozycji) | nowy smak co drugi zakup na starcie; stare zapisy mapuje `src/shared/PurchaseOrder.luau` po id (test `tests/purchase_order.luau`) |
| Purchases.json | `levels.per`, `levels.beltAt` | 5, 9 | 6, 5 | mniej minut bez niczego do kupienia, taśma do kasy ok. 3–4 min |
| Purchases.json | ceny pozycji 7–24 | 75K, 180K … 6,9e11 | 7: ×0,7, 8: ×0,6, 10–24: ×1,15–1,9 (np. 14: 1,6e8, 17: 3,3e9, 24: 7,9e11) | taniej ściana zbieracza po 6. zakupie, drożej środek i koniec, bo wcześniejsze smaki, `per` 6, misje wstępu, album i częstszy deszcz przyspieszyły aktywnego do 28 min |
| Clicks/Config | `minTapCoins` 1 (Szał 2), `minCapCoins` 3/s (Szał 8) | brak | nowe | dotknięcie na starcie warte 1 monetę; bot dalej nie zarabia więcej niż dziecko |
| Missions/init | `introSeconds` | 7 / 15 s | 30, 30, 25, 25, 20, 20, 15 × 4 | misja 1 płaci 60 monet zamiast 14 |
| Orders + Album | wybór gatunku smakosza | losowy z 24 | brakujący z najniższej niepełnej strony | pierwsza strona albumu po 6 smakoszach |

Model (`tools/fullbalance.py`) liczy teraz także: progi monet klikania, misje wstępu z tabeli, album bez powtórek, karmienie Głodomora (sprzedaż do 80%, potem wyjście na plac i 40 dotknięć, nagroda z budżetu `partyShare`), a szczyt dochodu do „największej liczby” bez deszczu (deszcz był liczony dwa razy). Sam nowy cykl Głodomora przyspieszył aktywnego z 30,6 do 28,1 min. Boty `kids.py` karmią Głodomora (bez tego nie miały deszczu). `tools/balance.py` (próg 270 s) przechodzi. Nie sprawdzone: prawdziwe dzieci, telefon; czasy przy 30-sekundowych wizytach zwykłego gracza są blisko progu 180 s, więc małe zmiany cen 15–24 potrafią go przekroczyć.

# Akcja 15.12: poziomy, klikanie, niespodzianki i misje razem (Balans)
`python tools/fullbalance.py` liczy teraz wszystko naraz, z prawdziwych plików: **klikanie** to port reguł serwera (`src/shared/Clicks` + `Service`: paczki, kubełek dotknięć, bank, kombo, Szał), mnożnik dochodu wychodzi z pomiaru (1 dotknięcie/s +11%, 2/s +24%, 3/s +37%, 4/s +50%, 10/s +70%); **niespodzianki** z budżetu i wypłat (`Surprises/Config`: zdarzenie co 20–40 s za 4–6 s dochodu, piniata co 180 s, razem najwyżej 19,4%, mnożnik = to × odsetek złapanych); **misje** są grane kartą po karcie (`Missions`: 10 kart wstępu, potem cykl 7 rodzajów, ten sam wybór z zastępstwem, limit 70 s, nagroda z chwili wyboru, co 5. większa, rebirth przelicza nagrodę). Cele sprawdzane przez skrypt (kod wyjścia 1, gdy któryś pada): rebirth aktywnego 30–40 min, zwykłego 40–55, w 10 min zakup lub poziom średnio co najwyżej 15 s (aktywni), czekanie najwyżej 150 s (+ wizyta zwykłego), misje najwyżej 15% wszystkich monet, najwyższa liczba po 50 rebirth najwyżej 1/3 z 2^53. `--set missions.reward=5`, `clicks.cap=0.3`, `surprises.share=0.15` sprawdzają propozycje.

Gracze (założenia, nie dane): **zwykły** zagląda co 30 s, 1 dotknięcie/s, łapie 40% niespodzianek; **aktywny spokojny** 1,5 dotknięcia/s (łapie 60%); **aktywny klikający** 3 dotknięcia/s (łapie 85%; to on ma mieścić się w 30–40 min); **płacący** jak aktywny + przepustki 2x i VIP. 4 dotknięcia/s przez pół godziny to już maniak, stąd 3.

## Wynik (5 ziaren, 15 przejść)
| Gracz | klikanie × / niespodzianki × | 1. rebirth | zakupy + momenty poziomów w 10 min | najdłuższa przerwa | misje: udział monet (w 10 min) | misji w 10 min |
| --- | --- | --- | --- | --- | --- | --- |
| zwykły | 1,11 / 1,08 | 52,1 min | 7 + 12 (co 32 s) | 180 s (w tym wizyta 30 s) | 7,5% (3,3%) | 11 |
| aktywny spokojny | 1,18 / 1,12 | 40,3 min | 10 + 64 (co 8 s) | 132 s | 12,0% (4,6%) | 20 |
| aktywny klikający | 1,37 / 1,17 | 32,3 min | 11 + 68 (co 7,6 s) | 91 s | 13,4% (7,7%) | 29 |
| aktywny + 3 znajomych | 1,37 / 1,17 | 26,6 min | 12 + 73 | 70 s | 14,6% (7,5%) | 28 |
| płacący (bez paczek) | 1,37 / 1,17 | 18,6 min | 15 + 97 | 33 s | 13,7% (4,4%) | 31 |

Przejścia 2–15: aktywny klikający 15–27 min, zwykły 28–42 min. Płacący szybszy od aktywnego 1,74× (1. przejście) i 1,47× (15 przejść), cel najwyżej 2,5×. Po 50 rebirth przejście aktywnego 18 min, najdłuższe czekanie 50 s, najwyższy dochód 7e10/s. Największa liczba (najgorszy przypadek: dochód pod nieobecność ze wszystkimi premiami naraz) 2,6e15 = 29% z 2^53; najdroższy pojedynczy poziom 2e10, a najdroższy zakup 8e12 (po 16 rebirth). Nagroda misji to średnio 5% ceny następnego zakupu (gdy pada, da się ją od razu przeliczyć na jedną rzecz).
Bez poprawek (stare ceny, misje po 20/40 s dochodu) ten sam model dawał: aktywny klikający 20,8 min (za szybko), misje 32% wszystkich monet (dwa razy za dużo) i 4,0e15 = 45% z 2^53. Zwykły i aktywny nie dają się zbliżyć bardziej niż 1,6×: iloraz to klikanie plus niespodzianki plus czas na wizytach, więc oba cele naraz da się spełnić tylko w wąskim paśmie (aktywny 32 min, zwykły 52 min).

## Co zmieniłem
| Plik | Klucz | Było | Jest | Po co |
| --- | --- | --- | --- | --- |
| src/shared/Missions/init.luau | `rewardSeconds`, `giftSeconds` (nowe, dotąd wpisane w kodzie) | 20 / 40 s dochodu | 7 / 15 s | misje płaciły 32% wszystkich monet; teraz 12–15%, w pierwszych 10 min 3–8% |
| src/shared/Purchases.json | ceny 24 zakupów i `level` | od 40 do 5,4e11 | od 140 do 6,9e11 (m.in. 2: 40→140, 4: 590→1900, 10: 8e5→1,2e6, 14: 8,3e7→1e8, 18: 4,4e9→2,6e9, 24: 5,4e11→6,9e11); poziomy wraz z cenami rzeczy | klikanie (+37%), niespodzianki (+17%) i misje razem dawały aktywnemu 20,8 min; ceny wcześniejsze drożej, środek i końcówka taniej, bo zwykły stał 210–300 s przed zakupami 16–19 i 24, a aktywny 70 s między 8. a 11. zakupem w pierwszych 10 min |
| tests/missions.luau, tests/missions_events.luau | 20/40 wpisane w test | | czytają `rewardSeconds`/`giftSeconds` | nagrody są w konfiguracji |
| tools/fullbalance.py | profile, klikanie, niespodzianki, misje, cele | | opis wyżej | |
Ceny dobierał strojeniem na modelu (jednakowa skala, potem poprawki per zakup tak, by zwykły czekał najwyżej 180 s, a aktywny nie stał w pierwszych 10 min dłużej niż ok. 55 s), `tools/balance.py`, soak i testy Lune przechodzą.

## Soak i testy
`python tools/check.py` (w tym testy Lune i `soak_short`) przechodzi. Pełny `tests/soak` (200 ziaren po 1080 kroków) był czerwony już przed moimi zmianami (sprawdzone na starszych commitach, także na 6eab78c): księga nie znała `RefundRecipes` (po zwrocie fabryka jest pusta), cena paczki różniła się o 1 monetę przez kolejność mnożeń, a kontrola „retained player” potrzebowała więcej śmieci, żeby GC skończył (to nie wyciek: przy 400 rundach przechodzi). Po poprawkach w `tests/soak/Ledger.luau` i `Run.luau` przechodzi 197 z 200 ziaren; zostają 33, 53 i 116 („duplicate tip…” w księdze, napiwek z tym samym kluczem dwa razy, nie wyjaśniłem, `soak.py --seed 116 --fast` nie odtwarza po zawężeniu). Wolne obie wersje: pełne 200 ziaren trwa ok. 90 s przy 6 wątkach, gdy komputer jest wolny.

## Czego nie sprawdziłem
Model to założenia o graczu: czy ktoś klika 3 razy na sekundę przez pół godziny, łapie 85% niespodzianek i kupuje poziomy tak mądrze jak model. Czasy kart misji (np. „złap niespodziankę”, „uruchom Szał”) są oszacowane, nie zmierzone. Wczesne ceny wzrosły (2. zakup 140 monet, ok. 40 s u aktywnego, ok. 76 s u zwykłego): nie widziałem tego w prawdziwej grze ani na telefonie. Jeśli ludzie nie znajdą poziomów, trzeba poprawić `level` najtańszych maszyn (Poziomy). Szał ×3 taśmy uznałem za sam wygląd (serwer płaci tylko z `Clicks.Logic.pay`).

# Bilans z poziomami maszyn (15.12, Poziomy)
Od 15.12 `fullbalance.py` liczy poziomy maszyn (mądry kupujący: poziom, który zwraca się w 1,5× czekania na płytkę + 20 s, do 5 poziomów na raz, co 4 s u aktywnego, wszystko przy wizycie u zwykłego), klikanie (aktywny ×1,3, zwykły ×1,05; serwer pozwala do +40%) i niespodzianki (aktywny ×1,15, zwykły ×1,05; serwer do +20%). To założenia o graczu, nie dane. Cel 30–40 min dotyczy teraz aktywnego gracza (docs/AKCJA.md), zwykły najwyżej 50 min. „Przerwa” to najdłuższy czas bez żadnego zakupu (płytka albo poziom).

| Gracz | 1. rebirth | Przejścia 2–15 | Zakupy + momenty poziomów w 10 min | Przerwa |
| --- | --- | --- | --- | --- |
| zwykły (co 30 s) | 48,9 min | 28–39 min | 10 + 13 | 240 s |
| aktywny | 30,9 min | 19–25 min | 13 + 81 (coś co ok. 6 s) | 120 s |
| aktywny + 3 znajomych | 24,8 min | 16–21 min | 14 + 92 | 82 s |
| płacący (bez paczek) | 17,0 min | 13–15 min | 16 + 125 | 20 s |

Płacący szybszy od aktywnego 1,82× (1. przejście) i 1,46× (15 przejść). Po 50 rebirth przejście aktywnego 19 min, najdłuższe czekanie 28 s. Największa liczba (oszacowanie z zapasem: dochód pod nieobecność) 2,4e15 = 26% z 2^53, wcześniej 0,03%: ceny i dochody są ok. 1500× większe.

| Plik | Klucz | Było | Jest | Po co |
| --- | --- | --- | --- | --- |
| Purchases.json | ceny 24 zakupów | 20 … 3,6e8 | 40 … 5,4e11 | model `levels_sim.py` ×1,15 dla 1–18, ×0,85 dla 19–24 (zwykły nie czeka ponad 270 s) |
| Purchases.json | `levels` | brak | max 100, per 5, growth 1,17, step 0,1, gateStep 0,02, marks 10/25/50/100, beltAt 9, ahead 2 | poziomy, darmowa taśma od 9. zakupu (aktywny ok. 4,4 min), 2 płytki dodatkowe |
| Purchases.json | `level` przy zakupie | brak | 6 … 8,5e9 | cena 1. poziomu, z modelu |
| Purchases.json | rebirth.priceGrowth | 1,2 | 1,17 | przy 1,2 zwykły w przejściach 12–15 stał 300 s z wszystkimi poziomami na limicie |
| Levels.cost | wzrost z rebirth | — | brak | poziomy nie drożeją po rebirth, więc późniejsze przejścia się nie wydłużają |

Zmienione narzędzia i testy: `tools/balance.py` (sprawdzenie w `check.py`) gra z poziomami i dochodem ×1,8 (38 min, 12 zakupów w 10 min), `Quests/Pace.luau` liczy tempo zakupów z poziomami (bez premii, więc zadania „kup N” są łatwe, nie niemożliwe), `features_balance.luau` ma stary cennik jako stałą (sprawdza smakosza i Głodomora, nie ceny), soak gra cennikiem /1500 (sprawdza zapis i pieniądze, gracze losowi muszą dojść do rebirth). Nie sprawdzone: prawdziwa gra z panelem „Ulepsz” (robi PoziomyUI), czy ludzie kupują poziomy tak mądrze jak model, płytki dodatkowe w fullbalance (gracz modelu kupuje po kolei).

# Bilans: wszystkie premie naraz (stan sprzed poziomów, 13.12)
`python tools/fullbalance.py` czyta prawdziwe pliki (Purchases.json, FeatureConfig, Recipes/Config.json, PetConfig, SocialConfig, Settings, ShopCatalog, HolidayConfig, Quests/Config) i gra sześcioma graczami po 15 przejść (5 ziaren). `--set plik.klucz=wartość` sprawdza propozycję, `--quote-floor reset` włącza poprawkę paczek, `--runs 8 --seeds 2` jest szybsze.
Razem liczone: rebirth, Przepisy z mistrzostwem, towarzysze, album, znajomi, deszcz 2x (darmowy i płatny), napiwki, zadania, prezent i kalendarz, dochód pod nieobecność, przepustki 2x i VIP, paczki monet.

## Założenia o graczu (przyjęte zachowania, nie dane)
- Zwykły: zagląda do przycisków co 30 s, 8 s na zakup, obsługuje połowę smakoszy, przepisy wydaje po trochu we wszystko.
- Aktywny: zawsze przy przyciskach, 5 s na zakup, obsługuje każdego smakosza, przepisy po kolei (taśma, taniej, start).
- Ze znajomymi: jak aktywny, 3 znajomych cały czas. Głodomór nie napełnia się szybciej od liczby graczy.
- Płacący: od minuty 0 ma buty, kasę, 2x i VIP. Gdy na zakup czeka ponad 60 s, kupuje po jednym na przejście deszcz (i, tylko z `--packs`, małą i dużą paczkę). Co 2 min zagląda do sklepu, więc zapisuje wycenę. Wariant „od razu”: obie paczki zaraz po rebirth (sprawdza dziurę z wyceną).
- Raz dziennie: 20 min aktywnej gry przez 14 dni, dochód pod nieobecność (limit 2 h), prezent, kalendarz, 3 zadania w 10. minucie.
- Smakosz trafia w losowy z 24 gatunków. Każdy zaczyna z pustym albumem. Głodomór jest jeden na serwer i działa od minuty 0.
## Cele i wynik (stan wdrożony, `python tools/fullbalance.py`, paczki monet wyłączone)
| Cel | Przed | Teraz |
| --- | --- | --- |
| 1. rebirth zwykłego 30-40 min | 34,0 | 33,5 |
| Płacący (bez paczek) najkrócej ok. 7,5 min (średnia ziaren, margines 0,5) | 5,5 | 7,8 |
| Płacący szybszy od aktywnego ok. 2,5x (1. przejście / 15 przejść) | 3,39 / 2,16 | 2,62 / 2,48 |
| Wolny gracz czeka najwyżej 240 s (zwykły + 30 s wizyty) | 218 s | 247 s |
| Aktywny po 50 rebirth (analitycznie): przejście, czekanie | 2117 min, 13459 s | 24 min, 138 s |
| Największa liczba po 50 rebirth | 1,5e13 (0,17% z 2^53) | 2,65e12 (0,03%) |
| Największy łączny mnożnik: zwykły / płacący | 36x / 83x | 18,5x / 43x |
Paczki monet nie wchodzą w premierę. Z paczkami (`--packs`) płacący schodzi do 0,9-1,5 min na przejście, więc zostają wyłączone, dopóki się ich nie przestroi.
Udział premii w największym mnożniku (logarytmicznie): aktywny rebirth 53%, deszcz 23%, przepisy 18%, album 4%, towarzysze 3%; płacący rebirth 42%, przepustki 21%, deszcz 18%, przepisy 14%. Źródła monet: aktywny zbieranie 76% i napiwki 24%, wracający raz dziennie dochód pod nieobecność 81% (jedno przejście na dzień).
## Co znalazłem
- Rebirth (było +50%, teraz +27% do 16. rebirth) rósł wolniej niż ceny (x1,2): po 25. rebirth przejście trwa ponad godzinę, wolny gracz czeka na jeden zakup 10 min po 30. i 3,7 h po 50. rebirth.
- Album (było +20%, teraz +12%), towarzysze (było +16%, teraz +8%) i mistrzostwo były liczone osobno. Razem aktywny kończy przejścia 3-15 w 12-14 min zamiast w 15-30 min założonych przez Przepisy.
- Zapamiętana wycena paczki przeżywa rebirth: mała paczka (25 R$) zaraz po rebirth wypłaca szczyt poprzedniego przejścia, czyli całą fabrykę. Wycena liczy też stawkę z deszczem 2x i znajomymi. Naprawione: rebirth czyści wycenę, wycena bez deszczu i znajomych.
## Zmiany wdrożone (bez każdej jednej któryś cel pada)
| Plik | Klucz | Było | Ma być | Skutek |
| --- | --- | --- | --- | --- |
| src/shared/Purchases.json | rebirth.incomeBonus | 0.5 | 0.27 | przejścia 2-15 aktywnego 12-14 → 20-28 min |
| src/shared/Purchases.json | rebirth.rebirthCap (nowy) | brak | 16 | po 16. rebirth ceny i bonus stoją: 24 min zamiast 2117 |
| src/shared/Purchases.json | zakup 24, price | 450000000 | 360000000 | zwykły czeka 247 s zamiast 277 s |
| src/shared/PetConfig.luau | bonus | 0.02 | 0.01 | towarzysze maks. +8% zamiast +16% |
| src/shared/FeatureConfig.luau | pageBonus | 0.05 | 0.03 | album maks. +12% zamiast +20% |
| src/shared/Settings.luau | benefits.vip | 1.1 | 1.1 (bez zmiany, decyzja koordynatora) | przepustki 2,2x; płacący najkrócej 7,8 min zamiast 8 przy 2,0x |
| src/shared/ShopCatalog.luau | small / large enabled | brak | false | paczki zniknęły ze sklepu na premierę; minuty zostają 15 / 60, po powrocie ustawić 1 / 2 |
Kod (wdrożony): `Economy.rate`, `Economy.price` i `Pace.gaps` liczą z `min(rebirths, rebirthCap)`, tak samo `tools/balance.py`, `playtime.py`, `recipes_sim.py`, `fullbalance.py` i `tests/soak`. Licznik rebirth rośnie dalej (Złote Przepisy, odznaki, ranking). Rebirth czyści `quotes`, a wycena paczki liczy dochód bez deszczu i znajomych. Teksty z liczbami (rebirth, towarzysze, album) biorą je z konfiguracji; po 16. rebirth okno rebirth mówi, że dochód i ceny stoją, a rebirth daje Złote Przepisy. Nie sprawdzone: prawdziwa gra (to model), sesje dłuższe niż 4 h bez przerwy, wpływ rankingów.
