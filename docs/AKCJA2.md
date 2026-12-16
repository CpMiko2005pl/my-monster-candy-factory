# Akcja 2: jasno dla dziecka, gwiazdki, wymiana

Właściciel po graniu 16.12:
- Kliknął w maszynę i nic. Nie wiedział, że klika się taśmę. Napis i ręka mają mówić jasno, co klikać, a najlepiej kliknięcie maszyny też ma działać.
- „1 / 10 / MAX” na maszynie: dziecko nie wie, co to jest.
- Nie wie, gdzie jest plac i Głodomór.
- Chce specjalnej waluty za karmienie Głodomora, specjalnych ulepszeń za nią, rankingu oraz wymiany z innymi graczami (kliknij gracza obok → okno wymiany, albo komenda).
- Lubi, że na jednym serwerze jest kilka osób i fabryk.

## Części i właściciele
| Część | Agent | Moduły |
| --- | --- | --- |
| Jasność: klikanie maszyny i taśmy, proste „Ulepsz”, droga do Głodomora | Jasno | `src/client/Clicks`, `src/client/Levels`, `src/client/Guide`, `src/server/Clicks` (tylko cel klikania) |
| Gwiazdki, Gwiazdkowy sklep, ranking karmicieli | Gwiazdki | `src/shared/Stars`, `src/server/Stars`, `src/client/Stars` |
| Wymiana między graczami | Wymiana | `src/shared/Trade`, `src/server/Trade`, `src/client/Trade` |

## Umowa
- **Gwiazdki** (`p.stars`, liczba całkowita ≥ 0). Zdobywa się je tylko grą: karmienie Głodomora (każdy pomocnik tyle samo), łapanie w deszczu, złoty smakosz. Nie da się ich kupić za Robuxy.
- Serwer: `src/server/Stars/init.luau` daje `Stars.get(player): number`, `Stars.add(player, n, powód): boolean`, `Stars.take(player, n): boolean` (false, gdy brak). Atrybut gracza `Stars`. Kolumna ⭐ w leaderstats.
- **Przedmioty gwiazdkowe** (`p.items = {[id] = liczba}`): ozdoby kupione za gwiazdki (czapki dla pupila, skórki taśmy, ozdoby fabryki, specjalne ulepszenia). Część trwałych ulepszeń jest przypisana do konta i nie da się ich wymienić (`tradeable = false` w konfiguracji). `Stars.items(player)`, `Stars.give(player, id, n)`, `Stars.remove(player, id, n)`. Konfiguracja w `src/shared/Stars/Config.luau` (pole `tradeable`).
- Gwiazdki wdroży pierwsze API (`src/server/Stars/init.luau` z powyższymi funkcjami, pole w Profile z walidacją) w ciągu pierwszego commitu. Wymiana woła je przez `pcall(require)` do czasu, aż powstaną.
- **Wymiana:** tylko gwiazdki i przedmioty z `tradeable = true`. Nie wymienia się monet, pupili, przepisów ani niczego kupionego za Robuxy. Oba okna pokazują obie oferty, każda zmiana zdejmuje „Gotowe” u obu, potem 3 s odliczania i serwer zamienia wszystko naraz albo nic. Prośba o wymianę: kliknięcie gracza w pobliżu albo komenda `/wymiana nick` (`/trade nick`). Można wyłączyć prośby w ustawieniach. Limit próśb.
- Bez losowania, skrzynek i niczego za prawdziwe pieniądze w wymianie. Bez czatu w oknie wymiany (Roblox ma swój czat z filtrem).

## Granice
Jak w `docs/AKCJA.md`: serwer liczy wszystko, każde nowe żądanie przez Guard z testem nadużyć, 9 języków, telefon najwyżej 1,5 ms, bez błysków. Wspólne pliki i blokada `.agenci/blokada` tak samo.
