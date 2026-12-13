# Zasady projektu

Gra: tycoon na Robloxa. Projekt gry: `DESIGN.md`. Zadania: `TASKS.md`. Źródła zasobów: `ASSETS.md`.

## Roblox Studio: cztery okna na wszystkich
Dostęp **wyłącznie** przez `tools/studio.py` (opis poleceń na początku pliku). Nie uruchamiaj własnego klienta MCP i nie klikaj w okno Studio.

1. Najpierw zrób wszystko, co się da bez Studio: `python tools/check.py`.
2. `python tools/studio.py take <imię> 5` przydziela wolne okno albo czeka w kolejce. Najwyżej 5 minut. Pierwszeństwo mają ci, którzy składają grę. Skrypt sam pamięta, które okno jest Twoje. Gdy `take` zostanie przerwane, uruchom je jeszcze raz. Uruchamiaj to z limitem czasu co najmniej 40 minut.
3. `reload` (buduje pliki i otwiera je w Studio), `play`, `log`, `shot`, `stop`.
4. `release` od razu po próbie. Pisząc kod, nie trzymaj blokady.

Kod wyjścia 3 oznacza, że w Studio jest właściciel: przerwij i wróć do kolejki. Nie usuwaj plików z `.studio/`. Zmiany zrobione w samym Studio przepadają przy `reload`, prawdą są pliki.

`reload` buduje cały folder, także niedokończone pliki innych. Zapisuj pliki w stanie, który się kompiluje.

## Kod
- `src/server` → ServerScriptService.Server, `src/client` → StarterPlayerScripts.Client, `src/shared` → ReplicatedStorage.Shared. Układ w `default.project.json`.
- Luau z `--!strict`. Nazwy i komentarze po angielsku, dokumenty po polsku. Komentarz tylko tam, gdzie kod nie mówi sam.
- Serwer decyduje o pieniądzach, zakupach i postępie. Klient tylko prosi. Każde żądanie: sprawdzenie typów, właściciela, ceny i odległości oraz limit częstości.
- Ceny i wartości tylko w plikach konfiguracji w `src/shared`, nigdy wpisane w kodzie.
- Cukierki i potwory to obraz po stronie klienta. Serwer liczy dochód, nie fizykę.
- Zapis: klucz z UserId, blokada sesji, `UpdateAsync`, ponawianie po błędzie. Gdy wczytanie się nie uda, niczego nie zapisuj.
- Zakup za Robuxy przyznawaj raz na `PurchaseId`, dopiero po zapisaniu.
- Roblox się zmienia: przed użyciem nowego systemu sprawdź `get_best_practices` i `http_get` przez `studio.py call`.

## Telefon
- Przyciski co najmniej 44 px, nic ważnego pod joystickiem ani przyciskiem skoku. Sprawdzaj ekran telefonu i komputera.
- Cel: 60 klatek na średnim telefonie. Używaj ponownie obiektów, nie twórz setek części na sekundę.

## Zakazy
- Publikowanie gry, wydawanie Robuxów, logowanie, wysyłanie zasobów na konto: tylko właściciel.
- Płatne losowania, fałszywe odliczania, okna zakupu bez kliknięcia gracza (patrz DESIGN.md).
- Gotowce z Toolboxa i cudze gry. Zasób tylko własny, wygenerowany, CC0 albo z jasną zgodą, z wpisem w `ASSETS.md`.
- Repo jest publiczne: żadnych haseł, kluczy, ciasteczek, e-maili, imion i nazwisk.

## Git
Gałąź `main`, jeden folder dla wszystkich agentów naraz.
- Najpierw `python tools/check.py`, potem `git pull --no-rebase --no-edit`, `git add <pliki>`, `git commit -m "..." -- <pliki>`, `git push`. Tylko swoje pliki, po nazwie. Commit po każdym działającym kroku.
- Nigdy `git add -A`, stash, reset, clean, rebase ani force push. Rebase odmawia, gdy w folderze leżą niezatwierdzone zmiany innego agenta.
- Test pisany przed kodem i wszystko, co się jeszcze nie kompiluje, trzymaj w `.agenci/<imię>/`, bo `reload` i `check.py` zablokują pozostałych.
- Wspólne listy (identyfikatory, ceny, zdarzenia sieciowe) edytuj tylko w zakresie przydzielonym w zadaniu.

## Koniec pracy
Ostatnia wiadomość: co działa i skąd to wiesz (testy, ścieżki zrzutów), czego nie sprawdzono, co wygląda słabo. Nie kończ słowem „czekam”.
