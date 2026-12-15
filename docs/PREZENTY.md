# Prezenty za czas gry i chwalenie się (Prezenty, 15.12)

Punkty 11 i 13 z [docs/GRYWALNOSC.md](GRYWALNOSC.md). Bez losowania, bez związku ze sklepem, bez zawstydzania: zawartość każdej paczki jest podpisana przed otwarciem, a ogłoszenia mówią tylko o własnych chwilach gracza.

## Punkt 11: prezenty za czas gry

| Paczka | Po ilu minutach gry | Zawartość (stała, podpisana z góry) |
| --- | --- | --- |
| 1 | 3 min | 30 s dochodu |
| 2 | 8 min | 60 s dochodu |
| 3 | 15 min | Cukrowy Szał od razu |
| 4 | 25 min | tęczowa taśma (ozdoba na stałe) |
| 5 | 40 min | 3 min dochodu |

- Decyzja zamiast „jedna sesja": minuty liczy serwer i **sumuje w obrębie dnia UTC**, a stan (`p.playtime` w zapisie profilu: dzień, otwarte paczki, zagrane sekundy, tęczowa taśma) jedzie z zapisem. Dzięki temu zmiana serwera nie daje drugiej paczki (wymóg z GRYWALNOSC), a następnego dnia paczki są znowu — powód, by wrócić. Zegar, który się cofnął, niczego nie cofa.
- Gotowa paczka stoi na działce jako model `PlaytimeGift` (4 części, bez fizyki) z podpisem zawartości; otwiera ją kliknięcie paczki albo karty prezentu (przycisk 46 px). Karta zawsze pokazuje następną zawartość i prawdziwy czas do niej (`PlayGiftNextAt` w czasie serwera). Przed pierwszą maszyną podpis mówi „30 s dochodu", nigdy „+0".
- Pieniądze liczy serwer. Jedyne żądanie klienta to `ClaimPlaytime()` bez argumentów, przez Guard (limit z `src/shared/Gifts/Config`), ze sprawdzeniem właściciela działki, żywej postaci i odległości (`requestRadius`). Paczka z monetami bez dochodu zostaje zamknięta zamiast wypłacić 0. Szał z paczki 3 idzie przez prawdziwe reguły Klikań (`Clicks.fever` → `Service.forceFever`), więc płaci tyle samo co Szał z klikania i podlega tym samym limitom.
- Budżet: paczki z monetami płacą razem 270 s dochodu dziennie, każdorazowo stawką z chwili otwarcia. `tools/fullbalance.py` nie liczy jeszcze prezentów (linia do Szybkich w TASKS.md); test `tests/gifts_logic.luau` trzyma sumę 270 s, a pełny przebieg modelu z 15.12 dalej spełnia czasy przejść (jedyny błąd modelu tego dnia to przerwa zwykłego gracza, strojona przez Szybkich).
- Pliki: `src/shared/Gifts` (Config, Logic, Text w 9 językach), `src/server/Gifts` (Service + wpięcie), `src/client/Gifts` (karta, podpis paczki, tęczowa taśma). Umowa sieciowa w `docs/LACZNIK.md`.

## Punkt 13: chwalenie się bez zawstydzania

- Nad głową postaci mała tabliczka „★ 3 · 18/24" (rebirthy i postęp fabryki), za pełny album dochodzi złote „◆". Tekst ustawia serwer z zapisu (atrybut `Brag`), klient tylko rysuje. Tabliczka znika za ścianami (`AlwaysOnTop = false`) i dalej niż 60 studów.
- Ogłoszenie dla całego serwera tylko przy trzech rzadkich chwilach: pierwsza Galaktyka, rebirth, pełny album („Ola ma Galaktyczną maszynę!"). Serwerowa bramka: najwyżej jedno na 20 s, kolejka 3, reszta przepada. Pierwsze zobaczenie gracza to tylko punkt wyjścia — wejście z gotową fabryką niczego nie ogłasza. Druga Galaktyka po rebirth nie jest „pierwszą", więc też milczy.
- Nigdy o zakupach za Robuxy, nigdy rankingu ani porównania z innym graczem. Klient nie wysyła tu żadnego żądania, więc nie ma czego nadużyć.
- Pliki: `src/shared/Brag`, `src/server/Brag`, `src/client/Brag`.

## Sprawdzone

- Testy Lune: `tests/gifts_logic.luau` (zegar, odbiór raz, zmiana serwera, cofnięty zegar, zapis, 9 języków), `tests/gifts_service.luau` (1000 za wczesnych żądań, obcy gracz, ponowne wejście, cały dzień = 5 paczek i 270 s), `tests/gifts_fever.luau` (Szał z prezentu na prawdziwych regułach Klikań, limit, obcy nie zarabia), `tests/gifts_layout.luau` (karta poza strefami sterowania na 5 ekranach, w tym 705×338), `tests/brag_logic.luau` i `tests/brag_service.luau` (tabliczka, przejścia raz, bramka 20 s, zalew przycięty).
- Studio (PC): wejście od pustego profilu, karta odlicza do 3:00, o 3:00 paczka na działce i `ready=true`, otwarcie prawdziwym żądaniem klienta wypłaciło 60 monet (30 s × 2/s), karta przeszła na paczkę 2 (4:36, „+120 monet"), tabliczka zmieniła się na „★ 0 · 1/24". Zrzuty: `.agenci/zrzuty/prezenty/`.
- `python tools/check.py`: moje testy OK; całościowo FAIL tylko na cudzych pracach w toku (lint `src/client/Feed` i format) — patrz ostatni raport.

## Nie sprawdzone / słabe

- Telefon w Studio i ogłoszenie widziane przez drugiego gracza: układ karty jest policzony testem Lune i zmierzony na PC, ale kadru z telefonu i z dwójką graczy nie ma (okno 5 min starczyło na jedną ścieżkę 3-minutową).
- Paczki 2–5 w grze na żywo (tylko Lune), tęczowa taśma na żywo (tylko kod klienta + atrybut; pasek rysuje się lokalnie u każdego, kto widzi działkę).
- Podpis paczki na działce widzi tylko właściciel (BillboardGui u klienta właściciela) — inni widzą samo pudełko.
