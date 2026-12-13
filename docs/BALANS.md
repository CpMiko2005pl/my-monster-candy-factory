# Bilans: wszystkie premie naraz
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
