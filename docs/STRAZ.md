# Straż — przegląd danych z 16.12

## Do poprawy przez autorów

- **Wysoka, Sąsiedzi.** Po przyznaniu serca `Service.remove` usuwa historię par dającego. Po ponownym wejściu na ten sam serwer dający może ponownie wypłacić właścicielowi 10 s dochodu przed upływem 600 s. Próba w Lune na prawdziwym Service z zegarem 0 i 2 s dała dwie wypłaty. W `tests/abuse_neighbors.luau` zmienić oczekiwanie po `remove(ania)` na odmowę i sprawdzić sukces po pełnym czasie. Usuwać wygasłe pary zamiast wszystkich par gracza. Moduł w pracy (a7950ef). Od tej wersji serce z daleka jest zamierzone.
- **Krytyczna, Wymiana i autor zapisu.** Przy utracie drugiej blokady po zapisie pierwszego klucza i jednoczesnej awarii zapisu cofającego nadal możliwy jest jednostronny zapis. To samo dotyczy przerwania procesu między zapisami. Sam identyfikator nie zawiera stron, kwot ani stanu operacji. Potrzebny trwały protokół uzgadniania niedokończonych transakcji przy logowaniu. Do tego czasu nie zakładać atomowości dwóch kluczy.

## Zakres kontroli

- `StarBuy`, `Trade`, `Visit`, `VisitHome` i `NeighborHeart` są rejestrowane przez moduły po `Net.start`. Ranking pobiera `StarsEarned`. Serwer nalicza go za karmienie, złapanie cukierka i złotego smakosza. Zwrot i wymiana nie podnoszą wyniku.
- Profil w teście Lune z ośmioma przedmiotami i 30 identyfikatorami po 64 znaki zajmuje 2534 bajty JSON. To pomiar przykładowego profilu, nie górna granica wszystkich pól. Identyfikator chroni przed powtórzeniem tylko w obrębie zachowanych wpisów. Klient nie wybiera identyfikatora.

## Wyniki i odtworzenie

- **Krytyczna, poprawiona w obrębie działającego serwera.** Kolejny krok odliczania mógł wykonać ponowną zamianę w trakcie zapisu. Teraz oba portfele pozostają zajęte, pierwsza odmowa pomija zapis nowej oferty drugiej strony, a wycofanie obejmuje też gracza, który już wychodzi. Testy `abuse_trade_save`, `abuse_trade_lease`, `abuse_trade` i `trade_service` obejmują zmianę znacznika świata, rebirth, anulowanie, ponowny identyfikator i dwie wymiany.
- **Średnia, poprawiona.** Odrzucone odległości NaN i nieznane źródła gwiazdek. Dziennik przechodzi kontrolę długości, ciągłości i tekstu przy odczycie. Niezapisane zmiany przedmiotów i dziennika nie przechodzą do kolejnej sesji w pamięci Studio. Stary profil bez tych pól wczytuje się poprawnie (`abuse_star_profile`).
- `abuse_star_prices` sprawdza każdą cenę, brak jednej gwiazdki i ponowną próbę zakupu. Studio z jednym klientem i testowym zasileniem z powodem `trade` potwierdziło zakup przez StarBuy. Log `StrazShopOK 0 1 0` oznacza saldo 0, jedną sztukę mint i wynik 0.
- Symulacja przerwania w Session.memory zaczyna od 20 i 20, przenosi 5, zapisuje tylko pierwszy profil i otwiera obie sesje pod nowymi tokenami po wygaśnięciu blokad. Wynik 15 i 20 zamiast 15 i 25. Dwa czerwone testy lokalne pozostają poza zestawem zgodnie z zasadami projektu w `.agenci/Straz/abuse_trade_interrupt.luau` i `.agenci/Straz/abuse_heart_rejoin.luau`. Bez próby na produkcyjnym DataStore i dwóch klientach.
