# Umowa serwer ↔ klient

Zmiana tej umowy wymaga linii w TASKS.md do drugiej strony. Nazwy są dosłowne.

## Atrybuty (serwer ustawia, klient czyta)
- `Player`: Coins, Income, Rebirths, CanRebirth (bool), Ready (bool, po wczytaniu zapisu).
- `PlotN`: Owner (UserId), Theme ("default" | "haunted" | "ice" | "galaxy"), Likes.
- `PlotN.Factory`: Count, Price, Amount.
- `Workspace`: Hunger (0..1), RainUntil (`workspace:GetServerTimeNow()`), RainBy (nazwa wyświetlana albo "").

## Folder `ReplicatedStorage.Net`, tworzy go serwer
Serwer → klient (RemoteEvent):
- `Snapshot`: tabela przy wejściu i po każdej zmianie: `album` {[1..24]=true}, `gift` {day, coins, available}, `owned` {[id]=true}, `quotes` {small=liczba?, large=liczba?}, `settings` {music, effects, language}.
- `Notice`: (kind, value): "offline" kwota, "gift" kwota, "monster" numer gatunku, "rain" nazwa, "save_error", "like".
- `GourmetOrder`: {id, species, flavor, expiresAt (GetServerTimeNow)}. `GourmetResult`: (id, ok, coins).

Klient → serwer (RemoteEvent, każdy przez Guard, bez odpowiedzi; skutek widać w Snapshot, Notice i atrybutach):
- `ServeGourmet`(id), `ClaimGift`(), `Rebirth`(), `SetSetting`(key, value), `Quote`(), `Like`(numer działki), `ShopOpened`() (tylko do statystyk), `ClientReady`().

## Ustalenia
- `ClientReady`: klient wysyła ją raz, gdy podłączył wszystkie odbiorniki i `Player.Ready` jest prawdą. Serwer odpowiada ponownie `Snapshot`, `Quests` i (tylko przy pierwszym żądaniu, gdy był dochód) `Notice "offline"` z kwotą wypłaconą przy wejściu. Niczego nie wypłaca i nie losuje drugi raz. Limit w Guard: `Settings.cooldowns.ClientReady`. Klient pokazuje powiadomienie offline najwyżej raz.
- Rebirth następuje tylko przez `Rebirth`. Wejście na końcowy przycisk otwiera u klienta okno z potwierdzeniem, samo niczego nie zeruje.
- Okno zakupu otwiera klient po kliknięciu gracza (`MarketplaceService`), serwer przyznaje po paragonie. Paczki monet tylko, gdy `quotes` ma wartość.
- Klient nigdy nie wysyła kwot, dochodu ani gatunku.

## Niespodzianki
- Serwer wysyła `Surprise(rodzaj, id, dane)` do uczestnika. Rodzaje to Balloon, Gourmet, Meteor i Pinata. Dane zawierają phase (start, hit, burst, end), start i finish wg GetServerTimeNow, origin (CFrame), side, hits (ile zostało) i opcjonalnie coins.
- Klient w zasięgu wysyła `Catch(id)` przez Guard. Jedno trafienie na żądanie.

## Klikanie (Klikanie, docs/KLIKANIE.md)
- Klient → serwer `Tap`(liczba 1-5), najwyżej 4 razy na sekundę. Serwer uznaje najwyżej 10 dotknięć na sekundę na gracza, liczy zysk z klikania i dopisuje go do `Coins`. Zdarzenie tworzy `Clicks.start` w `ReplicatedStorage.Net` po `Net.start`, limit w `src/server/Clicks`, nie w `Settings.cooldowns`.
- `Player`: `Combo` (0-100, liczba całkowita), `FeverUntil` (czas serwera `GetServerTimeNow`, 0 gdy nie ma Cukrowego Szału).

## Prezenty za czas gry (Prezenty, docs/PREZENTY.md)
- Klient → serwer `ClaimPlaytime`(), bez argumentów. Zdarzenie tworzy `Gifts.start` w `ReplicatedStorage.Net` po `Net.start`, limit Guard w `src/shared/Gifts/Config` (`claimCooldown`), nie w `Settings.cooldowns`. Serwer liczy minuty gry i zapisuje je w profilu (`p.playtime`: dzień UTC, ile paczek, sekundy, tęczowa taśma), więc zmiana serwera nie daje drugiej paczki.
- `Player`: `PlayGift` ("numer:sekundy:rodzaj:sekundy nagrody" następnej paczki, "" gdy wszystkie otwarte), `PlayGiftNextAt` (czas serwera `GetServerTimeNow`, 0 gdy nie ma następnej), `PlayGiftReady` (bool), `GiftDecor` ("rainbow" albo ""). Serwer → właściciel `GiftResult`(rodzaj, monety) po otwarciu. Gotowa paczka stoi na działce jako model `PlaytimeGift` (część `Box` z ClickDetector dla właściciela).

## Chwalenie się (Prezenty, docs/PREZENTY.md)
- `Player`: `Brag` (tekst tabliczki „★ rebirthy · zakupy/24", z „◆" za pełny album), ustawia serwer z zapisu.
- Serwer → wszyscy `Brag`(rodzaj, nazwa wyświetlana) przy pierwszej Galaktyce, rebirth i pełnym albumie, najwyżej raz na 20 s. Żadnych żądań od klienta, nigdy o zakupach za Robuxy.

## Karmienie Głodomora (Głodomór, docs/GLODOMOR.md)
- Sprzedaż napełnia brzuch tylko do 80% (`Hunger` ≤ 0,8), ostatnie 20% karmią gracze na placu. `Workspace`: `FeedPhase` ("fill" | "feed" | "catch"), `FeedHelpers` (nazwy pomocników po przecinku, kolejność pierwszej pomocy), `FeedCatchUntil` (`GetServerTimeNow`, 0 poza łapaniem).
- Klient → serwer `Feed`(liczba 1-5) i `FeedCatch`(id 1-12), zdarzenia tworzy `Feed.start` w `ReplicatedStorage.Net` po `Net.start`, limity Guard w `src/server/Feed`. Serwer sprawdza sesję, życie i odległość od środka placu (≤33 study) oraz do miejsca cukierka.
- Pełny brzuch: dotychczasowy deszcz 2× na 2 min dla całego serwera, `Notice "rain"` z nazwami pomocników i 25 s łapania cukierków na placu. Każdy pomocnik łapie nagrodę raz: tyle samo sekund własnego dochodu (30 s) z budżetu `partyShare`, bez względu na liczbę wrzuconych cukierków. Serwer → klient `FeedReward`(monety).

## Poziomy maszyn (Poziomy, docs/POZIOMY.md)
- Klient → serwer `LevelUp`(id, ile), ile to 1, 10 albo -1 (ile się da). Limit w `Settings.cooldowns.LevelUp`. Serwer pobiera monety, ustawia `Coins` i `Lv_<id>`, dochód (`Income`) zmienia się w następnym kroku serwera. Bez `Snapshot`.
- `PlotN.Factory`: `Lv_<id>` (poziom 1–100 każdej kupionej rzeczy, brak = nie kupiona), `PriceMult` (zniżka z Przepisów). Ceny i limity liczy klient z `Shared.Levels` i `Purchases.json` (`levels`, pole `level` przy zakupie).

## Zabawki (Zabawki, docs/ZABAWKI.md)
- Klient → serwer `Toy`(rodzaj, numer): `"garden"` 1–5 (krzaczek w ogródku), `"lever"` 1 (dźwignia turbo). Guard (`Toys/Config.request.gap`), właściciel, zakup, odległość i dojrzałość sprawdza `src/server/Toys`. Serwer dopisuje sekundy dochodu do `Coins`, bez odpowiedzi. Zabawki bez nagrody (zjeżdżalnia, dzwon, pomocnicy) nic nie wysyłają.

## Cukrowe Gwiazdki
- Serwer ustawia na graczu Stars (saldo), StarsEarned (suma nagród za grę), Star_<id> (liczba posiadanych sztuk).
- Klient wysyła StarBuy(id) przez Guard co najmniej 0,4 s od poprzedniego żądania. Serwer sprawdza właściciela, życie, zasięg wyspy, sesję, cenę i brak przedmiotu. Sklep działa także z HUD.

## Sąsiedzi (Sąsiedzi, docs/SASIEDZI.md)
- Klient → serwer `Visit`(numer działki), `VisitHome`(), `NeighborHeart`(numer działki). Zdarzenia tworzy `Neighbors.start` w `ReplicatedStorage.Net` po `Net.start`, limity Guard w `src/shared/Neighbors/Config` (`visitGap`, `homeGap`, `heartGap`), nie w `Settings.cooldowns`. Serwer sprawdza sesję, życie, zajętość i własność działki, po czym sam przenosi postać pod bramę albo wypłaca właścicielowi `heartBonusSeconds` sekund jego dochodu (raz na `heartCooldown` na parę graczy). Serce działa z każdego miejsca na serwerze (też ♥ na liście sąsiadów z własnej fabryki): jedynymi bramkami są limit na parę i Guard, odległości się nie sprawdza. Licznik zapisuje `Social.visitHeart` w tym samym `Likes` co serce przy tabliczce.
- Serwer → klient `Neighbors`(rodzaj, wartość): do odwiedzającego `"visited"` numer działki i `"home"`; `"liked"` nazwa dającego do właściciela i `"heartOk"` do dającego; do wszystkich `"celebrate"` numer działki (Cukrowy Szał albo nowa maszyna, najwyżej raz na `celebrateCooldown` na fabrykę). Tabliczki nad fabrykami klient czyta z istniejących atrybutów: `PlotN` Owner i Likes, `Player` Rebirths i opcjonalny `Stars`, `Factory` Count.

## Wymiana (Wymiana, docs/WYMIANA.md)
- Jedno zdarzenie `Trade`(akcja, ...) w obie strony, tworzy je `Trade.start` w `ReplicatedStorage.Net` po `Net.start`; Guard 0,2 s i liczby w `src/shared/Trade/Config`, nie w `Settings.cooldowns`. Klient → serwer: `"request"`(UserId) (tylko w promieniu `requestRadius`; komendy czatu `/wymiana nick` i `/trade nick` wołają tę samą regułę na serwerze bez promienia, ale przyjęcie wymaga `tradeRadius`), `"respond"`(bool), `"offer"`(gwiazdki, {[id] = liczba}), `"ready"`(bool), `"cancel"`(), `"setRequests"`(bool), `"sync"`(). Serwer trzyma oferty i gotowość, każda zmiana oferty zdejmuje „Gotowe” u obu, po 3 s odliczania zamienia wszystko naraz przez API Gwiazdek (tylko `tradeable = true`) i zapisuje oba profile z identyfikatorem w `p.tradeLog`; przełącznik próśb zapisuje `p.settings.tradeRequests` (brak = włączone).
- Serwer → klient `Trade`(rodzaj, dane): `"invite"` {from, name, seconds}, `"invited"` {to, name, seconds}, `"inviteGone"`, `"state"` {partner, partnerName, mine, theirs, myReady, theirReady, phase, countdown, myStars, backpack, info}, `"note"`/`"closed"` {key} (klucz tekstu z `Shared.Trade.Text`), `"done"` {id}, `"settings"` {requests}. Klient nigdy nie wysyła salda ani posiadanych przedmiotów, tylko swoją ofertę.
