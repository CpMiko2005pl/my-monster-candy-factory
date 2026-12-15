# Wytrzymałość serwera
`python tools/soak.py` uruchamia ziarna 1–200. Powtórka przez `--seed 9`, wybór akcji przez `--keep 1-3,7-7`.
Numer akcji to 6 × (runda − 1) + numer gracza. Zegar, awaria i losowania pozostają stałe.
Po błędzie skrypt podaje ziarno, rundę, gracza i wynik losowania. Skraca prefiks, potem sprawdza krótsze podciągi.
Dowód minimum może trwać wykładniczo długo. Opcja `--fast` kończy po redukcji. Próba krótka w check.py obejmuje 240 rund i W1/W2.

## Wynik w Lune
200/200 × 3 h, 6 graczy, 2 instancje Runtime i jeden wspólny magazyn, krok 10 s, przejście przez północ UTC.
Po każdej rundzie i akcji zgodność salda, stosu, zakupów, rebirthów i dzierżaw. Zero rozbieżności poza cofnięciem po awarii.
Księga liczy produkcję ze stawki Income sprzed kroku, ceny z konfiguracji, nagrody z warunków i zadań, zachowuje własne kopie przy zapisach.
Sprawdza liczby profilu z wyjątkiem dozwolonych znaczników czasu −1. WELCOME i fikcyjne ID produktów aktywne tylko w atrapie.
27 461 wejść, 15 371 odmów, 249 193 zakupy, 245 891 zbiórek, 38 566 napiwków, 10 698 rebirthów, 12 872 ulepszenia i 24 770 zmian towarzysza.
106 407 paragonów, 142 429 powtórek, 12 418 deszczów. Odebrano 2455 prezentów dziennych, 2465 świątecznych, 1200 kodów i 7193 nagrody za zadania.
200 awarii cofnęło do 50 s gry, 322 zakupy i 12 rebirthów. Spadki portfela ze stosem łącznie 6 866 989 659 monet, maks. 1 122 830 762 w ziarnie 196. Cofnięcie wydatków i zerowań przywróciło 671 274 247 974 monet wraz z cofnięciem postępu.
Średnie minima gcinfo w godzinach 1–3 wyniosły 1744/1841/2548 KiB dla całej symulacji. W profilach średnio 177/340/462 ID łącznie, maks. 100 na gracza. Po wyjściach 0 sesji i 0 zatrzymanych graczy. Po awarii Lune trzyma do 6 obiektów starego świata, więc wzrostu pamięci nie można przypisać samej grze.
602 408 prób, 13 436 błędów, 18 207 opóźnień, 419 891 zapisów. Maks. 42 zapisy/60 s (42%, ziarno 62), 188 prób/60 s (maks. obciążenie 167%, ziarno 169). W 22/200 przebiegów próby przekroczyły nominalny budżet.
[Domyślne limity Roblox](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) dla UpdateAsync wynoszą 60 + 40 × liczba graczy na minutę na serwer w obu pulach.
Próby zawierają odmowy blokad i archiwum. Pauzy ponowień są zliczane bez przesunięcia zegara, więc szczyty mogą być zawyżone.
Opóźniony autozapis oddaje sterowanie do próby żądania w trakcie zapisu. Brak pomiaru chmury, pełnej współbieżności i Studio.

## Błędy blokujące odtworzone przed poprawkami
- W1, ziarno 1, `src/server/Runtime.luau:232–237`. Wejście, ClaimGift +10, wyjście przy trzech błędach zapisu, po 181 s saldo 0. Naprawa Serwera c43067d.
- W2, ziarno 1, `src/server/Store/Receipts.luau:56–61`. Wejście, ClaimGift +10, paragon rain przy trzech błędach zapisu, wyjście, po 181 s saldo 0. Naprawa Serwera d6c90e2.
Obie regresje przechodzą w `tests/soak/Outage.luau`. Nie sprawdzono niedostępności dłuższej niż cała dzierżawa.

## 15.12: „duplicate tip” w księdze (ziarna 33, 53, 116)
Przyczyna po stronie serwera, nie księgi. `Net/Actions.luau` `rebuild()` (rebirth i zwrot przepisów) tworzył `Orders.new()`, więc numer zlecenia smakosza wracał do 0, a `Gourmet.tick` przy `nextAt == 0` też zerował `id`. Dwa różne zlecenia w jednej sesji dostawały ten sam numer (np. `tip62/3/1`), a spóźnione „Podaj” ze starym numerem pasowało do nowego zlecenia. Podwójnej wypłaty za jedno zlecenie nie było.
Poprawka: `rebuild()` zachowuje `id` (`fresh.id = e.order.id`), `Gourmet.tick` w gałęzi `nextAt == 0` też (`id = s.id`). Test: koniec `tests/abuse_gourmet.luau` (po rebirthu numer zlecenia musi być większy; bez poprawki pada). Ziarna 33, 53, 116 i `tools/check.py` przechodzą. Pełnego soaku 200 ziaren nie uruchamiałem.
