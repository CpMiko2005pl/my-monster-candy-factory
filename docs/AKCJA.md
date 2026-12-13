# Akcja: ciągle coś się dzieje

Właściciel po 10 minutach gry: za mało ulepszeń, ciągłe zbieranie kasy, jedna rzecz po kolei, za mało klikania, animacji i bodźców. Ten plan ma pierwszeństwo przed wszystkim innym.

## Cele, które da się zmierzyć
- W każdej chwili od 3. minuty gracz ma co najmniej 3 różne rzeczy do kupienia lub zrobienia.
- Nowe ulepszenie średnio co 10–15 s przez pierwsze 10 minut (dziś co 45 s).
- Co 20–40 s dzieje się coś, czego gracz sam nie wywołał.
- Każde dotknięcie daje natychmiast ruch, dźwięk i liczbę.
- Ręczne zbieranie kasy kończy się po ok. 4 minutach, za darmo.
- Pierwszy rebirth aktywnego gracza dalej 30–40 min.

## Części i właściciele
| Część | Agent | Moduły |
| --- | --- | --- |
| Poziomy maszyn, darmowa taśma do kasy, balans całości | Poziomy | `src/shared/Levels`, `src/server/Levels`, `src/client/Levels` |
| Klikanie, kombo, Cukrowy Szał | Klikanie | `src/shared/Clicks`, `src/server/Clicks`, `src/client/Clicks` |
| Niespodzianki: balony, piniata, złoty smakosz | Niespodzianki | `src/shared/Surprises`, `src/server/Surprises`, `src/client/Surprises` |
| Soczystość: liczby, lecące monety, reakcje potworów | Sok | `src/client/Juice` |

## Umowa
- **Poziomy:** każda kupiona maszyna i bramka ma poziom 1–100. Zapis `levels = {[id] = poziom}`, zeruje się przy rebirth. Żądanie `LevelUp(id, ile)` z ile 1, 10 albo -1 (ile się da). Atrybut `Lv_<id>` na modelu Factory. Progi 10, 25, 50 i 100 podwajają zarobek tej maszyny i zmieniają jej wygląd.
- **Taśma do kasy:** darmowe zbieranie po ok. 4 minutach. Przepustka `auto` znika ze sprzedaży (`enabled = false`), bo płacenie za to, co każdy ma za darmo, byłoby nieuczciwe.
- **Klikanie:** klient zlicza dotknięcia i najwyżej 4 razy na sekundę wysyła `Tap(liczba)`. Serwer uznaje najwyżej 10 na sekundę na gracza. Atrybuty gracza `Combo` (0–100) i `FeverUntil` (czas serwera). Zysk z klikania to najwyżej połowa zwykłego dochodu, w Szale najwyżej 3 razy zwykły dochód przez 12 s. Przytrzymanie palca też klika, ale wolniej, żeby nikogo nie bolała ręka.
- **Niespodzianki:** serwer losuje czas i miejsce, zdarzenie `Surprise(rodzaj, id, dane)`, żądanie `Catch(id)`. Łącznie najwyżej 20% dochodu. Bez kupowania losów i bez straty za przegapienie.
- **Sok:** `Juice.number(pozycja, tekst, kolor)`, `Juice.coins(skąd, ile)`, `Juice.banner(tekst)`, `Juice.shake(siła)`, `Juice.cheer(działka)`. Inni tylko wołają te funkcje. Do czasu, aż powstaną, wołają je przez `pcall(require)`.
- Serwer liczy wszystkie pieniądze. Każde nowe żądanie przechodzi przez Guard i ma test nadużyć.

## Granice
- Żadnych błysków całego ekranu i niczego, co miga częściej niż 3 razy na sekundę (padaczka światłoczuła). Przełącznik „Efekty” wycisza wstrząsy i zmniejsza liczbę cząstek.
- Telefon: nowe rzeczy razem najwyżej 1,5 ms na klatkę i 150 części, moduł `Quality` decyduje o reszcie.
- Teksty w 9 językach przez `Language`.

## Wspólne pliki
`Runtime`, `Profile`, `Economy`, `Net/*`, `Settings`, `Locales`, `App/*`, `Ui/*` i `docs/LACZNIK.md` zmienia jedna osoba naraz:
`mkdir .agenci/blokada` (gdy istnieje, czekaj i pracuj nad własnym modułem), mała zmiana, `python tools/check.py`, commit, push, `rmdir .agenci/blokada`. Blokadę trzymaj najwyżej 5 minut. Starszą niż 10 minut wolno usunąć.
