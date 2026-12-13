# Świat 2: Lodowa Kraina (na po premierze, niewpięte)

## W jednym zdaniu
Wchodzisz do wielkiej zamrażarki na placu i po drugiej stronie prowadzisz nową fabrykę, w której toczysz kule śniegu, karmisz nimi piec i lepisz z nich bałwany.

## Wejście
- Otwiera się po **5. nowej recepturze** w pierwszym świecie (ok. 2 godziny aktywnej gry). Do tego czasu zamrażarka stoi oblodzona i pokazuje „2/5”, więc dziecko wie, na co czeka.
- Wchodzi się pieszo w otwarte drzwi. Wraca się drugimi drzwiami: to piekarnik. Przejście działa w obie strony, ile razy się chce, za darmo.
- Ten sam serwer i ten sam numer działki, więc znajomi są dalej razem. Fabryka, w której Cię nie ma, pracuje na 25%, najwyżej przez 2 godziny (jak dochód pod nieobecność).
- Nowa waluta: **śnieżne monety**. Zaczynasz od zera, liczby są znów małe i czytelne, a bogactwo z pierwszego świata nie psuje zabawy.

## Nowa czynność: toczenie kuli
1. Przed fabryką leży zaspa. Wchodzisz na nią i przed Tobą pojawia się mała kulka.
2. Idziesz, kula rośnie. Im większa, tym lepiej. Żadnych przycisków.
3. Wtaczasz ją w **Piecucha**, gadający piec przy taśmie. Piecuch ją połyka, chucha parą i wypluwa śnieżne monety (duża kula = 10 s dochodu).
4. Każda oddana kula dokłada się też do **bałwana** obok. Gdy jest gotowy, ożywa, kłania się i zostaje przy fabryce.
Śnieg odrasta w ok. 25 s. Kto nie chce toczyć, i tak przejdzie świat, tylko wolniej.

Bałwanów jest 20, każdy inny i zawsze w tej samej, jawnej kolejności: od Marchewy, przez Do Góry Nogami, Roztapialskiego, Zimnego Kaktusa i Hrabiego Zimnulę, po „Wcale Nie Yeti” i Złotego. Każdy daje +1% dochodu w Lodowej Krainie.

## Smaki i reakcje
| Maszyna | Reakcja potwora |
| --- | --- |
| Śnieżny Rożek | mrozi mu mózg: oczy w zez, zęby szczękają |
| Gorące Kakao | z błogą miną rozpływa się w kałużę i wyskakuje z powrotem |
| Pieprzna Śnieżynka | kicha tak mocno, że odjeżdża do tyłu |
| Śliski Sopel | nogi mu się rozjeżdżają, kręci się na brzuchu jak krążek |
| Pingwinia Guma | drepcze na boki jak pingwin i pada na brzuch |
| Karmelowa Kula | zwija się i robi fikołki |
| Lizak Zorza | tańczy i mieni się kolorami |
| Trufla Yeti | rośnie, puszy się, ryczy… i wychodzi ciche „pii” |

## 24 zakupy
Śnieżny Rożek, Okienko Igloo, Puszek Śniegowy, Gorące Kakao, Lodowe Ściany, Pieprzna Śnieżynka, Gwiazdkowa Sypaczka, Okienko Sanki, Śliski Sopel, Dach z Czapą Śniegu, Kakaowa Kąpiel, Pingwinia Guma, Ciepła Chatka, Pakowarka w Czapki, Karmelowa Kula, Oszronione Sosny, Pomocnicy Yeti, Lizak Zorza, Taśma na Łyżwach, Wieża Śnieżnej Kuli, Trufla Yeti, Pałacowe Okienko, Łuk Zorzy, Parowy Gejzer.

## Powiązania
- **Rebirth**: liczony **osobno** w każdym świecie. Zimowa receptura nie zmienia fabryki, cen ani premii pierwszego świata i odwrotnie.
- **Limit rebirth**: też **osobny**. Każdy świat ma własny `rebirthCap` (tu i tam 16, +27% dochodu, ceny ×1,2). 16 receptur w pierwszym świecie nie zużywa limitu zimowego. Po limicie licznik rośnie dalej i daje przepisy, a ceny i dochód stoją.
- **Złote Przepisy**: jedyna rzecz liczona **wspólnie**: należą się za sumę receptur z obu światów (razem z mistrzostwem), bez limitu 16. Dochodzą 3 ulepszenia kuli. W pierwszym przejściu premie ze świata 1 (przepisy, album, towarzysze) są **zamarznięte** i odmarzają po pierwszej zimowej recepturze, żeby nikt nie przeskoczył nowości.
- **Album**: 2 nowe strony, 12 zimowych potworów, każda pełna strona +3% w obu światach.
- **Towarzysze**: 4 nowi (5 zakupów tutaj, 1. i 3. zimowa receptura, 6 bałwanów), po +1%.
- **Głodomór**: oba światy karmią ten sam brzuch. Na środku krainy stoi Wielki Bałwan, który rośnie razem z nim, a deszcz cukierków pada wszędzie.

## Uczciwość
Całość za darmo, zero losowań za pieniądze, nowych przepustek ani odliczań. Bez nowych płatnych rzeczy w tym projekcie.

## Liczby (`python tools/worlds_sim.py`, model, nie prawdziwa gra)
Ceny: `src/shared/Worlds/Ice/Purchases.json` (układ jak w świecie 1), reszta: `World.json` obok.
„Nowość” to coś zdobytego pierwszy raz: zakup, potwór, bałwan, zwierzak, wygląd albo przepis. Po każdej liczymy najwyżej 15 minut, więc samo czekanie nie podbija wyniku. Powtórki fabryki się nie liczą.

| | aktywny | zwykły |
| --- | --- | --- |
| Zamrażarka otwiera się po | 1,9 h | 2,4 h |
| Nowości w Lodowej Krainie | **3,7 h** (72 rzeczy) | **5,9 h** |
| Najdłużej bez żadnej nowości | 15 min | 45 min |
| Pierwsze przejście | 28 min | 36 min |
| Kolejne przejścia | 12–18 min | 20–36 min |
| Najdłużej bez zakupu w pierwszym przejściu | 2:34 | 3:38 |
| Świat 1 tą samą miarą | 7,7 h | 8,3 h |

- Liczone na balansie z 13.12 (rebirth +27%, limit 16, towarzysz +1%, strona albumu +3%, bez paczek monet). Te liczby symulacja czyta z plików gry.
- Bez żadnych premii (bez kul, napiwków i deszczu) pierwsze przejście trwa 48 min, a najdłuższe czekanie 3:50.
- Razem z pierwszym światem wychodzi ok. **11 h** nowości u aktywnego i **14 h** u zwykłego gracza. To nie jest jeszcze 30 h.
- Do 30 h trzeba świata 1 i **7 takich światów** (aktywny) albo **4** (zwykły). Samymi światami to drogo: jeden to ok. 60 nowych modeli.
- Najtańsze godziny dają kolekcje z własną czynnością. Zakupy kończą się po pół godzinie, a od drugiej godziny nowości to głównie bałwany. Świat 3 warto zacząć od takiej kolekcji.
- Nowe strony i zwierzaki działają też w świecie 1 (razem najwyżej +6% i +4%), więc przed wpięciem trzeba jeszcze raz puścić `tools/fullbalance.py`.
- Miara dla świata 1 jest łagodniejsza niż wcześniejsze „ok. 5 h”, bo liczy też rzadkie ostatnie poziomy przepisów.

## Wygląd i koszt
Wszystko z części Robloksa, bez siatek, tekstur i cudzych zasobów. `tests/worlds_art.luau` pilnuje limitów.

| Części | Lodowa Kraina | Świat 1 |
| --- | --- | --- |
| Pełna fabryka (24 zakupy, taśma, najwyższy wygląd) | 434 | 443 |
| Sceneria (buduje ją klient) | 691 | 1475 |
| Pełny serwer: 6 fabryk, bałwany, kule, sceneria | **3879** | **4133** |

- To liczba części, nie pomiar klatek. Na telefonie nikt tego jeszcze nie sprawdził.
- Na komputerze w Studio klient buduje wyspę w 16–23 ms, a serwer sześć pełnych fabryk w 70–90 ms.
- Warunek: klient chowa scenerię świata, w którym go nie ma. Fabryki obu światów stoją na serwerze, więc po wpięciu gra zajmie więcej pamięci niż dziś. Pustych działek nie buduj, dopóki ktoś do nich nie wejdzie.

## Teksty i dźwięki (niewpięte)
**Tłumaczeń nie sprawdził rodzimy użytkownik** (pisał je model, bez korekty), a **dźwięków nikt nie słyszał**: przypisania do czynności wynikają z nazw zasobów. W Studio (jedno wejście, 2026-12-13) wszystkie 14 dźwięków się wczytało (`IsReady`, długości od 0,04 s do 10,6 s; `react_snowcone` to ledwie 0,04 s kliknięcia, więc dwie warstwy w cue). Poza tym sprawdziłem tylko test `tests/worlds_text.luau` (klucze, miejsca na liczby, długości), na ekranie telefonu niczego nie widziałem.

- `src/shared/Worlds/Ice/Texts/<kod>.luau` (en, pl, es, pt, fr, de, tr, id, it), po 94 klucze, dostęp `Texts.get(język, klucz)` i `Texts.translator(język)`. Istniejące `Locales` i `Locale.luau` bez zmian: wpięcie doda ten moduł obok i da mu ten sam język co `Language.luau`.
- Klucze: `p_<id zakupu>` (24), `f_<id smaku>` (8), `s_<id bałwana>` (20), `m_<id potwora>` (12, z `Monsters.json`), `pg1`-`pg2`, `r_`/`ri_<id receptury>` (nazwa i opis) oraz 22 teksty interfejsu (zamrażarka, kula, Piecuch, bałwany, nieobecność).
- Liczby nie leżą w tekstach, tylko `%s` (test zabrania cyfr i znaku `%`): `lockedInfo` dostaje 5 i liczbę receptur, `ovenPays` `snow.paySeconds`, `away` „25%” z `away.fraction`, opis receptury „15%” z `shown` i `unit`. Wartości liczy kod z `World.json`.
- Polskie i angielskie nazwy zakupów, smaków, bałwanów, receptur i potworów są dokładnie te z plików danych, test wykrywa rozjazd (zmiana imienia potwora w `Monsters.json` wymaga poprawki tłumaczeń).
- Długości: tłumaczenie najwyżej 1,5× angielskiego (lub +11 znaków), nazwy do 28, zdania do 90 znaków. To tylko liczba znaków, nie szerokość przycisku. Dla `tr` i `pl` trzeba czcionki BuilderSansBold (`docs/JEZYKI.md`).
- Najmniej pewne: `tr.coins` (para), `id.m_owlet` „Pungguk”, `de.m_tuskie` „Walli”, `es.s_yeti` „No Soy Yeti”, `fr.s_count`, wszystkie wymyślone imiona potworów (nie ma ich w żadnym słowniku).
- `Worlds/Ice/Sounds.luau`: 14 dźwięków tylko z konta Roblox (źródła i licencja w `ASSETS.md`), toczenie kuli i wiatr (pętle), gotowy bałwan, drzwi zamrażarki (otwarcie i zamknięcie), cichy pisk na „pii” i po jednym głównym dźwięku na każdą z 8 reakcji. Kształt jak w `SoundCatalog`: wpięcie to dopisanie `Sounds.sounds` i `Sounds.cues` do katalogu `Fx`, a czasy warstw reakcji są ustawione pod `Reactions.cues`. Pętla toczenia przyspiesza z wielkością kuli od `Sounds.roll.slow` do `fast`.

## Wpięcie (po premierze)
Nic z `src/*/Worlds` nie jest dziś wczytywane przez grę. Kolejność ma znaczenie.

### 1. Zapis
- Dochodzi jedno pole: `p.worlds = { at, candyLeft, ice = { version, coins, pile, count, rebirths, seen, snowmen, balls, left } }`. Stare pola bez zmian.
- `Profile.valid`: dopisz `and Progress.valid(C2, W, p.worlds)`. Brak pola jest poprawny, więc stary zapis działa dalej. Uszkodzone pole odrzuca cały zapis, tak jak przy monetach, żeby nic go nie nadpisało.
- `Profile.prepare`: dopisz `p.worlds = p.worlds or Progress.new()`.
- **Najpierw przepisy, potem drzwi.** `Recipes.load` zeruje rozdane poziomy, gdy trafi na nieznany przepis. Trzy zimowe przepisy muszą więc trafić do `Recipes/Config` co najmniej jedną wersję przed otwarciem zamrażarki. Inaczej po cofnięciu wersji gracz straci ulepszenia. Do otwarcia ukryj je w oknie przepisów.
- `Recipes.sync` i `Recipes.load` dostają `Progress.recipeRuns(p)` zamiast `p.rebirths` (miejsca: `Upgrades.luau`).

### 2. Serwer
- Start: `Plots.start()` i `Door.build(…, "freezer")` na placu. **Miejsce zamrażarki nie jest wybrane**: znajdź wolne 12×16 studów i sprawdź je `GetPartBoundsInBox`.
- Wejście w `Threshold`: postać żyje, stoi przy drzwiach (liczy serwer), minęła 1 s od ostatniego przejścia, a `Progress.travel` zwrócił `true`. On sprawdza 5 receptur i płaci za nieobecność tylko raz. Dopiero potem przenieś postać, ustaw `player.World` i zapisz.
- Klient **nigdy** nie wysyła wielkości kuli ani monet. Serwer co 0,1 s bierze pozycję postaci względem jej działki i woła `Snow.step`. Skok dalszy niż pozwala prędkość biegu nie liczy się do kuli. Wynik > 0 idzie do `Progress.feed`.
- Kula, zakupy, stos i rebirth działają tylko dla właściciela działki i tylko w świecie z `p.worlds.at`. Dziś `Actions` i `Runtime` mierzą odległość do `e.plot`, więc muszą dostać działkę bieżącego świata.
- Ekonomia bez nowego kodu: `Economy.*` działa na `p.worlds.ice` z `Worlds/Ice/Purchases.json`. Dochód liczy `Progress.rate` i to ona pilnuje zamrożonych premii.
- Zamówienia: w krainie losuj z 8 nowych smaków i z `Progress.visitors`, a obsłużonego potwora zapisz przez `Progress.serve`.
- Dochód pod nieobecność w grze licz tylko dla świata z `at`, żeby nie zapłacić dwa razy.
- Przepustki, deszcz i znajomi mnożą dochód w obu światach. Niczego nowego nie sprzedajemy.

### 3. Atrybuty i sieć
- Gracz: `World` („candy”/„ice”), `Snowball` (0–1). Działka lodowa: `Owner`, `Theme`, `Snowmen`, `Balls` (dwa ostatnie ustawia `Plots.restore`).
- `Snapshot` dostaje pole `worlds` (monety, zakupy, bałwany, `seen`). Nowych zdarzeń od klienta nie trzeba.

### 4. Klient
1. Zmiana `player.World`: ściemnij ekran, schowaj `workspace.World`, potem `Island.build`, `Sky.enter`, `Yard.attach` i rozjaśnij. Powrót odwrotnie: każda z tych rzeczy oddaje funkcję sprzątającą.
2. `FactoryFx/Line.luau`: dopisz nowe nazwy maszyn i bramek. Miejsca i nazwy części są te same.
3. `CandyArt`: dołącz `Candy.bases`, `fits` i `aliases`. `Monsters`: dołącz `Reactions.play` i `needs`, a czasy z `World.json` do `Flavors`. Pyłki i dźwięki z `Reactions.cues` trzeba podpiąć osobno.
4. Przy 5. recepturze schowaj u gracza część `Ice` w zamrażarce, wcześniej pokaż „2/5”.
5. Pasek monet, album, zwierzaki i tablica zakupów czytają dane świata z `World`. Teksty gotowe w 9 językach (sekcja „Teksty i dźwięki”).

### 5. Czego brakuje i co sprawdzić
- Nie ma: modeli 12 nowych potworów i 4 towarzyszy (są nazwy i zasady), wpięcia dźwięków (są w `Sounds.luau`), ukłonu gotowego bałwana i samouczka kuli.
- Puść `tools/fullbalance.py` z premiami obu światów i `tools/worlds_sim.py`.
- W Studio: wejście i powrót, wyjście z gry w krainie, zapis sprzed aktualizacji, dwóch graczy, śmierć w drzwiach, cofnięcie wersji.
- Na prawdziwym telefonie: klatki i pamięć z sześcioma fabrykami.

## Potwory i towarzysze (Potwory2, niewpięte)
- Gotowe w kodzie: 12 potworów i 4 towarzyszy. Nazwy (pl/en), strony, kolory i zwierzaki: `src/shared/Worlds/Ice/Monsters.json`. Sylwetki, ciała i dodatki zwierzaków: `src/client/Worlds/Ice/Creatures.luau` (format jak `Monsters/Shapes` i `Pets/Extras`). 22–24 części na potwora. `tests/worlds_monsters.luau` buduje je prawdziwym modułem Monsters (podpiętym w pamięci) i sprawdza budżet, smaki i zwierzaki.
- Obejrzane tylko w renderze z Lune (`.agenci/Potwory2/sheet.png`), nie w Studio. Najsłabsze: Rękawiczek (lis), Piruet (tutu jak talerz), Kosmatek (kudły jak płetwy).
- Wpięcie to trzy linie: `Creatures.register(speciesById)` w `Monsters/init`, `Creatures.extras(build)` w `Pets/Extras` i cztery wpisy w `PetConfig` (id, `extra`: fish, cocoa, earmuffs, lantern; skale i cele jak w World.json). `World.json` ma stare `extra` zwierzaków i kolory potworów: źródłem prawdy jest `Monsters.json`.
- Następny krok: zrzut ze Studio (`.agenci/Potwory2/stage.luau`), poprawki trzech słabych.
