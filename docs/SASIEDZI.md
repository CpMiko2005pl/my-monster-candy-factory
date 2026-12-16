# Sąsiedzi: sześć fabryk jak jedno miasteczko

Właściciel lubi, że na jednej sesji jest kilka osób i fabryk. Ten moduł sprawia, że widać to z daleka i łatwo się odwiedza. Umowa sieciowa: `docs/LACZNIK.md` (sekcja Sąsiedzi). Liczby: `src/shared/Neighbors/Config.luau`. Testy: `tests/neighbors_logic.luau`, `tests/abuse_neighbors.luau`. Zrzuty prób: `.agenci/zrzuty/sasiedzi/`.

## Co już było i co doszło
- Brag pokazuje mały tag nad głową gracza („★ rebirthy · zakupy/24”, zasięg 60 studów) i rzadkie ogłoszenia. To zostaje bez zmian.
- Plot rysuje przy bramie tabliczkę z samym nickiem (SurfaceGui, widać tylko z bliska), a Social ma przy działce licznik ♥ i serce raz dziennie przy tabliczce (`Like`), bez monet.
- Doszła **duża tabliczka nad każdą zajętą fabryką** (klient, `Neighbors/Plates`): duży DisplayName, a pod nim małe pastylki, każda z ikoną i słowem w języku gracza (`Logic.platePills`): „🔄 Receptura 2” (rebirthy, słowo `recipe` z `Neighbors/Text`, 9 języków), „🏭 12/24” (rozmiar fabryki, zawsze), „⭐ 5”, „♥ 3”. Zero nie dostaje pastylki (poza rozmiarem fabryki), więc świeża fabryka pokazuje nick i jedną pastylkę zamiast rzędu zer, a gwiazdka jest tylko jedna (⭐ waluty). Billboard 320×94 px na wysokości 19 studów, zasięg 320 studów, czyli całe miasteczko. Czyta istniejące atrybuty, serwer niczego nie dopisuje.

## Odwiedziny
Przycisk „Sąsiedzi” w HUD (lewa krawędź, połowa wysokości, 132×48 px) odsłania się jak reszta HUD: weteran przy wczytaniu od razu, świeża fabryka po 120 s wizyty (`Logic.unlocked`, progi jak w `docs/ODSLONA.md`). Panel 330 px szerokości: wiersz na każdą cudzą zajętą fabrykę (nick, „Odwiedź” 98×44, „♥” 52×44), na dole „Wróć do siebie”. Po udanej wizycie przy lewej krawędzi dochodzą dwie pastylki: „Wróć do siebie” i „♥” dla odwiedzanej fabryki.
Serwer (`Neighbors/Service`, Guard `visitGap`/`homeGap` 2 s) sprawdza pakiet, sesję, życie postaci i to, że cel jest cudzą zajętą działką, po czym sam stawia postać pod bramą celu (to samo miejsce, co spawn: lokalnie −2, 6, 31) i zeruje prędkość. Klient dostaje potwierdzenie `visited`/`home` i dopiero wtedy pokazuje pastylki powrotu.

## Serduszko z odwiedzin
Osobna ścieżka od codziennego serca przy tabliczce Social, ten sam zapisany licznik:
- raz na 10 minut na parę (dający, właściciel), Guard 1 s, **z każdego miejsca na serwerze**: ♥ na liście sąsiadów działa także z własnej fabryki, bo warunek miejsca uczyłby dziecko tylko tego, że przycisk czasem nic nie robi. Jedynymi bramkami są limit na parę, Guard, sesja i żywa postać (pozycja NaN dalej odrzucana);
- licznik dopisuje `Social.visitHeart` (ten sam `social.total`, tabliczka `FactoryHearts` i atrybut `Likes`, bez dziennej listy głosujących i bez rankingu);
- właściciel dostaje 10 s własnego dochodu (serwer liczy z atrybutu `Income`, sufit portfela jak w Toys) i widzi baner „%s lubi Twoją fabrykę!”, dający widzi „Serduszko wysłane!”;
- zapisane serce Social przy tabliczce (raz dziennie, bez bonusu) działa jak dawniej; obie ścieżki sumują się w jednym liczniku.

Uwaga do balansu: przy pięciu sąsiadach klikających co 10 minut bonus to najwyżej ok. 8% dochodu właściciela. Liczby są w `Config` (`heartBonusSeconds`, `heartCooldown`), gdyby model miał je doliczyć.

## Wolne działki i fajerwerki
- Wolna działka: nad bramą tablica „Wolne miejsce – zaproś znajomego!” (9 języków) i trzy kolorowe balony przy wejściu (tylko klient, znikają, gdy ktoś zajmie działkę). Zapraszanie dalej robi Social/Invite przy własnej tabliczce.
- Gdy u kogoś zaczyna się Cukrowy Szał (atrybut `FeverUntil`) albo kupuje nową maszynę (wzrost `count` przez zakup `kind=machine`), serwer wysyła do wszystkich `celebrate` z numerem działki, najwyżej raz na 10 s na fabrykę. Klient robi z puli 28 dużych kształtów cukierków (kule, płaskie krążki i kostki po 2,6 studa, `Config.fireworkSize`) cichy fajerwerk wysoko nad tą fabryką (29 studów, powolny obrót, opadanie i znikanie bez błysków, mniej kształtów przy niższej jakości Quality: 14 / 9 / 4). Pierwsze spojrzenie na gracza to baza: wejście bogatego gracza niczego nie odpala.

## Wydajność i bezpieczeństwo
Klatka: tabliczki odświeżają się tylko na sygnały atrybutów; pętla fajerwerków działa wyłącznie, gdy lecą kulki; części na stałe: 2 kotwice i 6 balonów na działkę (klient) plus pula 28 kulek. Każde żądanie przechodzi Guard i walidację w `Service` (typy, liczba argumentów, właściciel, odległość, limity), a `tests/abuse_neighbors.luau` atakuje je jak zhakowany klient: złe pakiety, puste i własne działki, serce z daleka, zalew, martwa postać, brak sesji, spam fajerwerków.

## Sprawdzone / niesprawdzone (16.12)
- Studio, 1 klient: tabliczka nad własną fabryką z ⭐ 0 i ♥ 0, tablice wolnych działek po polsku, odmowa wizyty na pustą działkę bez ruchu postaci, przycisk po ok. 2 minutach, fajerwerk po sztucznym Szale, konsola bez błędów modułu. Zrzuty: `.agenci/zrzuty/sasiedzi/pc_town.png`, `pc_panel.png`, `pc_firework.png`.
- Studio, telefon Galaxy A06 (800×360): przycisk odsłonił się sam po czasie, prawdziwe kliknięcie myszą otworzyło panel („Na razie jesteś tu sam.”, „Wróć do siebie” 310×48), panel nie zasłania joysticka ani przycisku skoku. Zrzuty: `.agenci/zrzuty/sasiedzi/phone_town.png`, `phone_panel.png`. Po tej próbie pastylki przesunąłem niżej (na 360 px wolny pas lewej krawędzi to ok. 130–255 px; przycisk listy i „Wróć” dzielą górne miejsce, w czasie odwiedzin widać „Wróć” i „♥”) — tej pozycji nie fotografowałem ponownie, wynika z wymiarów zmierzonych na zrzucie.
- Szczęśliwa ścieżka wizyty i serca między dwoma graczami: tylko testy Lune na prawdziwym `Service` (w Studio grałem sam). Do sprawdzenia przez Testera/Gracza na dwóch klientach.

## Tura 2 (16.12): pastylki, większe fajerwerki, serce z każdego miejsca
- Tabliczka pokazuje teraz duży nick i pastylki ze słowami zamiast „★0 · 0/24 · ⭐0 · ♥0” (wyżej). W Studio (1 klient, atrybuty dwóch sąsiednich działek podstawione po stronie klienta tylko na potrzeby kadru) widać trzy tabliczki naraz z różnymi pastylkami: `.agenci/zrzuty/sasiedzi/pc_town2.png`. Świeża fabryka bez podstawiania ma jedną pastylkę „🏭 0/24”: `.agenci/zrzuty/sasiedzi/pc_firework2.png`.
- Fajerwerk po sztucznym Szale: duże świecące kształty cukierków wysoko nad tabliczką, bez błysku (`pc_firework2.png`). Limit 1 na 10 s na fabrykę i liczby Quality bez zmian; na telefonie serii nie złapałem w kadrze (telefon złapał tylko tabliczki i baner Szału), więc wielkość na telefonie wynika z tych samych liczb w `Config`, nie ze zdjęcia.
- Telefon (symulator iPhone XR 896×414 przez `.agenci/koord/phone.luau` w trybie Edit): pastylki HUD po poprawce pozycji i tabliczki z pastylkami-liczbami w `.agenci/zrzuty/sasiedzi/phone_town2.png`. Słabo: pastylka „♥ Sąsiedzi” przy lewej krawędzi zachodzi na przyciski pupila i gwiazdek (widać tylko „…siedzi”) — to kolizja mapy HUD z nowszym przyciskiem Gwiazdek, zgłaszam Ekranowi na tablicy, sam pozycji nie ruszałem, bo niżej zaczyna się joystick.
- Serce z listy z własnej fabryki: pokryte `tests/abuse_neighbors.luau` (serce z daleka działa raz na parę, powtórki w 10 min nie płacą); na żywo między dwoma graczami dalej niesprawdzone (w Studio grałem sam).
