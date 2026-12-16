# Wymiana między graczami

Wymiana działa tylko między graczami na tym samym serwerze. Wymienia się wyłącznie Cukrowe Gwiazdki oraz przedmioty z `tradeable = true` w [konfiguracji Gwiazdek](../src/shared/Stars/Config.luau), przez API Gwiazdek (`get/add/take/items/give/remove`). Monet, pupili, przepisów ani niczego kupionego za Robuxy wymienić się nie da. Nie ma losowania, skrzynek ani czatu w oknie wymiany (czat Robloxa działa obok, z filtrem).

## Jak zacząć

- **Obok gracza:** gdy inny gracz stoi w promieniu 20 studów (`requestRadius`), na dole ekranu pojawia się przycisk „Wymień się: nick”. Dotknięcie lub kliknięcie postaci innego gracza wybiera właśnie ją (gdy w pobliżu stoi kilka osób).
- **Komenda czatu:** `/wymiana nick` albo `/trade nick` (nazwa gracza lub nazwa wyświetlana, dokładnie). Przy TextChatService serwer rejestruje prawdziwą komendę `TextChatCommand`; to miejsce używa na razie starego czatu (`ChatVersion = LegacyChatService`, sprawdzone w Studio 16.12), więc te same dwie komendy serwer rozpoznaje też jako zwykłe linie czatu (`Player.Chatted`). Komenda działa z daleka, ale przyjęcie zaproszenia wymaga odległości co najwyżej 60 studów.
- Drugi gracz widzi kartę zaproszenia z przyciskami Przyjmij / Nie, dziękuję i paskiem czasu. Zaproszenie wygasa po 20 s (`inviteSeconds`).

Limity próśb liczy serwer: jedna prośba na 5 s od jednego gracza (`requestCooldown`) i najwyżej 3 do tej samej osoby w ciągu minuty (`pairLimit`/`pairWindow`). Ponowienie prośby do tej samej osoby nie odnawia zaproszenia. Przełącznik „Prośby o wymianę: wł./wył.” jest w panelu Opcji (wiersz ustawień jak Muzyka i Efekty, przez `SetSetting`), na karcie zaproszenia i w oknie wymiany; wybór zapisuje się w profilu (`p.settings.tradeRequests`, domyślnie włączone), a okno wymiany przy otwarciu dopytuje serwer o bieżącą wartość (`sync`). Po wyłączeniu serwer odrzuca nowe prośby i zamyka czekające zaproszenie.

## Okno wymiany

Dwie kolumny: moja oferta i druga oferta. Przy każdej jest znaczek gotowości: zielony „✔ Gotowe!” albo szary „Wybiera…”. Kafelki przedmiotów są duże (88 px na komputerze, 68 px na telefonie; `tilePc`/`tilePhone` w konfiguracji) i pokazują obrazek przedmiotu (to samo emoji, które pokazuje Gwiazdkowy sklep, bo ozdoby nie mają osobnych modeli do podglądu; gdy konfiguracja da `icon`, kafelek używa obrazka), nazwę w języku gracza z `Shared.Stars.Text` oraz plakietkę „×2” przy więcej niż jednej sztuce. Pusta moja kolumna podpowiada „Dotknij rzeczy na dole, żeby ją dać ⬇”, pusta druga „Na razie pusto”. Pod kolumnami jest mój plecak w jednym przewijanym rzędzie: dotknięcie kafelka dodaje jedną sztukę do mojej oferty, dotknięcie kafelka w ofercie zabiera jedną z powrotem. Gwiazdki zmienia się dużymi przyciskami „−” i „+” z liczbą „⭐ n” na środku; przytrzymanie powtarza kroki coraz większe (1, potem 5, potem 10; odstępy `holdDelay`/`holdStep`, nie szybciej niż limit zdalnego zdarzenia). Gdy gracz nie ma ani Gwiazdek, ani rzeczy, w miejscu plecaka stoi podpowiedź „Zdobądź gwiazdki, karmiąc Głodomora!”. Wszystkie przyciski mają co najmniej 44 px. Po udanej wymianie okno znika z konfetti, banerem Juice i dźwiękiem przez Fx (bez błysków ekranu); po anulowaniu komunikat mówi wprost, co się stało (drugi gracz anulował, odszedł za daleko, zniknął itd.).

Przycisk „Gotowe” działa u obu osobno. **Każda zmiana oferty zdejmuje „Gotowe” u obu graczy.** Gdy oboje są gotowi i przynajmniej jedna oferta nie jest pusta (jednostronny prezent jest dozwolony), zaczyna się widoczne u obu odliczanie 3 s (`countdownSeconds`). W trakcie odliczania: zmiana oferty albo zdjęcie „Gotowe” wraca do etapu ofert, przycisk Anuluj zamyka wymianę. Okno samo zamyka się po 180 s (`sessionSeconds`).

Wymianę anuluje też serwer, gdy: któryś gracz wyjdzie z gry, zginie, odejdzie dalej niż 60 studów (`tradeRadius`), zrobi rebirth albo zmieni świat (znacznik `rebirths/world` z profilu jest porównywany co 0,25 s). Powód zamknięcia pokazuje się obu graczom krótkim komunikatem.

## Bezpieczeństwo

Stan wymiany (zaproszenia, oferty, gotowość, odliczanie) trzyma tylko serwer w [Service.luau](../src/server/Trade/Service.luau). Klient wysyła jedno zdalne zdarzenie `Trade` z akcją (`request/respond/offer/ready/cancel/setRequests/sync`), każde przez Guard (przerwa 0,2 s) i dokładną walidację liczby oraz typów argumentów w `Service.handle`.

- Kwoty muszą być liczbami całkowitymi, skończonymi (nie NaN, nie nieskończoność), w zakresie z konfiguracji: Gwiazdki 0–100000, przedmioty 1–999, co najwyżej 8 rodzajów. Serwer za każdym razem porównuje ofertę z bieżącym stanem portfela (Gwiazdki), nigdy z liczbą od klienta. Id przedmiotu musi istnieć w konfiguracji i mieć `tradeable = true`; `Stars.remove` dodatkowo samo odmawia przedmiotów przypisanych do konta.
- Nie da się wymienić z samym sobą, prowadzić dwóch wymian naraz (gracz w wymianie jest „zajęty”), przyjąć wygasłego zaproszenia ani zmienić oferty tak, żeby przeszła pod cudzym „Gotowe”.
- Gwiazdki z wymiany trafiają do portfela z powodem `"trade"`, który nie jest powodem zarobkowym, więc wymiana nie podnosi rankingu karmicieli (`starsEarned`).

### Zamiana: wszystko naraz albo nic

Po odliczaniu serwer jeszcze raz sprawdza obie oferty wobec aktualnych portfeli. Potem:

1. Generuje identyfikator wymiany (GUID) i sprawdza, czy nie ma go już w dzienniku żadnego z profili (`p.tradeLog`, co najwyżej 30 ostatnich wpisów).
2. Zabiera oferty z obu portfeli, a potem dodaje każdemu ofertę drugiego. Każdy krok dopisuje czynność odwrotną do listy wycofania; gdy którykolwiek krok się nie powiedzie, lista wykonuje się od końca i portfele wracają do stanu sprzed wymiany.
3. Dopisuje identyfikator do dzienników obu profili i żąda trwałego zapisu obu sesji (`Session.save(..., durable)`, podane z Runtime). Gdy któryś zapis się nie powiedzie, wycofuje zamianę w pamięci i próbuje zapisać oba profile jeszcze raz; gracze widzą komunikat o błędzie zapisu i nic nie zmienia właściciela. Identyfikator zostaje w dziennikach, więc ta sama wymiana nigdy nie wykona się drugi raz.
4. Dopiero po dwóch udanych zapisach wysyła obu graczom potwierdzenie.

Uczciwie: dwóch osobnych kluczy DataStore nie da się zapisać naprawdę atomowo. Gdyby serwer padł dokładnie między zapisem pierwszego a drugiego profilu, jeden profil mógłby mieć już nowy stan, a drugi stary. Dziennik z identyfikatorem wymiany w obu profilach pozwala taką parę odnaleźć i ręcznie uzgodnić; w pamięci jednego serwera zamiana jest zawsze cała albo żadna, a awaria przed zapisami cofa oba profile do ostatniego zapisu, czyli też spójnie.

Gdy modułów Gwiazdek brakuje, adapter w [init.luau](../src/server/Trade/init.luau) woła je przez `pcall(require)`: odczyty dają pusty portfel, zapisy odmawiają, a gra działa dalej bez wymiany przedmiotów.

## Pliki i testy

- `src/shared/Trade/Config.luau` — wszystkie liczby (promienie, czasy, limity, maksima).
- `src/shared/Trade/Logic.luau` — czyste reguły oferty i limitu próśb, `src/shared/Trade/Text.luau` — teksty w 9 językach (wybór przez `Language`; nazwy przedmiotów czyta klient z `Shared.Stars.Text` Gwiazdek, w ostateczności pokazuje samo id).
- `src/server/Trade/Service.luau` — maszyna stanów i zamiana; `src/server/Trade/init.luau` — remot, Guard, komendy czatu, adapter Gwiazdek, dziennik.
- `src/client/Trade/init.luau` — przycisk przy graczu, karta zaproszenia, okno wymiany. Pętla kliencka działa 4 razy na sekundę i tylko szuka najbliższego gracza oraz przesuwa pasek zaproszenia; kafelki budują się wyłącznie przy zmianie stanu od serwera.
- Testy Lune: `tests/trade_logic.luau` (oferty, limity, kompletność tekstów), `tests/trade_service.luau` (pełny przebieg na atrapie portfela Gwiazdek, wycofanie po błędzie zapisu), `tests/abuse_trade.luau` (sfałszowane żądania: NaN, ułamki, ujemne, nieznane i niewymienne przedmioty, wymiana z sobą, dwie wymiany, spam „Gotowe”, zalew próśb, powtórzony identyfikator wymiany).

Umowa sieciowa jest dopisana w [LACZNIK.md](LACZNIK.md).
