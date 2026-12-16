# Dwóch graczy naraz: jak to sprawdzić (16.12)

`tools/studio.py` prowadzi jednego klienta, więc rzeczy dla dwóch osób (wymiana, odwiedziny, serduszko, wspólne karmienie Głodomora, fajerwerki sąsiada) nie były oglądane na żywo. Zapis prób.

## Droga a: Studio z wiersza poleceń (nie działa)
- `RobloxStudioBeta.exe -task StartServer -placeId 0 -universeId 0 -creatorId 0 -creatorType 0 -localPlaceFile build\dwoch.rbxl -port 53640`: Studio zgłasza „Invalid Launch Intent! Too many arguments provided”, proces wisi bez okna, bez portu.
- Ta sama komenda z samym `-task StartServer -localPlaceFile … -port …`: intencja przyjęta, powstaje DataModel serwera (`StudioGameStateType_PlayServer`, `NetworkServer:Create`), ale po 0,25 s serwer jest niszczony (`NetworkServer:Destroy`), nic nie nasłuchuje. Studio uruchamia serwer i klientów samo z przycisku Test (`StartServerAction`/`StartClientsAction` z `PlaceSessionConfiguration`), parametrów dla klientów z zewnątrz nie ma.
- Obie próby zakończone, procesy (PID z `.agenci/dwoch/pids.txt`) zatrzymane.

## Droga b: TestService / MCP (nie działa bez klikania)
`TestService.NumberOfPlayers` da się ustawić z `execute_luau` (Edit), ale samo „Start” z kilkoma klientami to akcja z menu Test; `start_stop_play` ma tylko `is_start`. Nic w dozwolonych narzędziach MCP nie uruchamia serwera z klientami. Klikanie w okno Studio myszą systemową odpada: komputer jest w użyciu przez właściciela, a okna nie ma jak ustawić na wierzchu bez przejmowania jego ekranu (próba kliknięcia w menu trafiła w okno przeglądarki, więcej tego nie robiłem).

## Droga c: dwóch graczy na prawdziwym serwerze w Lune (działa)
`tests/two_players.luau` uruchamia prawdziwy `Runtime` z `Trade`, `Neighbors`, `Feed` i `Stars` na atrapie Robloxa z `tests/abuse_harness.luau` (nowy opcjonalny argument `Harness.new({ Neighbors = true, ... })`, `world.listPlayers`, `FireAllClients`, `TextChatService`; domyślnie testy się nie zmieniają). Dwaj gracze grają przez zdalne zdarzenia tak jak klient:
1. **Wymiana:** zaproszenie, przyjęcie, oferty (7 ⭐ + ozdoba „mint” kontra 3 ⭐), „Gotowe”, odliczanie 3 s, zamiana: 20/5 → 16/9 gwiazdek, ozdoba zmienia właściciela, to samo id w `tradeLog` obu profili.
2. **Wizyta:** `Visit` stawia gościa pod bramą cudzej działki, `VisitHome` odsyła.
3. **Serduszko:** `NeighborHeart` zwiększa `Likes` o 1, właściciel dostaje bonus i wiadomość „liked”, dający „heartOk”; powtórka w czasie `heartCooldown` nie płaci, serce we własną działkę jest odrzucone, po czasie para działa w drugą stronę.
4. **Fajerwerki:** `celebrate` dostają obaj gracze przy starcie Cukrowego Szału sąsiada i przy zakupie jego maszyny, nie częściej niż co `celebrateCooldown`.
5. **Karmienie Głodomora:** sprzedaż zatrzymuje się na 80% (faza `feed`), 2×20 dotknięć obu graczy napełnia brzuch (40 dotknięć), `FeedHelpers` zawiera obu, obaj dostają powiadomienie o deszczu, potem łapanie 12 cukierków: każdy dostaje nagrodę raz, najwyżej 30 s własnego dochodu.
Obserwacja (zgodna z GLODOMOR.md, nie błąd): nagroda jest ograniczona budżetem `partyShare` z tego, co gracz zarobił, więc u gracza z nagle wysokim dochodem to były 3,5 s, a u drugiego 23 s.

Nie sprawdzono: wygląd okna wymiany, tabliczek i fajerwerków u dwóch klientów (to zostaje dla człowieka na dwóch oknach Studio: Test > Clients and Servers > 2 graczy).
