# Grywalność: pierwsze 40 minut dziecka i co poprawić (Projektant, 15.12)

Właściciel po pierwszej wersji: „trochę pusto, mało upgradów, ciągle zbieram hajs, żeby po kolei jedną rzecz brać; więcej animacji, więcej klikania, ciągle coś ma się dziać”. Od tego czasu doszły poziomy, taśma do kasy, klikanie z Szałem, niespodzianki, misje, ozdobiona działka i dźwięki. Ten plik sprawdza, czy to razem daje dobrą zabawę, i wybiera kolejne poprawki.

Źródła liczb: `src/shared/Purchases.json`, `Levels`, `Clicks/Config`, `Surprises/Config`, `Missions/init.luau`, `FeatureConfig`, model `tools/fullbalance.py` (te same profile graczy co w docs/BALANS.md, oś czasu wyciągnięta własnym skryptem z `Player.events` i `level_moments`, ziarno 1, trzy ziarna do porównań). Zrzuty: `.agenci/zrzuty/koordynator/akcja2.jpg`, `dlon_tel.jpg`, `poziomyui/sheet_final.jpg`, `niespodzianki/arkusz.jpg`, `sok/pc/sheet.jpg`, `tester/arkusz_2255_tel.jpg`. Nic z tego nie jest pomiarem na dzieciach: to model plus ocena zrzutów.

Dziecko 8–12 lat w tym opisie gra jak „aktywny spokojny” z modelu (1,5 dotknięcia/s, łapie 60% niespodzianek, kupuje poziomy często, ale nie idealnie), czasem jak „zwykły” (zagląda co 30 s, bawi się na placu).

## 1. Pierwsze 40 minut, minuta po minucie

| Czas | Co się dzieje (liczby z plików) | Co dziecko czuje | Ryzyko |
| --- | --- | --- | --- |
| 0:00–0:10 | Ekran wczytywania, potem działka z płotem, pomocnikami i duchem maszyny. Karta misji „Weź darmową maszynę”, strzałka do płytki. | Ładnie, wiadomo, dokąd iść. | Na pierwszym kadrze jest ok. 15 elementów HUD: portfel, cel, Pupile, misja, 5 przycisków menu, zadania, 3 tabliczki cen (140, 300, 1,9K), „Ulepsz”. Przycisk „Przepis” nic nie znaczy do rebirth. |
| 0:05 | Truskawkowa maszyna, **2 monety/s**. Dłoń „Dotykaj maszyn!”, misja 1: „Klikaj maszyny 0/30, +14”. | Klika, bo dłoń skacze. | Dotknięcie jest warte 0,1 s dochodu = **0,2 monety** (napis pokazuje „+1”, portfel prawie stoi). Klikanie dopłaca najwyżej +40% = 0,8 monety/s. Nagroda za 30 dotknięć: 14 monet. To jest dokładnie „mało klikania się opłaca”. |
| 0:05–0:47 | Czekanie na Okienko (140). Bieg na stos po monety. | Nuda numer 1: 40 s zbierania na jedną rzecz. | **Błąd:** stojąc na stosie i klikając, dziecko nie zbiera nowych monet (`Runtime.luau:189` zbiera tylko przy wejściu). Widzi rosnący stos pod nogami i stały portfel. |
| 0:47 / 1:23 | Okienko (×1,5), Lukrownica (×1,5). Misja 2 „Ulepsz raz”: poziom kosztuje 10 monet i daje +0,2/s. | Coś się dzieje, ale zakupy to „bramki”: zmiana dochodu nie widać na ekranie. | Pierwszy poziom „+0,2/s” nic nie mówi dziecku. |
| 1:00 | Pierwsza niespodzianka (meteoryt ×4 albo balon, 8–12 monet). Potem co 20–40 s. | Bieg za meteorytem: dobre. | Wypłata 4–6 s dochodu. Przy 2/s to 8–12 monet, mniej niż jeden poziom. |
| 1:30–2:00 | Pierwszy Cukrowy Szał (gwarantowany 75 s po pierwszym dotknięciu): tęczowy pasek, muzyka 1,2×, taniec potworów. | **Pierwsze „wow”.** | Szał płaci 0,25 s dochodu za dotknięcie, czyli 0,5 monety. Ładny, ale biedny. |
| 2:14 | Kwaśna limonka (6/s): pierwsza nowa reakcja potwora. | Śmieszne. | — |
| 2:14–6:19 | Ściany w paski (3:38), Posypka (4:58): same bramki. Smakosz co 40–50 s, niespodzianki, karty misji. Bieganie na stos co 20–40 s. | Nuda numer 2: **cztery minuty bez nowego smaku**, a dalej ręczne zbieranie. | Tu dziecko najczęściej wyjdzie. Według DESIGN.md chili miało być w 2:30, jest w 6:19. |
| 6:19 | Chili: potwory zieją ogniem. | Najlepszy moment pierwszych 10 minut. | Za późno. |
| 7:25 / 9:17 | Drugie okienko, dach z neonem. Od 9. zakupu **darmowa taśma do kasy**. | Ulga: koniec biegania. | AKCJA.md chciała tego w 4. minucie. |
| 10:00 | Napój gazowany (klienci odlatują). Pierwszy pełny Głodomór (`fillSeconds` 600): 2× dla serwera przez 2 min. | Drugi szczyt. | Głodomór napełnia się sam. Dziecko nie musi nic zrobić ani pójść na plac, więc często nawet nie zauważy deszczu. |
| 11:05 / 12:50 | Czekoladowy wodospad, lodowa mięta. | Wszystkie mechaniki gry już pokazane. | Po 13. minucie nie dochodzi żadna nowa czynność ani zabawka. |
| 13–39 | 12 płytek, średnio co 2–2,5 min (najdłuższe przerwy: 132 s po 13. zakupie, 101 s po 14.). Poziomy co kilka sekund, ale są **minuty bez niczego do kupienia** (spokojny: średnio 4 minuty na przejście, zwykły: 16,7). Galaktyka w 31. minucie. | „Zbieram na jedną rzecz” wraca. Liczby rosną (1e9), ale to ciągle ten sam ruch: klik, „Ulepsz wszystko”, płytka. | Album: smakosz bierze **losowy** gatunek z 24, więc pierwsza pełna strona (pupil +3%) wychodzi średnio po **33 obsłużonych smakoszach, ok. 25 minut** (zwykły: ok. 50). Kolekcja praktycznie niewidoczna w pierwszej sesji. |
| 39:25 | 24. zakup, rebirth „Nowa receptura”: fabryka od zera, +27% dochodu, 3 Złote Przepisy. | Ciekawość. | Ceremonia to baner „Nowa receptura!” i kilka cząstek (zrzut `sok/pc/sheet.jpg`). Panel Przepisów to 9 ulepszeń bez podpowiedzi. Zwykłe dziecko dochodzi do rebirth dopiero po **52 minutach**, poza tą sesją. |
| 39:30–45:00 | 10 zakupów w 6 minut (każdy co 20–40 s), od razu taśma do kasy. | Najlepsze tempo całej gry, „jestem silny”. | Brak nowości: te same maszyny w tej samej kolejności. Nowy wygląd fabryki dopiero po 1., 3. i 5. rebirth, i to dziecko musi samo zauważyć. |

Kiedy dziecko wyjdzie: najczęściej **między 2. a 6. minutą** (wolne liczby, bieganie po monety, brak nowego smaku), drugi raz **ok. 15.–25. minuty** (powtarzalność, przerwy po 2 minuty, nic nowego), trzeci raz **tuż po rebirth**, jeśli nie zrozumie, po co zaczęło od zera.

Co działa dobrze i trzeba zostawić: duch maszyny i trasa cukierków na starcie, dłoń nad maszyną, Szał przed 2. minutą, niespodzianki co 20–40 s z podpisem kierunku, karta misji z zastępstwem po 70 s, „Ulepsz wszystko, na co mnie stać”, pasek kombo, układ telefonu (testy i zrzuty Galaxy A06).

## 2. Co robią popularne tycoony i klikanki na Robloxie (tylko mechaniki)

Najczęściej wymieniane dziś tycoony to m.in. Restaurant Tycoon 2, Retail Tycoon 2, Theme Park Tycoon 2 i Mega Mansion Tycoon; do tego klikanki i hodowanie (ogrody, kolekcje postaci). Roblox od czerwca 2026 ocenia gry w polecanych według utrzymania graczy przez 28 dni i premiuje wspólną grę, więc „powód, by wrócić” i „powód, by grać razem” są ważniejsze niż sam pierwszy dzień.

| Mechanika, która trzyma dzieci | Jak to robią inni | U nas | Brakuje |
| --- | --- | --- | --- |
| Widoczny wzrost bazy | Klasyczne tycoony: wiele przycisków naraz w grupach, każdy coś stawia. | 24 zakupy stawiają rzeczy, poziomy, 2 płytki naprzód. | 16 z 24 zakupów to bramki: mnożnik bez widocznej zmiany zachowania. Brak zabawek do ruszania w fabryce. |
| Częste nowości na starcie | Nowa rzecz co kilkanaście sekund, nowa „postać” co minutę. | Poziomy co kilka sekund, ale nowy smak dopiero 2:14, potem 6:19. | Nowe reakcje wcześniej i częściej. |
| Kolekcja („indeks”) | Lista do zapełnienia, widoczne puste miejsca, nagroda za komplet. | Album 24 gatunków, pupile za strony. | Losowy dobór smakosza: pierwsza strona po ok. 25 min. |
| Cel na sesję | „Następne odblokowanie” z podglądem, zadania. | Karta misji, zadania dzienne, okienko celu z następną płytką. | Podgląd następnej *śmiesznej* rzeczy („Chili: potwory zieją ogniem, jeszcze 2 zakupy”). |
| Nagrody za czas i powrót | Prezenty za minuty gry, seria dni, kody. | Prezent dzienny, dochód offline, kody (moduł `Codes`). | Prezenty za czas w jednej sesji z jawną zawartością. |
| Wspólne zdarzenia serwera | Pogoda, wydarzenia dla wszystkich, wspólny cel na środku. | Głodomór, wspólna piniata co 180 s, +10% za znajomego. | Głodomór nie wymaga udziału; nic nie ściąga dzieci w jedno miejsce poza piniatą. |
| Chwalenie się | Tabliczka nad głową z rebirth, ogłoszenia rzadkich osiągnięć, rankingi. | Rankingi, serca na tabliczce działki, wygląd po 1./3./5. rebirth. | Nic nad głową postaci, brak ogłoszeń na serwerze. |
| Rebirth jako święto | Duży efekt, jasno pokazany zysk, coś nowego od razu. | Baner i +27%. | Ceremonia i „co nowego” po rebirth. |

Odrzucamy: jajka, skrzynki i wszelkie losowanie nagród (także darmowe „koło”), kradzieże cudzych rzeczy, handel, liczniki „tylko dziś”.

## 3. Poprawki według zysku dla zabawy do kosztu

S = do kilku godzin jednego agenta, M = ok. dnia, L = kilka dni. ★ = **pięć szybkich na dziś w nocy**. Granice dla wszystkich: bez losowania za monety i Robuxy, bez skrzynek, bez nacisku na sklep, bez błysków całego ekranu i migania częściej niż 3 razy na sekundę, serwer liczy pieniądze, telefon w budżecie z AKCJA.md (razem 1,5 ms i 150 części na nowe rzeczy). Każda zmiana liczb: `python tools/fullbalance.py` musi przejść cele z BALANS.md.

### ★ 1. Stos zbiera, gdy na nim stoisz (S, błąd) ✓ zrobione 16.12 (Szybkie, eca640c, test tests/pile_stand.luau, w Studio portfel rośnie co 0,5 s na stosie)
- **Co:** w `src/server/Runtime.luau:189` zbieranie tylko przy wejściu (`pile and not e.onPile`). Zmiana: gdy gracz stoi na stosie, zbieraj co `S.cooldown` (np. co 0,5 s), nie tylko przy wejściu. Klient (`Guide/Pile`, `Fx.collect`) pokazuje lot monet przy każdej porcji, ale nie częściej niż co 0,5 s.
- **Dlaczego:** to główny sposób gry przed taśmą (klikanie stojąc w miejscu), a dziś portfel stoi. Bezpośrednio „ciągle zbieram hajs”.
- **Sprawdzenie:** test Lune w stylu `tests/levels_server.luau`: gracz na stosie 10 s, `Coins` rośnie co krok. Tester: „stań na stosie, klikaj minutę” daje wzrost portfela.

### ★ 2. Album bez powtórek (S) ✓ zrobione 16.12 (Szybkie, a69e6e5, tests/album_order.luau)
- **Co:** `src/server/Orders.luau:37` (`math.random(#species)`): smakosz bierze gatunek, którego gracz jeszcze nie ma, z najniższej niepełnej strony (kolejność `MonsterSpecies` lub losowo tylko wśród brakujących z tej strony). Pełny album: znów losowo. Bez zmiany nagród.
- **Liczby:** pierwsza strona (+3%, pupil) po 6 smakoszach, czyli ok. **4,5 min** zamiast ok. 25 min; cały album po 24 smakoszach, ok. 18 min aktywnej gry zamiast kilku godzin. Pupile wpadają w 5., 9., 14., 18. minucie: strumień nowości w środku przejścia. Album daje najwyżej +12%, więc przejście skraca się o ok. 1 min (do potwierdzenia w `fullbalance.py`; model zakłada losowy gatunek, trzeba poprawić `self.album.add`).
- **Sprawdzenie:** test, że 24 kolejne obsłużenia dają 24 różne gatunki i 4 pełne strony; `fullbalance.py` z nową regułą: aktywny klikający dalej 30–40 min.

### ★ 3. Taśma do kasy od 5. zakupu (S) ✓ zrobione 16.12 (Szybkie, 76ba0db, w Studio taśma od 5. zakupu; baner i animacja: Szlif)
- **Co:** `Purchases.json` → `levels.beltAt` 9 → **5**. Przy włączeniu `Juice.banner("Taśma do kasy działa!")` i krótka animacja taśmy od stosu do portfela (jeśli jeszcze jej nie ma).
- **Liczby:** taśma u spokojnego w **3:38** (dziś 9:17), u klikającego 2:57, u zwykłego 5:40. Cel AKCJA.md „ok. 4 min”. Model nie liczy biegania po stos, więc czasy rebirth się nie zmieniają (sprawdzone `--set purchases.levels.beltAt=5`: 40,2 / 52,0 / 32,3 min, bez zmian).
- **Sprawdzenie:** `tests/levels*.luau` i księga `tests/soak` z nowym progiem; Tester: od 5. zakupu `Coins` rośnie bez wchodzenia na stos.

### ★ 4. Dotknięcie zawsze warte co najmniej 1 monetę (S) ✓ zrobione 16.12 (Szybkie, abdc081, w Studio 14 kliknięć = 14 monet przy 2/s)
- **Co:** w `src/shared/Clicks/Config.luau` nowe `minTapCoins = 1` (w Szale 2) i `minCapCoins = 3` monety/s (w Szale 8). `Logic.value` = `max(rate × tapSeconds, minTapCoins)`, `Logic.refill` = `max(cap × rate, minCapCoins)`. Serwer dalej liczy wszystko w `Logic.pay`.
- **Liczby:** przy 2/s dziecko klikające 4/s dostaje +3 monety/s, czyli dochód ×2,5 zamiast ×1,4; napis „+1” staje się prawdą. Przestaje mieć znaczenie, gdy `0,4 × dochód ≥ 3`, czyli od ok. 7,5/s (ok. 1. minuty). Okienko o ok. 20 s wcześniej. Bot 1000/s dostaje najwyżej 3 monety/s, czyli tyle co dziecko.
- **Sprawdzenie:** przypadek w `tests/clicks_logic.luau` (dochód 2/s, 10 dotknięć = 10 monet, limit 3/s), test nadużyć `abuse_tap` bez zmian, `fullbalance.py` (port reguł w `click_extra`) bez spadku aktywnego poniżej 30 min.

### ★ 5. Hojniejsze misje wstępu (S) ✓ zrobione 16.12 (Szybkie, ef74579, w Studio misja 1 „+60”)
- **Co:** w `src/shared/Missions/init.luau` nagroda kart 1–10 z tabeli `introSeconds = {30, 30, 25, 25, 20, 20, 15, 15, 15, 15}` sekund dochodu (dziś 7, co piąta 15); od 11. karty bez zmian (7 / 15). Nagroda dalej zależy tylko od numeru i stawki, więc `valid()` działa; zapisane karty w trakcie przeliczą się raz przez `make()` z tym samym numerem.
- **Liczby:** misja 1 płaci **60 monet zamiast 14** (43% Okienka), misja 2 ok. 240 zamiast 56. Razem ok. 125 s dochodu ekstra w pierwszych ok. 5 minutach, czyli jeden zakup wcześniej. Udział misji w 10 minutach rośnie z ok. 5% do ok. 12%; w całym przejściu poniżej celu 15%.
- **Sprawdzenie:** `tests/missions*.luau` czytają tabelę z konfiguracji; `fullbalance.py` (`load_missions`) z tabelą: misje ≤ 15% monet, aktywny 30–40 min.

### 6. „Następny smak” w okienku celu (S–M)
**ZROBIONE (Odsłona 16.12, opis i zrzuty w docs/ODSLONA.md):** kółko z potworem i licznik w okienku celu, druga linia „Chili za 2 zakupy”, zbliżenie 2 s po zakupie maszyny. Reakcja trwa 2–3 s, bez ognia w miniaturze.
- **Co:** okienko pod portfelem (dziś „Okienko 140 monet”) pokazuje dodatkowo najbliższą **maszynę**: ikonę smaku, 1-sekundową pętlę reakcji (mały potwór z ogniem, lodem itd.) i „jeszcze 2 zakupy”. Po zakupie maszyny: zbliżenie kamery na pierwszego potwora, który ją je (raz na maszynę, 2 s, da się pominąć ruchem).
- **Pliki:** `src/client/Guide`, `src/client/Monsters` (miniatura w `ViewportFrame` tylko dla jednego potwora), teksty w `Locales`.
- **Sprawdzenie:** zrzut telefonu i PC, czytelne przy 139 × 29 px; perf `ViewportFrame` < 0,2 ms.

### 7. HUD odsłaniany po kolei z „Nowe!” (S–M)
**ZROBIONE (Odsłona 16.12, docs/ODSLONA.md):** menu, Pupile i Zadania odsłaniają się z podskokiem i „Nowe!”, stary postęp ma wszystko od razu, tabliczki płytek naprzód tylko ≤ portfel + 60 s dochodu. Ustawienia zostają od startu.
- **Co:** na start tylko portfel, misja, kombo, „Ulepsz”. Pozostałe przyciski wyskakują z podskokiem i kropką „Nowe!” w chwili, gdy mają sens: Pupile przy pierwszym pupilu, Album przy pierwszym smakoszu, Prezent po 2 min, Sklep po 9. zakupie (zgodnie z DESIGN.md „w pierwszych 10 minutach gra o sklepie nie mówi”), Przepis po pierwszym rebirth. Tabliczka płytki „naprzód” tylko, gdy cena ≤ portfel + 60 s dochodu (dziś 1,9K wisi przy 87 monetach).
- **Pliki:** `src/client/App/*` (wspólne, przez `.agenci/blokada`), `src/client/Levels/Pads.luau`, `Ui/Layout` bez zmian (rezerwacje zostają).
- **Dlaczego:** mniej szumu na starcie i 5 małych „nowości” w pierwszych 10 minutach za darmo.
- **Sprawdzenie:** zrzut pierwszej sekundy: najwyżej 6 elementów HUD; Tester: każdy przycisk pojawia się dokładnie raz.

### 8. Smaki wcześniej: maszyna co drugi zakup na starcie (M) ✓ zrobione 16.12 (Szybkie, 1decf7c, stare zapisy: PurchaseOrder.migrate, tests/purchase_order.luau)
- **Co:** kolejność w `Purchases.json` (pole `order`, ceny zostają przy pozycji): 1 truskawka, 2 okienko, 3 **limonka**, 4 lukrownica, 5 **chili**, 6 ściany, 7 posypka, 8 drugie okienko, 9 **napój**, 10 dach z neonem, dalej bez zmian. Wartości maszyn i ceny do przestrojenia w `fullbalance.py` (te same cele).
- **Liczby (szacunek do potwierdzenia):** limonka ok. 1:20 zamiast 2:14, chili ok. **3:30** zamiast 6:19, napój ok. 7:30 zamiast 10:00. Najdłuższy czas bez nowego smaku w 10 min: ok. 2,5 min zamiast 4.
- **Pliki i ryzyka:** `Purchases.json`, `Customers` (okienka przy zakupach 2, 8, 23), `FactoryArt` (miejsca brył), `Plot/Layout.keepOut`, `tests/soak`, przewodnik. Zapisy z Studio z `count` > 2 zmienią zawartość (przed premierą dopuszczalne).
- **Sprawdzenie:** `check.py`, `fullbalance.py`, `tests/plot_layout.luau`, Tester: chili przed 4. minutą.

### 9. Mniej minut bez niczego do kupienia: limit poziomów 5 → 6 (S, liczby) ✓ zrobione 16.12 (Szybkie, 1decf7c, ceny dostrojone inaczej niż ×1,12, wynik w docs/BALANS.md)
- **Co:** `levels.per` 5 → **6**, ceny zakupów 10–24 ×1,12 (żeby rebirth nie skrócił się za bardzo).
- **Liczby z modelu (3 ziarna):** minuty bez żadnego zakupu i poziomu w 1. przejściu: spokojny 4,0 → **2,3**, zwykły 16,7 → **14,3**, klikający 1,7 → 0,7. Rebirth: spokojny 40,2 → 38,9 min, zwykły 52,0 → 51,7, klikający 32,3 → 31,9 (cele dalej spełnione). Samo `per = 7` bez zmiany cen skraca spokojnego do 33,6 min (za szybko).
- **Sprawdzenie:** `fullbalance.py --set purchases.levels.per=6 --set purchases.10.price=…` (pełne ziarna), `tests/levels*.luau`, `Quests/Pace` i `balance.py` w `check.py`.

### 10. Rebirth jako święto i „turbo start” (M) ✓ zrobione 15.12 (Rebirth, docs/REBIRTH.md)
- **Co:** 6–8 s sekwencja zamiast samego banera: potwory z działki maszerują do Głodomora, fabryka zapada się w fontannę cukierków (pula `Fx`, najwyżej 40 części, telefon 20), duża liczba „Dochód ×1,27 na zawsze” i licznik rebirth nad szyldem. Panel Przepisów otwiera się sam z jednym podświetlonym „Polecane” (np. szybszy start), resztę dziecko może zignorować. Po 1., 3., 5. rebirth jednozdaniowy podpis „Nowy wygląd fabryki!” przy zmianie wyglądu.
- **Pliki:** `src/client/Fx` (`rebirth`), `src/client/Juice`, `src/client/RecipeUi`, teksty `Locales`. Serwer bez zmian.
- **Sprawdzenie:** arkusz klatek 0,5 / 2 / 4 / 6 s na PC i telefonie, brak błysku całego ekranu (jasność kadru nie skacze o więcej niż 30%), perf w czasie sekwencji < 1,5 ms.

### 11. Prezenty za czas gry z jawną zawartością (M) — ZROBIONE (Prezenty, 15.12; opis w docs/PREZENTY.md, minuty sumowane w dniu UTC w zapisie, więc zmiana serwera nie daje drugiej paczki)
- **Co:** w jednej sesji paczka na działce po **3, 8, 15, 25 i 40 min** gry. Zawartość stała i podpisana przed otwarciem: 30 s dochodu, potem 60 s, „Szał od razu”, ozdoba (kolor taśmy, czapka pomocnika), na końcu 3 min dochodu. Licznik pokazuje prawdziwy czas do następnej paczki. Bez losowania, bez związku ze sklepem.
- **Pliki:** nowe `src/shared/Features/Playtime.luau` (czysta logika, czas liczy serwer), obsługa w `src/server` przez Guard (`ClaimPlaytime`), model jak `Surprises` (budżet w `fullbalance.py`, razem ≤ 5% monet przejścia), klient w `src/client/Surprises` lub `QuestUi`.
- **Sprawdzenie:** test Lune (zegar, odbiór raz, zmiana serwera nie daje drugiej paczki), test nadużyć, `fullbalance.py`.

### 12. Karmienie Głodomora razem (M–L) [zrobione: Głodomór, docs/GLODOMOR.md]
- **Co:** Głodomór dalej napełnia się ze sprzedaży, ale ostatnie 20% brzucha napełniają gracze: wokół niego pojawia się „Nakarm mnie!”, każde dotknięcie Głodomora z bliska (≤ 12 studów) dolewa trochę. Przy pełnym brzuchu beknięcie i deszcz cukierków **na placu** do łapania (wypłata z budżetu `partyShare` niespodzianek, każdy łapie swoje), potem 2× jak dziś. Podpis „Najlepsi karmiciele: …” bez nagród za miejsce. Gdy na serwerze jest jeden gracz, klikanie samemu też wystarcza.
- **Pliki:** `src/shared/Features/Gobbler.luau`, `src/server` (żądanie `Feed` przez Guard, limit jak `Tap`), `src/server/Surprises`, `src/client/WorldFx`, `Clicks` (dotknięcie Głodomora).
- **Sprawdzenie:** test Lune (dwóch graczy, limit dotknięć, piniatowy podział), Tester na dwóch klientach Studio, perf deszczu na telefonie ≤ 60 części naraz.

### 13. Chwalenie się bez zawstydzania (S–M) — ZROBIONE (Prezenty, 15.12; opis w docs/PREZENTY.md, bez kadru z dwójką graczy)
- **Co:** nad głową postaci mała tabliczka „★ 3 · 18/24” (rebirth i postęp fabryki) i odznaka pełnego albumu. Krótkie ogłoszenie w strefie `event` dla wszystkich na serwerze przy rzadkich chwilach: pierwsza Galaktyka, rebirth, pełny album („Ola ma Galaktyczną maszynę!”), najwyżej 1 na 20 s. Nigdy o zakupach za Robuxy.
- **Pliki:** `src/server/Social`, `src/client/Social`, `Locales`.
- **Sprawdzenie:** zrzut z dwoma graczami, tabliczka czytelna z 20 studów i nie zasłania płytek na telefonie.

### 14. Zabawki w fabryce w środku przejścia (L) ✓ zrobione 16.12 (Zabawki, docs/ZABAWKI.md: zjeżdżalnia 13, pomocnicy 15, ogródek 18, dźwignia turbo 19, dzwon 22)
- **Co:** od 13. zakupu część bramek dostaje rzecz do ruszania, żeby co ok. 3–5 min było coś nowego do zrobienia, nie tylko mnożnik: piętro (13) ze zjeżdżalnią prosto na stos, potwory-pomocnicy (15) noszą cukierki i dają się przytulić (taniec), ogród (18) z krzakami do zrywania dotknięciem, turbo taśmy (19) z wielką dźwignią na 10 s szybszej taśmy co 60 s, wieża zamku (22) z dzwonem, który odpala taniec wszystkich potworów na działce. Pieniądze tylko z istniejących budżetów (klikanie, niespodzianki), nie nowe źródło.
- **Pliki:** `src/client/FactoryArt` lub `src/server/FactoryArt`, `src/client/FactoryFx`, `Clicks` (zrywanie i dźwignia to rodzaje dotknięcia), `Purchases.json` bez zmian.
- **Sprawdzenie:** perf pełnej fabryki 6 działek, Tester: w minutach 13–39 co najmniej jedna nowa czynność co 5 min.

## 4. Kolejność pracy
1. Dziś w nocy: ★1–★5 (różne pliki: `Runtime`, `Orders`, `Purchases.json` jedna liczba, `Clicks`, `Missions`), potem jeden przebieg `fullbalance.py` dla wszystkich pięciu razem i runda Testera od pustego profilu.
2. Jutro: 6, 7, 9 (małe, dużo widać), potem 10 i 8.
3. Później: 11, 13, 12, 14.

Po każdym kroku Tester mierzy to samo: czas do Okienka, do limonki i chili, czas do taśmy, najdłuższą przerwę bez zakupu w 10 min, liczbę elementów HUD na pierwszym zrzucie i ocenę 1–5.

## Źródła (porównanie z innymi grami)
- [Roblox: Optimizing discovery so great games reach millions of players (VI 2026)](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox)
- [GameAnalytics: Roblox report](https://www.gameanalytics.com/cn/reports/2025-roblox-report)
- [Roblox Creator Docs: game design](https://create.roblox.com/docs/en-us/production/game-design)
- [Best Roblox Tycoon Games 2026 (lootbar)](https://www.lootbar.com/blog/en/the-best-roblox-tycoon-games-of-2026.html), [Pocket Gamer: best tycoon games](https://www.pocketgamer.com/roblox/best-tycoon-games)
