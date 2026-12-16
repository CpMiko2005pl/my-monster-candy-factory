# Próby testera

Tester gra od pustego profilu przez ok. 5 minut, tak jak dziecko: chodzi po zakupy pieszo, klika maszyny, zbiera stos, podnosi poziomy, obsługuje smakosza i patrzy na niespodzianki. Automat: `.agenci/tester/round.py` (Studio tylko przez `tools/studio.py`), surowe wyniki: `.agenci/tester/runda_*.txt`, zrzuty: `.agenci/zrzuty/tester/`. Co trzecia runda jest na symulatorze telefonu. Ocena 1–5: „czy dziecko by się bawiło” (5 = nie odchodzi od ekranu).

Zliczane są też cele z [AKCJA.md](AKCJA.md): ile zakupów i ulepszeń wpada w 5 minut, czy od 3. minuty są co najmniej 3 rzeczy do zrobienia, czy coś dzieje się samo co 20–40 s i czy ręczne zbieranie kasy kończy się po ok. 4 minutach.

| Runda | Godzina | Commit | Ekran | Zakupy | Poziomy | Ocena |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 15.12 21:30 | 2d26e3d | komputer | 7 | 12 | 3 |
| 2 | 15.12 22:34 | 443e744 | komputer | 3 | 15 | 4 |
| 3 | 15.12 22:55 | cb4695e | telefon (Galaxy A06) | 3 | 13 | 4 |
| 4 | 15.12 23:21 | a8622c6 | komputer | 3 | 11 | 4 |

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

## Runda 2 — 15.12 22:34, commit 443e744, komputer

Surowy wynik: `.agenci/tester/runda_1215_2234_pc.txt`, arkusz: `.agenci/zrzuty/tester/arkusz_2234.jpg`. Wcześniejsze podejścia o 21:50, 21:58, 22:07, 22:16, 22:25 i 22:29 urywały się na błędach „MCP timeout” narzędzia Studio przy dużym obciążeniu komputera; to nie były błędy gry, a każde podejście zwalniało okno. Po zmianie automatu na minutowe kawałki gry w jednym wywołaniu runda przeszła do końca: jeden kawałek 65 s, drugi się nie zmieścił w oknie.

- **Działało:** panel poziomów jest już w grze i działa prawdziwym przyciskiem: „↑ Ulepsz” na dole ekranu otwiera panel z +1/+10/MAX i cenami, klik w maszynę podniósł poziom (+1 zmierzone na serwerze). W 65 s kawałka: kombo 100 i Cukrowy Szał, 382 dotknięcia, truskawkowa maszyna doszła do poziomu 15, dochód 3 → 22/s. Karta misji na górze ekranu szła dalej sama: od klikania przez „Złap niespodziankę” do „Klikaj maszyny 0/75”. Piniata pojawiła się sama. Konsola czysta.
- **Liczby AKCJI:** 3 zakupy i 15 poziomów w ok. 2,5 minuty gry, bo automat wydawał prawie wszystko na poziomy pierwszej maszyny. Ulepszenie średnio co ok. 10 s, cel spełniony. Na ekranie naraz są co najmniej 3 rzeczy: następny zakup, przycisk „Ulepsz”, karta misji i klikanie maszyn. Taśma do kasy dalej niesprawdzona: przy tym wydawaniu na poziomy do 9. zakupu daleko. Model Poziomów (`tools/balance.py`) przy mądrym kupowaniu daje 9. zakup w 4,8 minuty, ale dziecko klikające „Ulepsz” będzie zbierać kasę ręcznie dłużej.
- **Wejście myszą:** syntetyczna mysz automatu ani razu w czterech rundach nie poruszyła kombo, a przycisk pada ButtonR2 dał kombo 11 w podejściu o 22:16. Wniosek: automat nie umie udawać myszy dla `UserInputService`, a ścieżka prawdziwego wejścia działa dla pada. Klik myszą i palcem dalej musi sprawdzić człowiek albo Klikanie własną próbą.
- **Niespodzianka:** model był poza ekranem, gdy automat chciał kliknąć, więc `Catch` dalej niesprawdzone kliknięciem. Od rundy 3 automat podchodzi do modelu przed kliknięciem. Smakosz w tej rundzie nie dostał kliknięcia, bo między kawałkami zabrakło czasu okna; w podejściu o 21:50 przycisk „Podaj” był widoczny, ale klik trafiał w otwarty panel poziomów i nie dał monet. To zachowanie automatu: człowiek panel zamyka.
- **Wygląd i nuda:** jest gęściej niż w rundzie 1: karta misji, żółty przycisk ulepszeń i potwór smakosza przy okienku. Taśma na zrzutach tej rundy wygląda pusto, bo przy 3 zakupach jedzie mało cukierków. Panel poziomów przy 2–3 rzeczach jest w większości pustą ciemną kartą. Ocena **4/5**: dziecko cały czas ma co nacisnąć, a liczby rosną szybko; brakuje mi tylko pełniejszej taśmy na początku.

## Runda 3 — 15.12 22:55, commit cb4695e, telefon (symulator Galaxy A06 800×360)

Surowy wynik: `.agenci/tester/runda_1215_2255_tel.txt`, arkusz: `.agenci/zrzuty/tester/arkusz_2255_tel.jpg`.

- **Start rundy potknął się o stary błąd narzędzia:** `tools/e2e/luau/device.luau` dalej ustawia orientację przed urządzeniem i cała próba na telefonie kończy się błędem „orientation can only be set on mobile”. Ten błąd zgłaszali już Towarzysze i Klient2; `e2e.py phone` nie może przez to wystartować. Użyłem własnej kopii z dobrą kolejnością (najpierw urządzenie) i runda poszła. Zgłoszone Testom jeszcze raz z dzisiejszym dowodem.
- **Działało:** wejście od pustego profilu, zakup pieszo, kombo 100 i Cukrowy Szał, 362 dotknięcia w kawałku 60 s, panel poziomów prawdziwym przyciskiem (+1), karta misji szła dalej, konsola czysta. Na górze ekranu było widać prowadzenie do złotego smakosza.
- **Układ na telefonie (ze zrzutów):** licznik monet, karta misji i menu nie nakładają się; napis niespodzianki siedzi nad kartą misji i jest czytelny. Pasek kombo kończy się przed przyciskiem skoku, „↑ Ulepsz” stoi obok niego, nie pod nim, a joystick ma wolny lewy dół. Panel poziomów mieści się w szerokości, przyciski są duże, a nieaktywny zakup jest wyszarzony. Rozmiarów w pikselach nie mierzyłem w tej rundzie; od tego jest krok `layout` w e2e, który ruszy po naprawie urządzenia.
- **Misja „Złap niespodziankę” sama zmieniła się w „Klikaj maszyny”.** To nie błąd: w `src/shared/Missions` misja inna niż klikanie i zbieranie po 70 s bez ukończenia zamienia się na prostszą. Dobrze dla dziecka, bo karta nie wisi w nieskończoność na celu, którego nie umie zrobić.
- **Do sprawdzenia w rundzie 4:** zamykanie panelu poziomów klikiem w X (na ostatnim zrzucie tej rundy panel był dalej otwarty po moim kliku; automat od teraz to sprawdza i zgłasza osobno), złapanie niespodzianki po podejściu do modelu, smakosz między kawałkami.
- **Liczby:** 3 zakupy i 13 poziomów, dochód do 20,7/s. Ocena **4/5**: na małym ekranie wszystko ważne widać i da się trafić palcem, a gra dalej daje co chwilę coś do naciśnięcia.

## Runda 4 — 15.12 23:21, commit a8622c6, komputer

Surowy wynik: `.agenci/tester/runda_1215_2321_pc.txt`, arkusz: `.agenci/zrzuty/tester/arkusz_2321.jpg`. Pierwsza runda z oboma kawałkami gry po 60 s. Błąd urządzenia z rundy 3 jest już naprawiony w repo (2d9becf).

- **Działało wszystko, co runda ruszyła:** wejście od pustego profilu, zakup pieszo, panel poziomów przyciskiem (+1) i jego zamykanie klikiem w X (sprawdzone: po kliku nie ma przycisków panelu, więc otwarty panel na ostatnim zrzucie rundy 3 był winą mojego automatu, nie gry), smakosz obsłużony prawdziwym „Podaj” (+245) i misja smakosza od razu przeszła dalej na „Ulepsz maszyny”, kombo 98–99 i Szał w obu kawałkach, konsola czysta.
- **Liczby:** 3 zakupy i 11 poziomów w 120 s samej gry, na końcu 1397 monet przy cenie następnej maszyny ok. 1,9 tys. To jest zgodne z nowym modelem Balansu (zwykły gracz 7 zakupów i 12 poziomów w 10 minut, pierwszy rebirth 52 min; aktywny klikający 32 min), ale po przestrojeniu cen fabryka rośnie wolniej niż w rundzie 1, gdzie w podobnym czasie było 7 zakupów. Poziomów dalej wpada dużo, więc „co chwilę coś do kupienia” trzyma się na ulepszeniach, nie na nowych maszynach.
- **Dalej niesprawdzone:** złapanie niespodzianki kliknięciem (w tej rundzie żadna nie była w zasięgu między kawałkami, choć prowadzenie do złotego smakosza było widać), taśma od 9. zakupu (przy tym tempie automat w 5-minutowym oknie do niej nie dochodzi), klik myszą i palcem w maszynę.
- **Wygląd:** karty misji zmieniają się czytelnie, smakosz z napisem „Podaj” stoi przy okienku, pasek kombo i przycisk ulepszeń są zawsze pod ręką. Przy 3 zakupach fabryka wygląda jednak chudo: jedna maszyna, okienko i prawie pusta taśma, a za nią gołe wzgórze. Ocena **4/5** za tempo naciskania, z tą samą uwagą o pustej taśmie na początku.

## Gracz, runda 1 (punkt odniesienia) — 16.12, komputer + telefon (Galaxy A06 800×360), zrzuty `.agenci/zrzuty/gracz2/r1_*`

Grał Gracz (7–9 lat, od pustego profilu, tylko to, co rzuca się w oczy, ok. 4 min na komputerze i 2 min na telefonie). Kod: `966b597` plus niezatwierdzone prace Jasno, Gwiazdek i Wymiany z folderu (agenci nic jeszcze nie wypchnęli, więc to wersja sprzed Akcji 2). Pomocnicze skrypty: `.agenci/gracz2/g.py` (zrzut, klik, klawisz), `phone.py` (symulator telefonu).

**Błędy:** konsola serwera i klienta czysta w obu przejściach (0 błędów, 0 ostrzeżeń). Dwie rzeczy do sprawdzenia przez kogoś z prawdziwą myszą: (1) po kliku w przycisk „+1” na dymku „Poz. 1 → 2 / 10” przy maszynie nie widziałem zmiany liczby monet (196 stało w miejscu), a dymek dalej pokazywał „Poz. 1 → 2”; w „Zadaniach dziennych” było potem 1/7 ulepszeń, więc mogło zadziałać, tylko nic tego nie pokazało; (2) klik w ciemny blok i w taśmę obok maszyny nie liczył się do misji „Klikaj maszyny” (0/30 po 4+3 klikach), dopiero klik w samą czerwoną maszynę (6/30). Syntetyczna mysz Studio nie jest dowodem na dotyk palcem.

**Co robi dziecko, krok po kroku:**
- 0:00 widzi różową działkę, zielone strzałki, napis „Weź darmową maszynę” i zieloną tabliczkę „Maszyna truskawkowa GRATIS”. Strzałki prowadzą dobrze, ale idę prosto i **przechodzę za płytkę** (strzałki są za mną i widać pustą fioletową podłogę). Kupno wyszło dopiero po cofnięciu się i stanięciu na zielonym owalu.
- Klik w tabliczkę i w różową maszynę przed kupnem: nic się nie dzieje (nie ma jeszcze maszyny, ale napis „GRATIS” wygląda jak przycisk).
- Po kupnie kamera stoi tuż za postacią i **maszyny prawie nie widać** (czarny blok i kawałek taśmy). Napis „Dotykaj maszyn!” z ręką pojawia się dopiero po oddaleniu kamery kółkiem myszy i wskazuje małą czerwoną maszynę w tle. Na telefonie nie ma kółka: maszyna jest na lewej krawędzi ekranu i ledwo widoczna.
- Klik w czerwoną maszynę: działa, misja 6/30, wyskakuje dymek „Poz. 1 → 2, 10 monet, +1”. „+1” nie mówi dziecku, co to jest, ale prosta liczba przy monecie dała się zrozumieć lepiej niż „1 / 10 / MAX”.
- Za 140 monet jest Okienko: widać tabliczkę „Okienko 140” i pasek „Okienko: Limonka za 2 zakupy” w lewym górnym rogu. Wiadomo, po co zbierać.
- Plac i Głodomór: z działki widać plac dopiero z lotu ptaka (zrzut `r1_t03_plac.png`: łuk, czerwony miś, choinka). Na ekranie jest tylko „Piniata na placu ×7” i „Złoty smakosz >” na krawędzi, ale **ani słowa o Głodomorze**; dziecko nie wie, że ma do niego iść.
- Przyciski: „Prezent” i „Zadania” pojawiają się z „Nowe!”; jednocześnie wisi karta „Prezent czeka! Otwórz” pod nimi, więc są dwa prezenty naraz (jak zauważył koordynator). Zadania dzienne mają „Odkryj 2 nowe potwory”, czego nie rozumiem.

**Oceny 1–5:**
| Pytanie | Komputer | Telefon |
| --- | --- | --- |
| Wiem, co klikać | 3 (strzałki dobre, ale „kliknij maszynę” widzę za późno) | 2 (maszyny nie widać) |
| Ciągle coś się dzieje | 4 (balon, piniata, smakosz, kombo) | 4 |
| Jest co kupić | 4 (Okienko 140 i limonka za 2 zakupy) | 4 |
| Widzę Głodomora i plac | 1 | 1 |
| Nowe rzeczy (gwiazdki, wymiana, sąsiedzi) | 2: jest tylko „★ 0 · 1/24” nad głową, bez wyjaśnienia | 2 |
| Psuje się lub tnie | 5 (czysto, bez zacięć) | 5 |

**5 najważniejszych poprawek:**
1. Droga na plac i do Głodomora: strzałki jak do pierwszej maszyny, napis z nazwą, wskaźnik na krawędzi ekranu (`src/client/Guide/*`, `src/client/Feed/init.luau`).
2. Kamera po zakupie pierwszej maszyny ma pokazać maszynę (odsunąć albo obrócić na chwilę), na telefonie też; „Dotykaj maszyn!” od razu nad nią (`src/client/Guide/*`, `src/client/Clicks/Hint.luau`).
3. Klik w całą fabrykę (taśma, blok, napis maszyny) ma liczyć się jak klik w maszynę albo dać podpowiedź „kliknij maszynę” (`src/client/Clicks/init.luau`, funkcja `pick`).
4. Jedna karta prezentu zamiast dwóch i bez „+0 monet” (`src/client/Gifts`, `src/client/App/Interface.luau`).
5. Dymek ulepszenia „Poz. 1 → 2 / +1”: po kliku niech od razu zmienia liczby i miga, a przy „+1/+10/MAX” dopisać „ulepsz o…” (`src/client/Levels`).

**Niesprawdzone:** prawdziwy dotyk (mysz syntetyczna), gwiazdki w sklepie, wymiana, sąsiedzi, taśma do kasy (za krótka gra), Głodomór po dojściu. Trzy podejścia do kliku w taśmę/blok nie dały licznika, więc zapisuję to jako obserwację, nie jako pewny błąd.

## Gracz, runda 2 — 16.12, komputer, kod do `85bb174`/`e0b0d53` (Jasno, Sąsiedzi) z dopiskami Wymiany i Wydajności, zrzuty `.agenci/zrzuty/gracz2/r2_*`

Gwiazdki są w grze tylko jako „★ 0” w tabliczce i nad głową; sklepu gwiazdkowego, wymiany ani sąsiadów (poza przyciskiem) nie dało się dotknąć w tej rundzie (5 minut okna, trzy podejścia po błędzie „MCP timeout” narzędzia przy obciążonym Studio, każde zwolniło okno). Telefon w tej rundzie: niesprawdzony, jest w rundzie 3.

**Błędy:** konsola czysta. Jedna niezgodność tekstu z grą: misja i podpis ręki mówią **„Klikaj taśmę i maszyny!”**, ale klik w taśmę (5 kliknięć na środku taśmy, 560,385) nie podniósł licznika (0/30), a 5 kliknięć w samą czerwoną maszynę dało 5/30. Powtórzenie: kup maszynę truskawkową, oddal kamerę kółkiem, kliknij 5 razy w fioletową taśmę, potem 5 razy w maszynę. To dokładnie ta rzecz, którą opisał właściciel, tylko odwrotnie: dziecko dostaje napis „taśmę”, a liczy się maszyna. Przycisk „↑ Ulepsz” na dole: dwa kliki, panelu nie zobaczyłem (mogło się otworzyć i zamknąć; nie sprawdziłem trzeciego razu).

**Co się zmieniło na lepsze (wprost ze zrzutów):**
- Z działki widać wielki napis **„GŁODOMÓR / Tu jest plac Głodomora”** nad olbrzymim fioletowym potworem i drogę z kolorowych płytek (`r2_09_plac.png`). Wreszcie wiem, dokąd iść. Napis jest jednak widoczny tylko z kamery z góry, z poziomu postaci na działce (`r2_00.png`) go nie widać, a strzałki na starcie wciąż prowadzą wyłącznie do maszyny.
- Misja „Klikaj taśmę i maszyny” i ręka „Klikaj taśmę i maszyny!” nad czerwoną maszyną po oddaleniu kamery. Przycisk „♥ Sąsiedzi” po lewej, nie przeszkadza.
- Smakosz „★ PODAJ ★ Truskawka” przy okienku: klik dał +20 monet i od razu pojawił się przycisk „Album” z „Nowe!”.
- Tabliczka z nazwą gracza i „★ 0 · 1/24 · ★ 0 · ♥ 0” nad fabryką: nie wiem, co znaczą dwie gwiazdki i serduszko.

**Nadal źle:** kamera tuż za plecami po starcie zasłania maszynę (jak w rundzie 1, `r2_01.png`), a „Prezent” i „Paczka czeka!” dalej są dwa naraz; do tego dochodzą „Album”, „Zadania” i „Sąsiedzi”, czyli 6 przycisków na prawej krawędzi i lewej już w pierwszej minucie.

**Oceny 1–5 (komputer):** wiem, co klikać 3 (lepiej, ale napis „taśma” kłamie); ciągle coś się dzieje 4; jest co kupić 4 (Okienko 140 widać w tabliczce); widzę Głodomora i plac 4 (z góry tak, z ziemi nie); nowe rzeczy 2 (gwiazdki to tylko liczba, wymiany i sklepu nie widać w pierwszej minucie); psuje się/tnie 4 (cztery wywołania narzędzia padły na „MCP timeout”, w samej grze zacięć nie widziałem).

**5 najważniejszych poprawek:**
1. Klik w taśmę ma liczyć się jak klik w maszynę, albo napis ma mówić tylko „maszyny” (`src/client/Clicks/init.luau` `pick`, `src/shared/Missions`).
2. Wskaźnik „Głodomór” na krawędzi ekranu także z kamery za plecami, a po pierwszej maszynie strzałki na plac (`src/client/Guide/Road.luau`, `Lead.luau`).
3. Jeden prezent zamiast dwóch (przycisk „Prezent” i karta „Paczka czeka!”) (`src/client/App/Interface.luau`, `src/client/Gifts`).
4. Tabliczka nad fabryką „★ 0 · 1/24 · ★ 0 · ♥ 0”: podpisać każdą liczbę albo ukryć dwie na starcie (`src/client/Social`, `src/client/Stars`).
5. Po zakupie pierwszej maszyny kamera ma pokazać maszynę (odsunięcie na kilka sekund), na telefonie też (`src/client/Guide`).

## Gracz, runda 3 — 16.12, telefon (Galaxy A06 800×360) i komputer, kod do `8f5296d` (Jasno2: kliki w taśmę, strzałka Głodomora, odsunięcie kamery) i `4487980` (stragan Gwiazdek), zrzuty `.agenci/zrzuty/gracz2/r3_*`

**Błędy:** konsola czysta w obu przejściach. Jedna rzecz do ponownego sprawdzenia: **klik w taśmę na komputerze dalej nie liczy się** do misji „Klikaj taśmę i maszyny”, mimo commitu „belt taps count”. Kroki: wejdź, kup pierwszą maszynę (W 1,2 s, D 1,4 s), 5 razy kliknij środek fioletowej taśmy (400,395), potem tuż przy maszynie (60,395), potem czarny blok (150,520): licznik ciągle 0/30 (`r3_01_02c.png`, `r3_03c.png`). Na telefonie ten sam typ kliku w taśmę przy lewej krawędzi dał 5/30 (`r3_t02.png`), więc może liczy się tylko taśma blisko maszyny albo tylko w jej rzucie na ekran. Trzecie podejście wyczerpane; mysz syntetyczna klika samą maszynę poprawnie, więc to nie wina narzędzia.

**Co jest lepsze niż w rundzie 2:**
- Na starcie, z poziomu postaci, widać napis **„GŁODOMÓR – Tu jest plac Głodomora” ze strzałką na krawędzi ekranu** (telefon `r3_t00.png`, komputer `r3_00.png`). Strzałka obraca się w stronę placu. Ocena widoczności Głodomora skoczyła z 1 do 4.
- Z samego początku nie ma już dwóch prezentów: jest jedna karta „Paczka za 2:45 / 30 s dochodu” (przycisk „Prezent” pojawia się później).
- Przy fabryce widać „Sąsiedzi” i duży napis z nazwą gracza; stragan gwiazdkowy na placu jest ładny (miętowy sprzedawca, gwiazda, markiza, ranking „Najlepsi karmiciele”, `r3_04_sklep.png`) i podpis „Wolne miejsce – zaproś znajomego!” jest zrozumiały.

**Co nadal albo nowo źle:**
- **Napis Głodomora jest ogromny i zasłania fabrykę.** Na telefonie siedzi na środku ekranu, nad taśmą i postacią, a „Tu jest plac Głodomora” nachodzi na głowę postaci (`r3_t01.png`, `r3_t02.png`). Po zrobieniu kliku w taśmę przy maszynie nie widzę, w co klikam. Napis ma być mniejszy i przy krawędzi, a gdy dziecko jest przy własnej maszynie, tylko sama strzałka.
- **Odsunięcie kamery po pierwszej maszynie nie zadziałało** (ani na telefonie, ani na komputerze): maszyna dalej stoi na lewej krawędzi, widać czarny blok (`r3_00.png`, `r3_t01.png`). Dłoń „Dotykaj maszyn” widać dopiero po oddaleniu kółkiem, na telefonie nie ma jak.
- **Stragan gwiazdek**: stoję przy nim (`r3_05.png`), klikam sprzedawcę i nic się nie otwiera, nie ma napisu „Sklep” ani ceny, nie ma strzałki „kliknij”. Mogło być tak, bo mam 0 gwiazdek, ale dziecko nie wie ani że to sklep, ani że potrzebuje gwiazdek. Środkowy napis „Złoty smakosz” zawisł przed postacią, gdy klikałem (`r3_06.png`).
- Wymiany i sąsiadów (okno prośby) nie dało się sprawdzić, bo gram sam na serwerze Studio. Nie ma też komu kliknąć w gracza.
- Nie zdążyłem do taśmy do kasy ani do rebirth (5 minut okna na rundę).

**Oceny 1–5:** wiem, co klikać: komputer 3, telefon 3 (belt tap działa, ale maszyny nie widać); ciągle coś się dzieje 4 / 4; jest co kupić 4 / 4; widzę Głodomora i plac 4 / 3 (na telefonie napis zasłania fabrykę); nowe rzeczy (gwiazdki, wymiana, sąsiedzi) 2 / 2 (stragan bez podpisu, wymiana i sąsiedzi nie do sprawdzenia solo); psuje się lub tnie 5 / 5 (zero błędów w konsoli; trzy próby w tej rundzie bez MCP timeout).

**5 najważniejszych poprawek:**
1. Zmniejszyć napis Głodomora i przesunąć go z centrum ekranu; przy własnej fabryce tylko strzałka (`src/client/Guide/Road.luau`, `Lead.luau`).
2. Naprawdę odsunąć kamerę po pierwszej maszynie albo odwrócić ją na maszynę, także na telefonie (`src/client/Guide/*`).
3. Klik w taśmę na komputerze (każdy kawałek taśmy) ma liczyć się tak samo jak na telefonie (`src/client/Clicks/init.luau`).
4. Stragan gwiazdek: podpis „Sklep gwiazdek ⭐”, tekst „Zdobywaj gwiazdki, karmiąc Głodomora” i reakcja na klik także z 0 gwiazdek (`src/client/Stars/World.luau`, `init.luau`).
5. Wyjaśnić liczby nad fabryką „★ 0 · 1/24 · ★ 0 · ♥ 0” albo ukryć je na starcie (`src/client/Social`).

## Gracz3, runda 1 — 16.12, komputer (1450×764) i telefon (symulator iPhone XR 896×414), kod `ac2f330` plus niezatwierdzone zmiany z folderu, zrzuty `.agenci/zrzuty/gracz3/r1_*` (komputer), `t1_*`, `t2_*` (telefon)

**Błędy konsoli:** żadnych (dziennik Studio z filtrem „rror|arn” pusty w obu wejściach). Dwie rzeczy do sprawdzenia przez człowieka z prawdziwą myszą: (1) **kliknięcia w taśmę i w maszynę dalej nie podnoszą licznika „Klikaj taśmę i maszyny” (0/30)**. Kroki: od pustego profilu W 1,2 s, D 1,4 s (kupno maszyny truskawkowej), potem 4 kliki w środek taśmy (400,395), 3 w czarny blok (150,520), 3 przy maszynie (60,395): ciągle 0/30 (`r1_02.png`, `r1_03.png`); to samo na telefonie (`t1_02.png`). Przypominam, że syntetyczna mysz Studio w rundach Gracza dawała 6/30 tylko na czerwonej maszynie, której po starcie nie widać. (2) **Przycisk „Sklep” w prawym górnym rogu telefonu (nowy, z „Nowe!”) po dwóch kliknięciach nie otworzył niczego** (`t2_01.png`, `t2_02.png`); nie wiem, czy to narzędzie (współrzędne w symulatorze), czy gra. Trzeciego podejścia nie robiłem. Okno wymiany i sąsiadów: grałem sam, więc nie otworzyłem prośby; „♥ Sąsiedzi” widać po lewej (`r1_03.png`). Wejścia serwerowe: przewinięcie postępu hookiem testowym (10 zakupów, 460/s) przeszło; `Stars.add` z serwera Studio zwróciło false (0 gwiazdek), więc sklep gwiazdkowy sprawdziłem tylko od strony widoku.

**Co zobaczyło dziecko:**
- Start: zielona tabliczka „Maszyna truskawkowa GRATIS”, pasek „Weź darmową maszynę”, mała strzałka „GŁODOMÓR – Tu jest plac Głodomora” przy prawej krawędzi (`r1_00.png`). Napis jest teraz mały i nie zasłania fabryki, to duża poprawa względem rundy 3 Gracza.
- Strzałki na płytki: idę prosto i kupno wychodzi.
- Po kupnie kamera nadal stoi za plecami i **maszyna siedzi na lewej krawędzi jako czarny blok** (`r1_01.png`, `t1_01.png`); „kamera pokazuje pierwszą maszynę” u mnie nie zadziałało ani na komputerze, ani na telefonie. Taśma z truskawkami jedzie i to cieszy.
- Przycisk „⬆ Ulepsz” na dole jest jeden i jasny (szary, potem żółty, gdy stać), to lepsze niż „1/10/MAX”. Po kliku nie zobaczyłem zmiany (`r1_04.png`), bo nie wiem, który poziom.
- Na prawej krawędzi po chwili: „Prezent”, „Zadania”, karta „Paczka czeka!”, a po lewej „♥ Sąsiedzi”, „Meteoryt ×4”, „Nie podano”: 6–7 rzeczy naraz (`r1_03.png`), za dużo na pierwsze 2 minuty, ale mniej niż w rundzie 2 Gracza.
- Telefon: Głodomór ma teraz zielony avatar „Nowe!” i napis „GŁODOMÓR, Tu jest plac Głodomora” na lewej krawędzi (`t2_00.png`) i przycisk „Sklep” na prawej; stragan gwiazdek z markizą jest ładny i widać „Najlepsi karmiciele”, ale do 0 gwiazdek nic nie tłumaczy, po co.

**Oceny 1–5 (komputer / telefon) i porównanie z rundą 3 Gracza:**
| Pytanie | Komputer | Telefon | Runda 3 Gracza |
| --- | --- | --- | --- |
| Wiem, co klikać | 3 | 3 | 3 / 3 |
| Ciągle coś się dzieje | 4 | 4 | 4 / 4 |
| Jest co kupić | 4 | 4 | 4 / 4 |
| Widzę Głodomora i plac | 4 | 4 (napis mały, już nie zasłania) | 4 / 3 |
| Nowe rzeczy zrozumiałe | 3 („Ulepsz” jasne, gwiazdki wciąż bez wyjaśnienia) | 2 („Sklep” nie otwiera się) | 2 / 2 |
| Psuje się lub tnie | 4 (konsola czysta, ale kliki w taśmę nie liczą się, a „Sklep” nie reaguje) | 4 | 5 / 5 |

**5 najważniejszych poprawek:**
1. Kliknięcie w taśmę i maszynę ma podnosić licznik także tam, gdzie maszyny prawie nie widać; albo prawdziwie pokazać maszynę (`src/client/Clicks/init.luau`, `src/client/Guide/*`).
2. Kamera po zakupie pierwszej maszyny wciąż nie odsuwa się: maszyna jest czarnym blokiem przy lewej krawędzi (`src/client/Guide/*`, `src/client/Camera*`).
3. Przycisk „Sklep” na telefonie ma reagować na pierwsze dotknięcie i pokazać okno, także przy 0 gwiazdek, z napisem „Gwiazdki dostajesz za karmienie Głodomora” (`src/client/Stars/init.luau`).
4. Odciążyć lewą i prawą krawędź w pierwszych 2 minutach: „Meteoryt”, „Nie podano”, „Zadania”, „Prezent”, „Paczka” po kolei, nie razem (`src/client/App/Interface.luau`).
5. „★ 0 · 1/24” nad głową dalej bez podpisu; opisać „1/24” (maszyny) i gwiazdkę na starcie (`src/client/Social`, `src/client/Stars`).

**Niesprawdzone:** wymiana i okno sąsiadów po kliku w innego gracza (brak drugiej osoby), prawdziwy dotyk, taśma do kasy, rebirth.

## Gracz3, runda 2 — 16.12 ok. 10:50, komputer (1450×764) i telefon (symulator iPhone XR 896×414), kod `a6e1a17` (Jasno2 tura 2), zrzuty `.agenci/zrzuty/gracz3/r2_*` (komputer), `t3_*` (telefon)

**Błędy konsoli:** żadnych (dziennik Studio „rror|arn” pusty w obu wejściach). Do powtórzenia przez człowieka: (1) **kliki w taśmę, maszynę i czarny blok dalej nie ruszają licznika „Klikaj taśmę i maszyny” (0/30)**. Kroki: pusty profil, W 1,2 s, D 1,4 s (kupno), 3 kliki w taśmę (400,395), potem 2 w blok (120,560): 0/30 (`r2_02.png`, `r2_03.png`); to samo w rundzie 1. Zgłaszam trzeci raz z rzędu (po rundach 1–3 Gracza). Przy tej kamerze maszyny nie widać, więc nie wiem, w co dziecko ma klikać. (2) **Telefon: przycisk „Sklep” (prawy górny róg, „Nowe!”) i sprzedawca na straganie nie reagują na klik** (trzy kliki w rundzie 2: przycisk 767,89; zielony sprzedawca 442,237; plus dwa w rundzie 1): okno nie otwiera się, nic się nie zmienia (`t3_01.png`, `t3_23.png`). Nie wiem, czy to syntetyczna mysz w symulatorze (przy innych przyciskach nie miałem pewności), czy gra; dwie rundy z rzędu bez efektu wymagają sprawdzenia palcem. Serwer: `Stars.add(p, 60, "refund")` ze skryptu Studio zwraca false (0 gwiazdek), więc nie mogłem sprawdzić zakupu w sklepie; okno wymiany i sąsiadów: gram sam, brak drugiego gracza do kliknięcia.

**Co zobaczyło dziecko:**
- Napis Głodomora jest teraz u góry pod paskiem zadania, mały, ze strzałką w lewo (`r2_01.png`); nie zasłania fabryki. Bardzo dobrze. W drugiej wersji z telefonu (po przeniesieniu pod stragan) „GŁODOMÓR – Tu jest plac Głodomora” jest za to duży, żółty i nachodzi na tabliczkę „★ 0 · 10/24” (`t3_00.png`): z bliska wciąż za duży.
- Kamera nadal nie pokazuje pierwszej maszyny: po zakupie z lewej widać czarny blok jak ściana (`r2_01.png`); „Sklepik” na PC to jedyny kolorowy akcent, maszyny nie widzę wcale.
- „⬆ Ulepsz” zostaje jeden prosty przycisk; po kliku na komputerze nic nie mówi, ile poziomów (nie stać mnie przy 28 monetach, przycisk szary, to jasne).
- Po przewinięciu postępu (10 zakupów, 460/s): baner „Czekoladowy wodospad – Mięta za 2 zakupy”, zielony Głodomór „Nowe!” na lewej krawędzi z podpisem, „Paczka +13,8K monet”: ciągle się coś dzieje, ale z lewej strony wchodzi cała kolumna drobnych kart, ledwo czytelnych na telefonie (`t3_00.png`).
- Gwiazdki lecące do licznika i wesoła budka: budkę widać z bliska (miętowy sprzedawca, żółty podest), ale bez zakupu gwiazdek nie zobaczyłem animacji lotu gwiazdek ani dźwięków (nie sprawdzałem dźwięku).

**Oceny 1–5 (komputer / telefon) i porównanie z rundą 3 Gracza i rundą 1 Gracza3:**
| Pytanie | Komputer | Telefon | Runda 3 Gracza | Runda 1 Gracza3 |
| --- | --- | --- | --- | --- |
| Wiem, co klikać | 3 | 3 | 3 / 3 | 3 / 3 |
| Ciągle coś się dzieje | 4 | 4 | 4 / 4 | 4 / 4 |
| Jest co kupić | 4 | 4 | 4 / 4 | 4 / 4 |
| Widzę Głodomora i plac | 5 (mały napis u góry, strzałka) | 4 (z bliska za duży) | 4 / 3 | 4 / 4 |
| Nowe rzeczy zrozumiałe | 3 | 2 (Sklep nie reaguje) | 2 / 2 | 3 / 2 |
| Psuje się lub tnie | 4 | 4 | 5 / 5 | 4 / 4 |

**5 najważniejszych poprawek:**
1. Naprawić klik w taśmę i maszynę, test w grze z zakupioną maszyną i widokiem jak dziecka, bez oddalania kółkiem (`src/client/Clicks/init.luau`, `Hint.luau`).
2. Kamera po pierwszym zakupie ma naprawdę pokazać maszynę (obrót ku maszynie na kilka sekund); dziś lewy brzeg ekranu zasłania czarny blok (`src/client/Guide/*`, kamera w `src/client/Camera*`).
3. Przycisk „Sklep” i sprzedawca na telefonie: sprawdzić, czy dotknięcie w ogóle otwiera okno (dwie rundy bez reakcji), i dopisać „Gwiazdki z karmienia Głodomora” w oknie (`src/client/Stars/init.luau`, `World.luau`).
4. Napis Głodomora z bliska (przy straganie) zmniejszyć albo schować, gdy dziecko stoi obok niego (`src/client/Guide/Road.luau`).
5. Lewą kolumnę kart (Okienko, wodospad, zadanie, Głodomór „Nowe!”) na telefonie zredukować do jednej naraz albo powiększyć napisy (`src/client/App/Interface.luau`, `src/client/Ui/Layout.luau`).

**Niesprawdzone:** zakup w sklepie gwiazdkowym, okno wymiany, okno sąsiadów po kliku w gracza, dźwięki, lot gwiazdek, prawdziwy dotyk.
