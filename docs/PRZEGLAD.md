# Przegląd kodu serwera

Stan: tura 1 na commicie e95756c, tura 2 (na końcu pliku) na 88aedef. Przejrzane czytaniem ścieżek: Session, Profile, Economy, Guard, Net/Requests, Runtime, Orders, Production, Commerce, Store (Receipts, Passes, Marketplace), Social, Analytics, LiveConfig, Features, Holiday/Calendar, Codes/Redeem oraz miejsca w kliencie, które wysyłają żądania. Testy pokazujące błąd: `.agenci/przeglad/*.luau` (`lune run`, uruchamiane z katalogu głównego repo). Nie sprawdzano w Studio ani na prawdziwym DataStore.

Nic z listy nie pozwala klientowi zdobyć monet ani zdublować zakupu. Kwoty, ceny, gatunki i smaki liczy serwer, każde żądanie przechodzi przez Guard i Requests.

## Ważne

**P1. Wejście w trakcie trzymania blokady kończy się wyrzuceniem bez ponowienia**
- `src/server/Session.luau:91-110` (`load`): gdy poprzednia sesja jeszcze trzyma blokadę (wolny końcowy zapis, skok między serwerami, awaria serwera do 180 s), transakcja zwraca `rejected` i `transact` nie ponawia, bo ponawia tylko błędy. `Runtime.luau:286-290` robi z tego `Kick("Could not load…")`.
- Test: `.agenci/przeglad/session_rejoin.luau` (1 wywołanie DataStore, 0 pauz, odmowa po 3 s).
- Waga: ważne. Właściciel: Serwer. Propozycja: przy blokadzie cudzej i niewygasłej ponawiaj `load` co 2-3 s do ok. 20 s i dopiero wtedy wyrzucaj.

**P2. Nieudany zapis wyceny (żądanie `Quote`) zamyka sesję i gubi postęp**
- `src/server/Store/Receipts.luau:51-54` (`commit`: po nieudanym `save` ustawia `closed`), wołane z `quote` (`:104-109`), a to z `Runtime.luau:376-377` -> `Commerce.quote`. Gracz otwiera sklep, serwer zapisuje cały profil tylko po to, by podnieść minimalną wycenę. Jedna czkawka DataStore: `tickFactory` wyrzuca gracza, końcowy zapis jest pomijany (`leave` zapisuje tylko `active`), tracimy do ok. 55 s gry, a blokada trwa 180 s, więc powrót kończy się P1.
- Test: `.agenci/przeglad/quote_closes_session.luau`.
- Waga: ważne. Właściciel: Sklep (`Store/Receipts.luau`), Serwer (`Commerce.luau`). Propozycja: wycenę trzymaj w pamięci i zapisuj ją z autozapisem, a zamykanie sesji zostaw tylko dla zakupu, przy którym zapis mógł się udać po cichu.

**P3. Siódmy gracz jest wyrzucany, jeśli Studio ma więcej niż 6 miejsc**
- `Runtime.luau:241`: `Kick("All factories are occupied.")`, `Settings.plots = 6`. Nigdzie (README, PREMIERA.md, TASKS) nie ma wpisu, że `MaxPlayers` miejsca ma być 6.
- Waga: ważne (ustawienie właściciela, łatwo zapomnieć przy publikacji). Właściciel: koordynator (`docs/PREMIERA.md`). Propozycja: dopisz do listy publikacji „MaxPlayers = 6”.

## Drobne

**P4. Przepustka `auto` odświeża atrybut 10 razy na sekundę**
- `Runtime.luau:143-145`: co 0,1 s `collect` + `SetAttribute("Coins")` przy każdym przyroście stosu (replikacja na klienta, sygnał analityki). Propozycja (Serwer): zbieraj co ok. 1 s.

**P5. Paragon przychodzący w trakcie wczytywania wraca jako „jeszcze nie”**
- `Commerce.luau:88` (`find` wymaga `e.model`) -> `Receipts.ready` -> `NotProcessedYet`. Kiedy Roblox ponowi, zależy od platformy (nie sprawdzano). Propozycja (Sklep): w `ready` poczekaj do ok. 10 s na gracza w stanie `loading`.

**P6. Żądania w trakcie zapisu są po cichu gubione**
- `Runtime.progress` (`:448-460`) wymaga `active`. Autozapis (co 55 s) i zakup trwają ułamek sekundy do kilku sekund; `Rebirth`, `ClaimGift`, `ServeGourmet`, `SetSetting` w tym oknie znikają bez odpowiedzi. Klient `SetSetting` już zastosował lokalnie, serwer nie, więc ustawienie rozjeżdża się z zapisem. Propozycja (Serwer): wyślij `Snapshot` także przy odrzuceniu `SetSetting`.

## Sprawdzone i w porządku
- Paragony: id w profilu przed zwolnieniem z archiwum, jedna wypłata na `PurchaseId`, moneta dopiero po zapisie, delta monet odporna na zmiany w trakcie zapisu. Kolejność wywołań `LogEconomyEvent` zgodna z dokumentacją Roblox (amount, endingBalance).
- Rebirth w trakcie zapisu jest odrzucany (stan `saving`), nie zeruje paragonów, wycen ani kredytów deszczu. Czas: `time()` tylko serwerowy (zamówienia, deszcz), `os.time()` w zapisie, prezencie, polubieniach, kalendarzu; do klienta idzie `GetServerTimeNow()`.
- Id gatunków: tekst w zapisie i albumie, numer listy w `GourmetOrder` i `Notice`; kolejność listy zgadza się z bitami albumu (strona, miejsce).
- Zakazy: okna zakupu tylko po kliknięciu (`Interface.luau:25-40`), brak płatnych losowań i fałszywych odliczań, kod nie wysyła niczego poza stałymi słowami i liczbami do analityki. W śledzonych plikach brak haseł, kluczy i danych osobowych; autor commitów używa adresu `noreply` GitHuba.
- Wycieki: Guard i Net czyszczone przy wyjściu, połączenia gracza rozłączane w `leave`, kolejka analityki ma limit 300, ranking 120 zadań.

## Tura 2 (commit 88aedef): naprawy i nowe ścieżki

Brak błędów blokujących premierę. Wszystkie testy `tests/*.luau` przechodzą.

**Naprawy potwierdzone** testem `.agenci/przeglad/fixes_confirm.luau` (4d5db00):
- P1 naprawione: `Session.load` ponawia co 2 s do 10 razy (`Settings.rejoinAttempts/rejoinDelay`), wejście udaje się, gdy stara sesja zwolni blokadę w trakcie (po 3 pauzach), a przy niezwolnionej blokadzie poddaje się po 20 s, bez pętli bez końca.
- P2 naprawione: nieudany zapis wyceny zostawia sesję `active` (końcowy zapis działa), a zamknięcie zostaje tylko przy utraconej blokadzie lub zapisie zakupu (`Receipts.luau:54-61`).
- P4 naprawione: przepustka `auto` zbiera co `autoInterval` = 1 s. P6 naprawione dla `SetSetting` (w trakcie zapisu wraca `Snapshot`); `Rebirth`, `ClaimGift`, `ServeGourmet` nadal są po cichu pomijane w czasie zapisu (drobne).
- P3 (MaxPlayers = 6) i P5 (paragon w trakcie wczytywania) bez zmian.

**Nowe żądania** (`Net/Requests.luau`, `Net/Actions.luau`): `ClaimQuest` (id 1..3), `RedeemCode` (tekst do 24 B), `BuyRecipe` (tekst do 24 B, id sprawdza `Recipes.buy`), `ChoosePet` (`Pets.request`), `RefundRecipes`, `ClaimHoliday`, `SetSetting` z `Locales.isSupported`. Każde przechodzi Guard (limit częstości), `Requests.valid` (typ i liczba argumentów), `Runtime.progress` (sesja aktywna), właściciela działki i odległość od działki. Żadne nie przyjmuje od klienta kwoty, ceny ani dochodu. `ClaimQuest` i `RedeemCode` nie wymagają pada, bo nie dotyczą świata. Zadania liczy tylko serwer (`Goals.record` z miejsc, które sam wywołuje), kody mają blokadę po 5 pomyłkach (300 s) zapisaną w profilu, święta i prezent wypłacają raz na dzień z zapisu.

**Pola zapisu**: `coins pile count rebirths` (Economy), `album gift offline settings pets holiday` (Profile), `receipts archived rainCredits quotes` (Store), `social` (Social), `recipes` (Upgrades), `quests codes` (Goals), `trackBest` (Plac). Nie ma dwóch modułów piszących to samo pole; `count` zapisują Economy i `Upgrades.rebirth`, w tej kolejności. Przy wczytaniu `Profile.valid` i `Social.valid` odrzucają zły zapis, a `recipes`, `quests`, `codes` po cichu wracają do stanu początkowego (nie blokują gry).

**Mnożniki dochodu, nic nie liczy się dwa razy.** Łańcuch w `Production.rate`: stawka z `Economy.rate` (maszyny x ulepszenia x (1 + 0,5 x rebirthy)) x `incomeMult` receptur (belt x staż) x album (strony) x towarzysze (0,02 za każdego) x przepustki (double x vip) x znajomi, w deszczu x2 (`live.income` tylko przeskalowuje stałą z ConfigService, nie mnoży drugi raz). Napiwek smakosza, paczki monet, nagrody zadań i kodów liczą od gotowej `e.rate`, więc mnożniki wchodzą raz; osobne są tylko `tipMult`, `priceMult`, `orderMult`, `fillMult`, `rainSecondsAdd` i `offline*Add`, które nie wchodzą do stawki. Dochód offline pomija znajomych i deszcz, a `Profile.enter` przelicza go jeszcze raz tylko ułamkiem i limitem z receptur (nie nakłada drugi raz tego samego). Do decyzji właściciela (nie błąd): strona albumu daje x1,05 i odblokowuje towarzysza z +2 %, czyli jedna nagroda działa dwoma kanałami.

**Nowe znaleziska (drobne)**
- **P7. Szybki start + zwrot receptur.** `Upgrades.rebirth` (`Upgrades.luau:~30`) ustawia `p.count = startCount` (do 9 darmowych zakupów), a `RefundRecipes` raz na dobę oddaje wszystkie punkty bez cofania `count`. Gracz kupuje „Szybki start”, robi rebirth, zwraca receptury i kupuje zarobek lub zniżkę na tym samym przejściu: raz na dobę ma obie premie. Właściciel: Serwer. Propozycja: zwrot dozwolony tylko przy `p.count == 0` albo cofnij `count` do 0 przy zwrocie „start”.
- **P8. `maxUsed = 200` w kodach nie blokuje gry** (poprawka do tury 1): `Profile.valid` nie sprawdza `codes`, a `Redeem.load` przy złym stanie zaczyna od pustego. Skutek jest odwrotny: po 201 użytych kodach lub uszkodzeniu stan wraca do pustego i kody można zrealizować ponownie, a sam `Goals.claim` odpowiada `locked`. Przy obecnych trzech kodach nieosiągalne. Właściciel: Zadania/Serwer. Propozycja: `maxUsed` nie mniejsze niż liczba kodów w `List`, najlepiej sprawdzane testem.
- **P9. Zdarzenie `Quests` leci przy każdym zbiorze** (`Goals.record` -> `send`), przy `auto` raz na sekundę na gracza; mały koszt, do ograniczenia do zmian postępu.

## Tura 3 (Straż, 15.12): żądania z planu Akcja — Tap, Catch, LevelUp

Stan: kody po commitach 4985185 (Klikanie) i 327a754 (Poziomy z taśmą), testy 4cd0f5c i 6f44c54. Żadne z trzech żądań nie tworzy monet ani nie dubluje nagrody. Wszystko sprawdzone na prawdziwym serwerze w Lune (`tests/abuse_harness.luau`), nie w Studio.

**Sprawdzone i w porządku** (dla każdego z Tap, Catch i LevelUp): limit częstości przez Guard (zły pakiet też zużywa limit), zła liczba argumentów, także końcowe `nil`, NaN, `±math.huge`, `2^53`, liczby ujemne, ułamki, teksty i tabele zamiast liczb; cudza działka i cudze id (Catch), niekupiona rzecz i nieznane id (LevelUp); martwa postać; pozycja NaN, `1e6` i tuż poza promieniem łapania; podwójne zgłoszenie (Catch po pęknięciu, drugi MAX na limicie, 1000 Tap naraz); gracz w trakcie wczytywania i w trakcie końcowego zapisu (pożar w `Session.update` przez `onUpdate`) oraz po wyjściu. Serwer sam liczy kwoty: Tap z atrybutu `Income`, przez kubełek 10/s i bank dochodu; Catch z budżetu liczonego tylko z przyrostu stosu w `Production.step` (darmowa taśma zbiera stos po kroku, więc budżetu nie rusza); LevelUp ze wzoru w `Shared.Levels`, z limitem zależnym od liczby zakupów. `Production.step` wołane z `LevelUp` jest oparte o upływ czasu, więc spam nie przyśpiesza produkcji.

**Bot wobec najszybszego uczciwego gracza** (te same testy, liczby z wydruków):
|- Tap: bot 1000 żądań/s po 5 wobec gracza 4/s po 3, 180 s: 0,754 wobec 0,749 zwykłego dochodu (bot szybszy o ok. 0,7%).
|- Catch: bot 1000 prób na trafienie wobec 1: równe 2,911 monet/s, co do poziomu.
|- LevelUp: bot 1000 MAX na rzecz wobec 1: te same poziomy za te same monety (reszta portfela równa), bot jest tylko szybszy w klikaniu panelu.

**S1. Klikanie płaci średnio ok. 0,75 zwykłego dochodu** — przy `cap` 0,4 poza Szałem częste Szały (10 s przy `feverCap` 2) podnoszą średnią z 180 s do 0,749. To nie dziura (bot nie zarabia więcej), ale AKCJA.md mówi „najwyżej połowa zwykłego dochodu", więc liczba jest do decyzji właściciela modułu. Właściciel: Klikanie (`src/shared/Clicks/Config.luau`).

**S2. Żądania w trakcie autozapisu znikają po cichu (jak P6)** — przy stanie `saving` `Runtime.progress` daje `nil`, więc Tap i LevelUp z tego okna (ułamek sekundy co 55 s) po prostu przepadają. Bez utraty i bez dublowania monet; panel poziomów pokazuje stan z atrybutów `Lv_<id>`, więc sam się zgadza przy następnym odczycie. Drobne. Właściciel: Serwer/Klikanie, tylko gdyby gracze zgłaszali „nie działające" kliknięcia.

**S3. Wczesna wypłata piniaty przy wyjściu** — `Surprises.leave`: gracz, który choć raz trafił wspólną piniatę i wychodzi, dostaje od razu pełną wypłatę z własnego `partyBudget`, bez czekania na pęknięcie. Kwota jest ta sama, co przy pęknięciu (limit 5% własnej produkcji i 8 s dochodu), ponowne wejście zeruje budżet, więc nie da się tak farmić. Do potwierdzenia, że tak miało być. Właściciel: Niespodzianki.

**Uwagi bez zmian:** LevelUp działa z `requestRadius` 240, czyli praktycznie z całej mapy — celowe dla panelu „Ulepsz", bo wydaje tylko własne monety właściciela żywej, aktywnej sesji (Tap ma węższy `serveRadius` 48 od commita fb62557). Test `abuse_rebirth` przestał pasować do darmowej taśmy (sam zbierał brakującą monetę); poprawiony w 6f44c54. Test `store_receipts:194` nie znał wyłączonej przepustki `auto`; dopisana w tym samym kroku co ta tura.

**Nie sprawdzono:** Studio i prawdziwy DataStore (zgodnie z zadaniem), wspólna piniata trafiana przez dwóch graczy na żywo, zgodność przewidywanego kombo u klienta z serwerem przy utraconych pakietach Tap.
