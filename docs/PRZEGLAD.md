# Przegląd kodu serwera

Stan: 2026-12-13, commit e95756c. Przejrzane czytaniem ścieżek: Session, Profile, Economy, Guard, Net/Requests, Runtime, Orders, Production, Commerce, Store (Receipts, Passes, Marketplace), Social, Analytics, LiveConfig, Features, Holiday/Calendar, Codes/Redeem oraz miejsca w kliencie, które wysyłają żądania. Testy pokazujące błąd: `.agenci/przeglad/*.luau` (`lune run`, uruchamiane z katalogu głównego repo). Nie sprawdzano w Studio ani na prawdziwym DataStore.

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

## Jeszcze do przeglądu (nie wpięte do Runtime w commicie e95756c)
Kody (`Codes/Redeem`), zadania, plac, towarzysze, kalendarz świąt (`Holiday/Calendar`, brak żądania w `Requests.valid`), przepisy. Do sprawdzenia po wpięciu: pola zapisu (`codes`, quests, recipes) obok `social`, `receipts`, `quotes`; limit `maxUsed = 200` w `Redeem.valid` zamyka grę graczowi, który zebrał więcej kodów.
