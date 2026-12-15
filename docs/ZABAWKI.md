# Zabawki w fabryce (Zabawki, 15.12)

Punkt 14 z docs/GRYWALNOSC.md: po 13. minucie dochodziły już tylko bramki z liczbą. Teraz co kilka zakupów na działce pojawia się rzecz do ruszenia: do dotknięcia, przejechania albo odpalenia. Każda zabawka odblokowuje się razem z zakupem, który już jest w `Purchases.json` (po `id`, więc zmiana kolejności zakupów jej nie psuje), i znika przy rebirth razem z nim.

Przy odblokowaniu: krótki baner „Nowa zabawka: …” z podpowiedzią, co zrobić, i podskakująca strzałka nad zabawką przez 20 s. Bez błysków, bez losowania, bez związku ze sklepem.

## Lista

Czasy: spokojny aktywny z GRYWALNOSC.md (13. zakup ok. 13 min, rebirth ok. 39 min) / boty-dzieci z `tests/kids/timeline.csv` (klikacz i ulepszacz, średnia z 10 ziaren).

| # | Zabawka | Zakup (nr) | Kiedy | Co robi dziecko | Nagroda | Praca | Części (działka gracza / sąsiad) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | **Zjeżdżalnia z piętra** | Piętro `upper_floor` (13) | ok. 13 min / 17–20 min | Wskakuje na trampolinę przy stosie, leci łukiem na dach piętra i zjeżdża krętą rynną prosto na stos. Pętla 3 s, można w kółko. | tylko zabawa | M | 28 / 12 |
| 2 | **Pomocnicy do przytulenia** | Pomocnicy `helper_monsters` (15) | ok. 17 min / 22–23 min | Podchodzi do pomocnika albo go dotyka: pomocnik podskakuje, serduszka, pisk, potwory w kolejce wiwatują. | tylko zabawa | S | 0 / 0 (pule `Fx`) |
| 3 | **Słodki ogródek** | Ogród `candy_garden` (18) | ok. 24 min / 30 min | Dotyka krzaczka z cukierkami (albo przez niego przebiega): cukierki lecą do portfela, krzaczek odrasta na oczach przez 90 s. | serwer: 0,5 s dochodu za krzaczek (5 krzaczków) | M | 21 / 6 |
| 4 | **Dźwignia turbo** | Turbo taśmy `turbo_belts` (19) | ok. 26 min / 32 min | Pociąga wielką dźwignię przed taśmą: 10 s turbo (taśma pędzi, maszyny pracują szybciej), wskaźnik napełnia się z powrotem przez 75 s. | serwer: 1,5 s dochodu za pociągnięcie | S–M | 6 / 6 |
| 5 | **Dzwon na wieży** | Wieża zamku `castle_tower` (22) | ok. 33 min / 40 min | Dotyka dzwonu na wieży albo ciągnie za sznur: dzwon się kołysze, dzwoni, wszystkie potwory na działce tańczą. | tylko zabawa | S | 6 / 6 |

Odstępy między nowościami u spokojnego: 13 → 17 → 24 → 26 → 33 min (najdłuższa przerwa 7 min, wcześniej 26 minut bez żadnej nowej czynności). Między 13. a 39. minutą dochodzi 5 nowych czynności.

## Pieniądze

Serwer liczy wszystko, klient tylko prosi. Jedno nowe żądanie `Toy(rodzaj, numer)` (`"garden"`, 1–5 albo `"lever"`, 1), w `src/server/Toys` przez `Guard` (limit częstości) i sprawdzenie: typy, czy gracz ma ten zakup, czy stoi przy swojej działce w zasięgu zabawki, czy krzaczek dojrzał / dźwignia się napełniła. Kwota to sekundy dochodu (`Income`) z `src/shared/Toys/Config.luau`, jak przy klikaniu i niespodziankach. Test nadużyć: `tests/abuse_toys.luau`.

Budżet przy idealnej grze (dziecko zrywa każdy krzaczek i ciągnie dźwignię natychmiast, gdy się da):
- ogródek: 5 × 0,5 s / 90 s = **2,8% dochodu**, od ok. 24. minuty,
- dźwignia: 1,5 s / 75 s = **2,0% dochodu**, od ok. 26. minuty,
- razem najwyżej **4,8%** dochodu przez ostatnie ok. 14 minut przejścia, czyli ok. 2% całego pierwszego przejścia. Prawdziwe dziecko złapie najwyżej połowę.

Sprawdzenie w `tools/fullbalance.py` (model nie zna zabawek, a plik ma cudze niezatwierdzone zmiany, więc go nie ruszam): przebieg z dodatkowymi +3% dochodu przez całą grę (`--set surprises.share=0.23 --set surprises.maxGap=35.5`, ostrzej niż zabawki, które działają tylko pod koniec). Wynik niżej.

## Wydajność

Części są budowane u klienta (każdy klient buduje zabawki wszystkich działek, żeby było widać, jak kolega zjeżdża), nieruchome, bez kolizji, bez cieni. Własna działka ma pełną wersję, sąsiednie uproszczoną (bez barierek i cukierków). Ruch (huśtanie dzwonu, dźwignia, odrastanie) tylko na własnej działce i tylko w chwili zabawy. Pełna fabryka: 61 części u siebie i 30 na każdej sąsiedniej działce, razem 211 przy 6 pełnych działkach (części fabryk: ok. 2658). Pomiar `python tools/perf.py` przed i po niżej.

## Pliki
- `src/shared/Toys/Config.luau` (miejsca w układzie działki, czasy, nagrody), `Logic.luau` (czyste zasady: tor zjeżdżalni, dojrzewanie, kwoty), `Text.luau` (9 języków).
- `src/server/Toys/init.luau` (żądanie `Toy`, Guard), `Service.luau` (zasady serwera bez typów Robloxa, testowane w Lune).
- `src/client/Toys/*` (budowa, dotyk, efekty; wpięcie jedną linią w `init.client.luau`).
- Testy: `tests/toys_logic.luau`, `tests/toys_service.luau`, `tests/abuse_toys.luau`.

## Stan
Uzupełniane po każdej zabawce.

### 1. Zjeżdżalnia (działa)
- W Studio (PC): wejście na trampolinę → łuk na pokład piętra w 1,05 s → zjazd 1,9 s → lądowanie na stosie. Zapis pozycji co 0,25 s (układ działki): start (27,5; 3,2; 15,5), szczyt łuku y 21,9, pokład (15,3; 18,9; −10,8), dół (21,0; 3,2; 9,9), postać siedzi przez cały przejazd. Zrzut z przejazdu: `.agenci/zrzuty/zabawki/slide_ride_pc.png`.
- Wydajność (`tools/perf.py`, 6 pełnych fabryk, poziom 2 jak telefon): części zabawek 88 (28 u siebie, 12 na każdej sąsiedniej działce), skrypt `Toys` 0,08 ms na klatkę, wywołania rysowania w widoku działki 194 → 204. Wyniki `.agenci/Wydajnosc/toys_before_l2.json`, `toys_after_l2.json`.

### 3. Słodki ogródek (działa)
- W Studio (PC, prawdziwe zakupy do 19. przez płytki): przebiegnięcie przez 5 krzaczków po kolei, każdy wypłacił dokładnie 0,5 s dochodu (dochód 141 966/s → +70 983 na krzaczek, w pozostałych krzaczkach widać jeszcze dochód z taśmy za 0,8 s). Zerwane krzaczki mają małe cukierki, które rosną z powrotem przez 90 s. Zrzut: `.agenci/zrzuty/zabawki/garden_pc.png`.
- Serwer: `tests/abuse_toys.luau` (22 rodzaje złych pakietów, cudza i daleka pozycja, NaN, zakup niekupiony i kupiony z płytki naprzód, brak dochodu, bot 1000 pakietów/s przez 10 min): bot zarabia 0,6% dochodu, idealne dziecko 4,9%.

### 2. Pomocnicy do przytulenia (działa, sprawdzone tylko liczbowo)
- W Studio (PC, zakupy do 22.): podejście do pomocnika odpala przytulenie bez błędów w konsoli; serduszka, pierścień i wiwat potworów są z pul `Fx`/`Juice`, więc 0 nowych części. Na zrzucie `.agenci/zrzuty/zabawki/all_pc.png` widać napis „Przytul mnie!” nad pomocnikiem; samej chwili przytulenia nie sfotografowałem.

### 4. Dźwignia turbo (działa)
- W Studio (PC, zakupy do 22.): wejście w dźwignię wypłaciło jedną wypłatę (dochód 1 248 670/s, oczekiwane 1,5 s = 1 873 004, w pomiarze +3 204 918 razem z sekundą dochodu z taśmy), gałka przestała świecić (rozładowana), drugie wejście od razu: +0. Turbo przez 10 s to `FactoryFx.fever` (taśma pędzi jak w Szale), nie wyłącza trwającego Cukrowego Szału. Napis „Pociągnij dźwignię!” na `all_pc.png`.

### 5. Dzwon na wieży (działa)
- W Studio (PC, zakupy do 22.): wejście w sznur rozhuśtało dzwon do 28,3° (gaśnie w 3 s), dźwięk i wiwat potworów na działce; 6 części. Dzwonić można co 4 s.

### Całość
- Wydajność wszystkich pięciu zabawek na 6 pełnych działkach, poziom 2 (telefon), `tools/perf.py zabawki toys_all_l2 6 level2`: skrypt `Toys` 0,03 ms na klatkę, wywołania rysowania w widoku działki 206 (przed zabawkami 194 w innym pomiarze; pomiary różnią się o kilkanaście procent), skrypty klienta razem 2,64 ms. Wynik `.agenci/Wydajnosc/toys_all_l2.json`.
- Telefon (Galaxy A06 w symulatorze): zrzut `.agenci/zrzuty/zabawki/all_tel.png` pokazał, że pięć napisów naraz (przyspieszone zakupy) zasłania ekran. Poprawione: napis ma rozmiar częściowo w studach, częściowo w pikselach, i zawsze jest tylko jeden (najnowsza zabawka). Po poprawce na telefonie nie oglądane (kamera zrzutu w symulatorze nie dała się ustawić na ogródek).
- Pieniądze: `fullbalance.py` nie zna zabawek. Przebieg z +3% dochodu przez całą grę (ostrzej niż zabawki): aktywny klikający 30,7 → 30,4 min, spokojny 36,2 → 35,4, zwykły 49,6 → 48,6; inne cele bez zmian. Jedyny BŁĄD w obu przebiegach („zwykły stoi w miejscu 210 s > 150”) był już przed zabawkami, przy cudzych niezatwierdzonych zmianach w katalogu roboczym.
