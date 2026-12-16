# Cukrowe Gwiazdki

## Jak zdobywać i wydawać
Gdy brzuch Głodomora się zapełni, każdy pomocnik z aktywną sesją dostaje 5 ⭐. Liczy się choć jedno przyjęte dotknięcie. Pierwszy złapany w tym deszczu cukierek daje pomocnikowi jeszcze 1 ⭐, także przy pustym budżecie monet. Złapanie złotego smakosza daje 1 ⭐. Kupno deszczu nie uruchamia nagród za karmienie.

Na placu przy zachodnim brzegu stoi budka. Po pierwszej gwiazdce dochodzi przycisk obok Pupili. Sklep pokazuje cały katalog i stałe ceny. Zakup automatycznie włącza efekt. Drugiej sztuki posiadanej rzeczy nie można kupić, kopie ozdób można dostać przez wymianę. Po oddaniu ostatniej sztuki efekt znika, a zakup znów jest dostępny.

| Id | ⭐ | Efekt | Wymiana |
| --- | ---: | --- | --- |
| mint | 4 | Miętowe krawędzie taśmy | tak |
| scoop | 8 | Dotknięcie napełnia brzuch o 4 s zamiast 3 s, solo 30 dotknięć zamiast 40 | nie |
| berry | 10 | Jagodowe krawędzie taśmy, z miętą naprzemiennie | tak |
| magnet | 14 | Zasięg łapania cukierków większy o 4 study | nie |
| bow | 18 | Kokarda pupila i znak przy taśmie | tak |
| lamp | 22 | Dwie latarnie na końcu taśmy | tak |
| turbo | 30 | Balon, złoty smakosz i meteor mogą dać do 1 s dochodu więcej, w granicach wspólnego limitu niespodzianek | nie |
| crown | 40 | Korona pupila i znak przy taśmie | tak |

Kokardę i koronę na ruchomym pupilu widzi właściciel. Znaki tych ozdób, latarnie i skórki na fabryce widzą też sąsiedzi. Ozdoby są lokalne i nie mają kolizji. Odświeżanie reaguje na zmiany atrybutów, modelu taśmy i pupila, bez pętli na każdą klatkę.

## Dane i ranking
- `src/server/Profile.luau` przygotowuje saldo `stars`, sumę zdobytych `starsEarned` i słownik liczności `items`. Brak pól oznacza zera i pusty słownik. Rebirth zachowuje wszystkie trzy pola. Walidacja odrzuca m.in. nieznane identyfikatory, niecałkowite kwoty i duplikaty ulepszeń.
- `src/server/Stars/init.luau` wystawia get/add/take i items/give/remove. Tylko powody feed, catch i gourmet zwiększają wynik. Wymiana używa trade. items zwraca kopię. `Stars/Shop.luau` sprawdza StarBuy(id) przez Guard co 0,4 s, aktywną sesję, właściciela, życie, odległość od środka wyspy do 184 studów, saldo i katalog. To sklep dostępny z HUD na całej wyspie.
- `src/server/Feed` oraz `Surprises` przyznają nagrody. `Social/Rankings` pokazuje sumę w kolumnie ⭐ i wysyła rekord do CandyFeeders_v1 z kluczem UserId. W Studio zapis wyłączony. `src/client/Social/Boards.luau` pokazuje pięć pozycji, do odczytu globalnego używa wyników serwera.
- `src/shared/Stars/Config.luau` zawiera stawki i ceny, `Text.luau` teksty w dziewięciu językach. `src/client/Stars` odpowiada za sklep, budkę i ozdoby. Start w Runtime i App/Extras.

## Tempo i testy
- Ceny z 16.12 (Balans3, `docs/BALANS.md`, Akcja 2): razem 146 ⭐ zamiast 96. Model: aktywny 11 ⭐ w 10 min, pierwsza rzecz (mint) po 7,2 min, cały sklep po ok. 118 min (zwykły 167 min), ulepszenia z gwiazdek skracają pierwszy rebirth o ok. 0% (cel najwyżej 10%). Boty `kids.py` kupują od najtańszej rzeczy i mają pierwszą rzecz po 7–10 min.
- `python tools/fullbalance.py` przy pięciu ziarnach i 15 przejściach modeluje zakupy kolejno scoop, magnet i turbo. Aktywny gracz zdobywa średnio 11 ⭐ w pierwszych 10 min, karmi co 8,4 min. Pierwszy rebirth zajmuje 31,0 min wobec 31,1 bez ulepszeń. Łączny czas 15 przejść krótszy o 0,31%. Wszystkie cele spełnione. Model przybliża udział smakoszy jako 1/3 niespodzianek indywidualnych, zakłada stałą skuteczność łapania. Turbo nie podnosi limitu budżetu, który model już wykorzystuje.
- `python tools/kids.py` gra na modułach serwera, po 10 ziaren i 45 min na styl. Mediany zdobytych i wydanych ⭐ wyniosły odpowiednio 50 i 34 u klikacza, 43,5 i 34 u ulepszacza, 49 i 34 u zbieracza, 32,5 i 16 u roztargnionego, 39,5 i 34 u malucha. Bot po karmieniu łapie jeden cukierek. To symulacje.
- `tests/stars.luau`, `tests/stars_text.luau`, `tests/abuse_stars.luau` obejmują profil, API, rebirth, języki, błędne żądania, odległość, spam, dwóch pomocników i jednorazowe nagrody.

## Próby Studio
Na PC i w symulatorze Galaxy A06 użyłem tymczasowego skryptu `tools/e2e/luau/hook.luau` z testowymi 65 ⭐ i ozdobami. Po kliknięciu miętowej taśmy saldo spadło do 61 ⭐. Na PC wynik na tablicy i w leaderstats pozostał równy 65. W osobnej próbie kliknięcie budki otworzyło sklep przy zerowym saldzie. Zrzuty lokalne w `.agenci/Gwiazdki/` to `pc3shop.png`, `pc3factory.png`, `pc3plaza.png`, `phone4ashop.png`. Po zrzutach zmieniłem odświeżanie cen i położenie przycisku na niskim ekranie, aby omijał przyciski Sąsiadów.

Nie sprawdzałem zapisów produkcyjnych, dwóch klientów jednocześnie, wyglądu nakryć na ruchomym pupilu ani rzeczywistego telefonu. W Studio nie czekałem na naturalny cykl deszczu, przyznawanie nagród pokrywają testy Lune.

## Koszt interfejsu
Panel korzysta z rozmiaru widocznego HUD. Po pierwszej gwiazdce przygotowuje po dwie karty na klatkę i używa ich ponownie. W próbie po ostatniej zmianie na Galaxy A06 (obszar 705 × 280 px po odjęciu wcięć) kliknięcie otworzyło sklep i zakup przeszedł. Maksymalny zmierzony fragment budowania panelu to 1,00 ms. Przy 36 zmianach salda mediana odświeżenia wyniosła 0,047 ms, 95. percentyl 0,074 ms, maksimum 0,111 ms. Pomiar os.clock w testowej kopii w Studio obejmuje kod rysowania panelu, bez renderowania GPU, reszty gry i zmian modeli. Log lokalny `.agenci/Gwiazdki/phoneperf4.log`.
