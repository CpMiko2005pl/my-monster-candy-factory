# Niespodzianki po próbach 15.12

Serwer wyznacza miejsce, czas, liczbę trafień i wypłatę. Wystarczy dobiec do celu i zostać przy nim. Klient wysyła kolejne trafienia co 0,46 s. Dotknięcie rysunku z daleka nie zbiera nagrody. Podpis pokazuje kierunek, gdy cel znika z ekranu.

## Ocena po obejrzeniu gry

| Zdarzenie | Trafienia solo | Ocena wyglądu i czytelności |
| --- | ---: | --- |
| Balon z prezentem | 1 | 4/5. Prezent wyraźnie wskazuje, dokąd biec. Z niektórych stron za balonem widać tablicę ceny. |
| Złoty smakosz | 1 | 4/5. Korona i język dobrze odróżniają go od klientów. Przy zmianie kierunku łatwiej go przechwycić niż gonić. |
| Meteoryt | 4 | 5/5. Różowy środek i posypka są czytelne także na małym ekranie. Trafienia liczą się po lądowaniu. |
| Piniata | 7 | 4/5. Uszy i pasy są widoczne na tle placu. Droga na plac zajmuje więcej czasu niż samo rozbijanie. |

Wcześniej kuliste części zmniejszały lukier i oczy do kropek. Owalne elementy mają teraz siatkę sferyczną. Na telefonie podpis jest nad sklepem, na komputerze nad modelem. Po zmianie wszystkie podpisy i liczniki na zdjęciach są widoczne.

## Czas i nagrody

- Od wejścia do kalendarza przy ustawieniu Ready do pierwszej widocznej wskazówki mijało 62,61 s. Zegar symulacji spóźniał się podczas startu. Po przejściu na GetServerTimeNow serwer rozpoczął zdarzenie po 60,04 s na obu urządzeniach. Klient potwierdził obecność modelu i widocznego podpisu po 60,14 s na obu ekranach. Pomiar obejmuje opóźnienie sieci i odczyt po jednej klatce.
- W grze na komputerze pierwszym zdarzeniem był meteoryt, wypłata 12 monet. W symulatorze telefonu był to balon, wypłata 8. Gdy do wspólnej piniaty zostało mniej niż 20 s, gracz widzi od 60. sekundy zapowiedź z odliczaniem. Uderzenia zaczynają się razem dla wszystkich.
- Osobna próba telefonu z ustaloną kolejnością i odstępami 30 s przed zmianą zegara dała kolejno 8, 10, 12, 8 i 16 monet za balon, smakosza, meteoryt, balon i piniatę. Razem 54 przy 370 monetach na stosie, czyli 14,6%. Serwer rezerwuje 15% przyrostu produkcji na zdarzenia działki i 5% na piniatę. Budżet zeruje się przy zmianie receptury.
- Testy Lune w `tests/surprises*.luau` i `tests/abuse_catch.luau` obejmują opóźniony zegar, terminy, odległość, cudzy i powtórzony Catch, limit po każdej wypłacie, grę solo i równy udział dwóch graczy o równej produkcji w piniacie.

## Dowody i ograniczenia

Lokalny arkusz `.agenci/zrzuty/niespodzianki/arkusz.jpg` łączy 10 sprawdzonych zdjęć. Pliki `pcFirst.png` i `telFirst.png` pokazują pierwsze zdarzenia kalendarza. Pozostałe kadry z przedrostkiem pc lub tel to podglądy wywołane z serwera w Studio, z kamerą podążającą za modelem. Na komputerze podglądy uruchomiono po pierwszym zdarzeniu, na telefonie przed nim.

Komputer miał widok 1450 × 764, Samsung Galaxy A06 w symulatorze 705 × 338. W obu końcowych logach gry były tylko wpisy pomiarowe. Studio zgłosiło przekroczenie czasu przy zatrzymywaniu symulacji telefonu. Kolejna próba potwierdziła domyślny profil, okno zwolniono.

Postać dobiegała przez Humanoid:MoveTo. Serwer przyjął trafienia wszystkich czterech rodzajów. Nie sprawdzono sterowania palcem na fizycznym telefonie ani wspólnej piniaty na dwóch klientach Studio.
