# Bilans z poziomami maszyn (15.12, Poziomy)
Od 15.12 `fullbalance.py` liczy poziomy maszyn (mądry kupujący: poziom, który zwraca się w 1,5× czekania na płytkę + 20 s, do 5 poziomów na raz, co 4 s u aktywnego, wszystko przy wizycie u zwykłego), klikanie (aktywny ×1,3, zwykły ×1,05; serwer pozwala do +40%) i niespodzianki (aktywny ×1,15, zwykły ×1,05; serwer do +20%). To założenia o graczu, nie dane. Cel 30–40 min dotyczy teraz aktywnego gracza (docs/AKCJA.md), zwykły najwyżej 50 min. „Przerwa” to najdłuższy czas bez żadnego zakupu (płytka albo poziom).

| Gracz | 1. rebirth | Przejścia 2–15 | Zakupy + momenty poziomów w 10 min | Przerwa |
| --- | --- | --- | --- | --- |
| zwykły (co 30 s) | 48,9 min | 28–39 min | 10 + 13 | 240 s |
| aktywny | 30,9 min | 19–25 min | 13 + 81 (coś co ok. 6 s) | 120 s |
| aktywny + 3 znajomych | 24,8 min | 16–21 min | 14 + 92 | 82 s |
| płacący (bez paczek) | 17,0 min | 13–15 min | 16 + 125 | 20 s |

Płacący szybszy od aktywnego 1,82× (1. przejście) i 1,46× (15 przejść). Po 50 rebirth przejście aktywnego 19 min, najdłuższe czekanie 28 s. Największa liczba (oszacowanie z zapasem: dochód pod nieobecność) 2,4e15 = 26% z 2^53, wcześniej 0,03%: ceny i dochody są ok. 1500× większe.

| Plik | Klucz | Było | Jest | Po co |
| --- | --- | --- | --- | --- |
| Purchases.json | ceny 24 zakupów | 20 … 3,6e8 | 40 … 5,4e11 | model `levels_sim.py` ×1,15 dla 1–18, ×0,85 dla 19–24 (zwykły nie czeka ponad 270 s) |
| Purchases.json | `levels` | brak | max 100, per 5, growth 1,17, step 0,1, gateStep 0,02, marks 10/25/50/100, beltAt 9, ahead 2 | poziomy, darmowa taśma od 9. zakupu (aktywny ok. 4,4 min), 2 płytki dodatkowe |
| Purchases.json | `level` przy zakupie | brak | 6 … 8,5e9 | cena 1. poziomu, z modelu |
| Purchases.json | rebirth.priceGrowth | 1,2 | 1,17 | przy 1,2 zwykły w przejściach 12–15 stał 300 s z wszystkimi poziomami na limicie |
| Levels.cost | wzrost z rebirth | — | brak | poziomy nie drożeją po rebirth, więc późniejsze przejścia się nie wydłużają |

Zmienione narzędzia i testy: `tools/balance.py` (sprawdzenie w `check.py`) gra z poziomami i dochodem ×1,8 (38 min, 12 zakupów w 10 min), `Quests/Pace.luau` liczy tempo zakupów z poziomami (bez premii, więc zadania „kup N” są łatwe, nie niemożliwe), `features_balance.luau` ma stary cennik jako stałą (sprawdza smakosza i Głodomora, nie ceny), soak gra cennikiem /1500 (sprawdza zapis i pieniądze, gracze losowi muszą dojść do rebirth). Nie sprawdzone: prawdziwa gra z panelem „Ulepsz” (robi PoziomyUI), czy ludzie kupują poziomy tak mądrze jak model, płytki dodatkowe w fullbalance (gracz modelu kupuje po kolei).

# Bilans: wszystkie premie naraz (stan sprzed poziomów, 13.12)
`python tools/fullbalance.py` czyta prawdziwe pliki (Purchases.json, FeatureConfig, Recipes/Config.json, PetConfig, SocialConfig, Settings, ShopCatalog, HolidayConfig, Quests/Config) i gra sześcioma graczami po 15 przejść (5 ziaren). `--set plik.klucz=wartość` sprawdza propozycję, `--quote-floor reset` włącza poprawkę paczek, `--runs 8 --seeds 2` jest szybsze.
Razem liczone: rebirth, Przepisy z mistrzostwem, towarzysze, album, znajomi, deszcz 2x (darmowy i płatny), napiwki, zadania, prezent i kalendarz, dochód pod nieobecność, przepustki 2x i VIP, paczki monet.

## Założenia o graczu (przyjęte zachowania, nie dane)
- Zwykły: zagląda do przycisków co 30 s, 8 s na zakup, obsługuje połowę smakoszy, przepisy wydaje po trochu we wszystko.
- Aktywny: zawsze przy przyciskach, 5 s na zakup, obsługuje każdego smakosza, przepisy po kolei (taśma, taniej, start).
- Ze znajomymi: jak aktywny, 3 znajomych cały czas. Głodomór nie napełnia się szybciej od liczby graczy.
- Płacący: od minuty 0 ma buty, kasę, 2x i VIP. Gdy na zakup czeka ponad 60 s, kupuje po jednym na przejście deszcz (i, tylko z `--packs`, małą i dużą paczkę). Co 2 min zagląda do sklepu, więc zapisuje wycenę. Wariant „od razu”: obie paczki zaraz po rebirth (sprawdza dziurę z wyceną).
- Raz dziennie: 20 min aktywnej gry przez 14 dni, dochód pod nieobecność (limit 2 h), prezent, kalendarz, 3 zadania w 10. minucie.
- Smakosz trafia w losowy z 24 gatunków. Każdy zaczyna z pustym albumem. Głodomór jest jeden na serwer i działa od minuty 0.
## Cele i wynik (stan wdrożony, `python tools/fullbalance.py`, paczki monet wyłączone)
| Cel | Przed | Teraz |
| --- | --- | --- |
| 1. rebirth zwykłego 30-40 min | 34,0 | 33,5 |
| Płacący (bez paczek) najkrócej ok. 7,5 min (średnia ziaren, margines 0,5) | 5,5 | 7,8 |
| Płacący szybszy od aktywnego ok. 2,5x (1. przejście / 15 przejść) | 3,39 / 2,16 | 2,62 / 2,48 |
| Wolny gracz czeka najwyżej 240 s (zwykły + 30 s wizyty) | 218 s | 247 s |
| Aktywny po 50 rebirth (analitycznie): przejście, czekanie | 2117 min, 13459 s | 24 min, 138 s |
| Największa liczba po 50 rebirth | 1,5e13 (0,17% z 2^53) | 2,65e12 (0,03%) |
| Największy łączny mnożnik: zwykły / płacący | 36x / 83x | 18,5x / 43x |
Paczki monet nie wchodzą w premierę. Z paczkami (`--packs`) płacący schodzi do 0,9-1,5 min na przejście, więc zostają wyłączone, dopóki się ich nie przestroi.
Udział premii w największym mnożniku (logarytmicznie): aktywny rebirth 53%, deszcz 23%, przepisy 18%, album 4%, towarzysze 3%; płacący rebirth 42%, przepustki 21%, deszcz 18%, przepisy 14%. Źródła monet: aktywny zbieranie 76% i napiwki 24%, wracający raz dziennie dochód pod nieobecność 81% (jedno przejście na dzień).
## Co znalazłem
- Rebirth (było +50%, teraz +27% do 16. rebirth) rósł wolniej niż ceny (x1,2): po 25. rebirth przejście trwa ponad godzinę, wolny gracz czeka na jeden zakup 10 min po 30. i 3,7 h po 50. rebirth.
- Album (było +20%, teraz +12%), towarzysze (było +16%, teraz +8%) i mistrzostwo były liczone osobno. Razem aktywny kończy przejścia 3-15 w 12-14 min zamiast w 15-30 min założonych przez Przepisy.
- Zapamiętana wycena paczki przeżywa rebirth: mała paczka (25 R$) zaraz po rebirth wypłaca szczyt poprzedniego przejścia, czyli całą fabrykę. Wycena liczy też stawkę z deszczem 2x i znajomymi. Naprawione: rebirth czyści wycenę, wycena bez deszczu i znajomych.
## Zmiany wdrożone (bez każdej jednej któryś cel pada)
| Plik | Klucz | Było | Ma być | Skutek |
| --- | --- | --- | --- | --- |
| src/shared/Purchases.json | rebirth.incomeBonus | 0.5 | 0.27 | przejścia 2-15 aktywnego 12-14 → 20-28 min |
| src/shared/Purchases.json | rebirth.rebirthCap (nowy) | brak | 16 | po 16. rebirth ceny i bonus stoją: 24 min zamiast 2117 |
| src/shared/Purchases.json | zakup 24, price | 450000000 | 360000000 | zwykły czeka 247 s zamiast 277 s |
| src/shared/PetConfig.luau | bonus | 0.02 | 0.01 | towarzysze maks. +8% zamiast +16% |
| src/shared/FeatureConfig.luau | pageBonus | 0.05 | 0.03 | album maks. +12% zamiast +20% |
| src/shared/Settings.luau | benefits.vip | 1.1 | 1.1 (bez zmiany, decyzja koordynatora) | przepustki 2,2x; płacący najkrócej 7,8 min zamiast 8 przy 2,0x |
| src/shared/ShopCatalog.luau | small / large enabled | brak | false | paczki zniknęły ze sklepu na premierę; minuty zostają 15 / 60, po powrocie ustawić 1 / 2 |
Kod (wdrożony): `Economy.rate`, `Economy.price` i `Pace.gaps` liczą z `min(rebirths, rebirthCap)`, tak samo `tools/balance.py`, `playtime.py`, `recipes_sim.py`, `fullbalance.py` i `tests/soak`. Licznik rebirth rośnie dalej (Złote Przepisy, odznaki, ranking). Rebirth czyści `quotes`, a wycena paczki liczy dochód bez deszczu i znajomych. Teksty z liczbami (rebirth, towarzysze, album) biorą je z konfiguracji; po 16. rebirth okno rebirth mówi, że dochód i ceny stoją, a rebirth daje Złote Przepisy. Nie sprawdzone: prawdziwa gra (to model), sesje dłuższe niż 4 h bez przerwy, wpływ rankingów.
