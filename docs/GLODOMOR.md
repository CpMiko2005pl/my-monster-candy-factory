# Karmienie Wielkiego Głodomora razem (GRYWALNOSC.md punkt 12)

## Jak było
Brzuch napełniał się sam ze sprzedaży całego serwera (`Features/Gobbler`, `fillSeconds = 600` w `FeatureConfig`): po 600 s sprzedaży liczonej w sekundach łącznego dochodu zaczynał się deszcz cukierków 2× na 120 s dla wszystkich (`Production`, atrybuty `Hunger`, `RainUntil`, `RainBy`, beknięcie i deszcz z puli w `WorldFx`). Dziecko nie musiało nic zrobić ani przyjść na plac, więc często deszczu nawet nie zauważało.

## Jak jest
- Sprzedaż napełnia brzuch tylko do **80%** (480 z 600, `Feed.Config.salesShare`, limit w `Production.step`). Sam `Gobbler.feed` jest bez zmian, więc stare testy i płatny deszcz z przepisu działają jak dawniej.
- Od 80% faza to `feed`: u wszystkich widać wspólny pasek brzucha z procentem i podpis „Najlepsi karmiciele: …” (wszyscy pomocnicy, kolejność pierwszej pomocy, **bez liczb i miejsc**). Kto jest daleko, widzi na przycisku „Głodomór czeka na placu!”, kto stoi przy Głodomorze, ma wielki przycisk „Nakarm mnie!” (220×60 px).
- Każde przyjęte dotknięcie dokłada 3 s brzucha, więc ostatnie 20% to **40 dotknięć**. Samotny gracz robi to sam w ok. 10–20 s stukania (serwer przyjmuje najwyżej 5 dotknięć/s na gracza, dziecko stuka 2–3/s). Przy sześciu graczach wystarczy po ok. 7 dotknięć. Cukierki lecą od postaci do buzi Głodomora (pula 6 części).
- Pełny brzuch: beknięcie i dotychczasowy deszcz 2× na 2 min dla całego serwera, ogłoszenie `Notice "rain"` z nazwami pomocników i baner „Głodomór jest pełny! Deszcz cukierków dla wszystkich!”. Do tego **25 s łapania**: na placu pojawia się 12 cukierków (te same miejsca na serwerze i u każdego klienta, `Feed.Logic.candyXZ`).
- Nagroda za łapanie jest **jednakowa dla każdego pomocnika**: pierwszy złapany cukierek płaci raz tyle samo sekund własnego dochodu (30 s), z tego samego budżetu `partyShare` co wspólna piniata (`Surprises.payParty`). Nie zależy od tego, ile kto wrzucił cukierków do brzucha ani ile złapał na placu. Kto nie pomagał w karmieniu, łapie puste cukierki bez wypłaty, ale deszcz 2× ma jak wszyscy.

## Liczby i balans
Wszystkie liczby są w `src/shared/Feed/Config.luau`. Pełny cykl trwa teraz co najmniej 480 s sprzedaży plus karmienie (ok. 15 s) zamiast 600 s, więc przy sprawnym karmieniu deszcz bywa trochę częściej niż dawniej (udział 2× ok. 24% czasu zamiast 20%). Budżet `partyShare` (5% zarobku) przez 480 s daje ok. 24–30 s dochodu, czyli nagroda 30 s zwykle mieści się w budżecie grającego przez cały cykl; kto dołączył późno, dostanie mniej (tyle, ile zdążył odłożyć), ale reguła jest dla wszystkich ta sama. Model `tools/fullbalance.py` nadal zakłada deszcz samoczynny co 600 s — do poprawki przy następnej rundzie balansu (właściciel: Balans).

## Bezpieczeństwo
Serwer liczy pieniądze i brzuch. Żądania `Feed(liczba)` i `FeedCatch(id)` przechodzą przez Guard (limity jak `Tap`), walidację liczby argumentów i typów, aktywną sesję, żywą postać, odległość od środka placu ≤ 33 study (promień siedziska 21 + 12 studów zasięgu z GRYWALNOSC.md) oraz odległość do miejsca cukierka. Wiaderko 5 dotknięć/s sprawia, że bot 1000/s karmi tak szybko jak palec. Umowa sieciowa jest w `docs/LACZNIK.md`.

## Pliki
- `src/shared/Feed/Config.luau`, `Logic.luau` (czyste reguły), `Text.luau` (9 języków).
- `src/server/Feed/Service.luau` (reguły serwera bez typów Robloxa), `init.luau` (zdarzenia, Guard, atrybuty `FeedPhase`/`FeedHelpers`/`FeedCatchUntil`).
- `src/client/Feed/init.luau` (pasek, przycisk, latające i łapane cukierki; 18 części z puli, telefon w budżecie).
- Małe podłączenia: `Production` (limit sprzedaży i `feedTap`), `Surprises.payParty`, start w `Runtime` i kliencie.
- Testy Lune: `tests/feed_logic.luau`, `tests/feed_service.luau` (dwóch graczy, równa nagroda, bot, samotny gracz = 40 dotknięć), `tests/feed_production.luau` (prawdziwa produkcja: sprzedaż staje na 80%, 40. dotknięcie odpala deszcz raz).

## Czego nie dało się pokazać w Studio w 5 minut
Pełny cykl od pustego brzucha trwa 480 s sprzedaży, więc próba w Studio sprawdza wygląd faz ustawiając atrybuty `FeedPhase`/`Hunger` z konsoli serwera. Prawdziwe przejście sprzedaż → karmienie → deszcz → łapanie pokrywają testy Lune na prawdziwych modułach serwera.
