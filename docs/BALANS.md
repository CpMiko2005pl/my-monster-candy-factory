# Bilans: wszystkie premie naraz
`python tools/fullbalance.py` czyta prawdziwe pliki (Purchases.json, FeatureConfig, Recipes/Config.json, PetConfig, SocialConfig, Settings, ShopCatalog, HolidayConfig, Quests/Config) i gra sześcioma graczami po 15 przejść (5 ziaren). `--set plik.klucz=wartość` sprawdza propozycję, `--quote-floor reset` włącza poprawkę paczek, `--runs 8 --seeds 2` jest szybsze.
Razem liczone: rebirth, Przepisy z mistrzostwem, towarzysze, album, znajomi, deszcz 2x (darmowy i płatny), napiwki, zadania, prezent i kalendarz, dochód pod nieobecność, przepustki 2x i VIP, paczki monet.

## Założenia o graczu (przyjęte zachowania, nie dane)
- Zwykły: zagląda do przycisków co 30 s, 8 s na zakup, obsługuje połowę smakoszy, przepisy wydaje po trochu we wszystko.
- Aktywny: zawsze przy przyciskach, 5 s na zakup, obsługuje każdego smakosza, przepisy po kolei (taśma, taniej, start).
- Ze znajomymi: jak aktywny, 3 znajomych cały czas. Głodomór nie napełnia się szybciej od liczby graczy.
- Płacący: od minuty 0 ma buty, kasę, 2x i VIP. Gdy na zakup czeka ponad 60 s, kupuje po jednym na przejście deszcz, małą i dużą paczkę (153 R$ na przejście). Co 2 min zagląda do sklepu, więc zapisuje wycenę. Wariant „od razu”: obie paczki zaraz po rebirth (sprawdza dziurę z wyceną).
- Raz dziennie: 20 min aktywnej gry przez 14 dni, dochód pod nieobecność (limit 2 h), prezent, kalendarz, 3 zadania w 10. minucie.
- Smakosz trafia w losowy z 24 gatunków. Każdy zaczyna z pustym albumem. Głodomór jest jeden na serwer i działa od minuty 0.
## Cele i wynik (przed → po zmianach z tabeli niżej)
| Cel | Przed | Po |
| --- | --- | --- |
| 1. rebirth zwykłego 30-40 min | 34,0 | 33,5 |
| Płacący najkrócej 8 min (średnia ziaren, margines 0,5) | 5,5 | 8,0 |
| Płacący szybszy od aktywnego ok. 2,5x (1. przejście / 15 przejść) | 3,39 / 2,16 | 2,72 / 2,53 |
| Wolny gracz czeka najwyżej 240 s (zwykły + 30 s wizyty) | 218 s | 247 s |
| Aktywny po 50 rebirth (analitycznie): przejście, czekanie | 2117 min, 13459 s | 24 min, 138 s |
| Największa liczba po 50 rebirth | 1,5e13 (0,17% z 2^53) | 2,4e12 (0,03%) |
| Płacący z paczkami od razu po rebirth: przejście | 0,9-1,5 min | 10-14 min |
| Największy łączny mnożnik: zwykły / płacący | 36x / 83x | 19x / 39x |
Udział premii w największym mnożniku (logarytmicznie, po zmianach): aktywny rebirth 53%, deszcz 23%, przepisy 18%, album 4%, towarzysze 3%; płacący rebirth 43%, przepustki 19%, deszcz 19%, przepisy 14%. Źródła monet: aktywny zbieranie 76% i napiwki 24%, płacący paczki 26%, wracający raz dziennie dochód pod nieobecność 81% (jedno przejście na dzień).
## Co znalazłem
- Rebirth (+50%) rósł wolniej niż ceny (x1,2): po 25. rebirth przejście trwa ponad godzinę, wolny gracz czeka na jeden zakup 10 min po 30. i 3,7 h po 50. rebirth.
- Album (+20%), towarzysze (+16%) i mistrzostwo były liczone osobno. Razem aktywny kończy przejścia 3-15 w 12-14 min zamiast w 15-30 min założonych przez Przepisy.
- Zapamiętana wycena paczki przeżywa rebirth: mała paczka (25 R$) zaraz po rebirth wypłaca szczyt poprzedniego przejścia, czyli całą fabrykę. Wycena liczy też stawkę z deszczem 2x i znajomymi. Zgłoszone Serwerowi.
## Zmiany, które razem spełniają cele (bez każdej jednej któryś cel pada)
| Plik | Klucz | Było | Ma być | Skutek |
| --- | --- | --- | --- | --- |
| src/shared/Purchases.json | rebirth.incomeBonus | 0.5 | 0.27 | przejścia 2-15 aktywnego 12-14 → 20-28 min |
| src/shared/Purchases.json | rebirth.rebirthCap (nowy) | brak | 16 | po 16. rebirth ceny i bonus stoją: 24 min zamiast 2117 |
| src/shared/Purchases.json | zakup 24, price | 450000000 | 360000000 | zwykły czeka 247 s zamiast 277 s |
| src/shared/PetConfig.luau | bonus | 0.02 | 0.01 | towarzysze maks. +8% zamiast +16% |
| src/shared/FeatureConfig.luau | pageBonus | 0.05 | 0.03 | album maks. +12% zamiast +20% |
| src/shared/Settings.luau | benefits.vip | 1.1 | 1.0 | przepustki 2,0x zamiast 2,2x |
| src/shared/ShopCatalog.luau | small / large minutes | 15 / 60 | 1 / 2 | późna paczka nie kończy reszty przejścia |
Kod: `Economy.rate`, `Economy.price`, `Pace.gaps` liczą z `min(rebirths, rebirthCap)`; Receipts czyści `quotes` po rebirth. Bez kodu tabela się nie zgadza. Po zmianach poprawić DESIGN.md (rebirth +27%, paczki 1/2 min, VIP bez dochodu). Nie sprawdzone: prawdziwa gra (to model), sesje dłuższe niż 4 h bez przerwy, wpływ rankingów.
