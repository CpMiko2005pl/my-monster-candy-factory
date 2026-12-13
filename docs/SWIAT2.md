# Świat 2: Lodowa Kraina (na po premierze, niewpięte)

## W jednym zdaniu
Wchodzisz do wielkiej zamrażarki na placu i po drugiej stronie prowadzisz nową fabrykę, w której toczysz kule śniegu, karmisz nimi piec i lepisz z nich bałwany.

## Wejście
- Otwiera się po **5. nowej recepturze** w pierwszym świecie (ok. 2 godziny aktywnej gry). Do tego czasu zamrażarka stoi oblodzona i pokazuje „2/5”, więc dziecko wie, na co czeka.
- Wchodzi się pieszo w otwarte drzwi. Wraca się drugimi drzwiami: to piekarnik. Przejście działa w obie strony, ile razy się chce, za darmo.
- Ten sam serwer i ten sam numer działki, więc znajomi są dalej razem. Fabryka, w której Cię nie ma, pracuje na 25%, najwyżej przez 2 godziny (jak dochód pod nieobecność).
- Nowa waluta: **śnieżne monety**. Zaczynasz od zera, liczby są znów małe i czytelne, a bogactwo z pierwszego świata nie psuje zabawy.

## Nowa czynność: toczenie kuli
1. Przed fabryką leży zaspa. Wchodzisz na nią i przed Tobą pojawia się mała kulka.
2. Idziesz, kula rośnie. Im większa, tym lepiej. Żadnych przycisków.
3. Wtaczasz ją w **Piecucha**, gadający piec przy taśmie. Piecuch ją połyka, chucha parą i wypluwa śnieżne monety (duża kula = 10 s dochodu).
4. Każda oddana kula dokłada się też do **bałwana** obok. Gdy jest gotowy, ożywa, kłania się i zostaje przy fabryce.
Śnieg odrasta w ok. 25 s. Kto nie chce toczyć, i tak przejdzie świat, tylko wolniej.

Bałwanów jest 20, każdy inny i zawsze w tej samej, jawnej kolejności: od Marchewy, przez Do Góry Nogami, Roztapialskiego, Zimnego Kaktusa i Hrabiego Zimnulę, po „Wcale Nie Yeti” i Złotego. Każdy daje +1% dochodu w Lodowej Krainie.

## Smaki i reakcje
| Maszyna | Reakcja potwora |
| --- | --- |
| Śnieżny Rożek | mrozi mu mózg: oczy w zez, zęby szczękają |
| Gorące Kakao | z błogą miną rozpływa się w kałużę i wyskakuje z powrotem |
| Pieprzna Śnieżynka | kicha tak mocno, że odjeżdża do tyłu |
| Śliski Sopel | nogi mu się rozjeżdżają, kręci się na brzuchu jak krążek |
| Pingwinia Guma | drepcze na boki jak pingwin i pada na brzuch |
| Karmelowa Kula | zwija się i robi fikołki |
| Lizak Zorza | tańczy i mieni się kolorami |
| Trufla Yeti | rośnie, puszy się, ryczy… i wychodzi ciche „pii” |

## 24 zakupy
Śnieżny Rożek, Okienko Igloo, Puszek Śniegowy, Gorące Kakao, Lodowe Ściany, Pieprzna Śnieżynka, Gwiazdkowa Sypaczka, Okienko Sanki, Śliski Sopel, Dach z Czapą Śniegu, Kakaowa Kąpiel, Pingwinia Guma, Ciepła Chatka, Pakowarka w Czapki, Karmelowa Kula, Oszronione Sosny, Pomocnicy Yeti, Lizak Zorza, Taśma na Łyżwach, Wieża Śnieżnej Kuli, Trufla Yeti, Pałacowe Okienko, Łuk Zorzy, Parowy Gejzer.

## Powiązania
- **Rebirth**: liczony **osobno** w każdym świecie. Zimowa receptura nie zmienia fabryki, cen ani premii pierwszego świata i odwrotnie.
- **Limit rebirth**: też **osobny**. Każdy świat ma własny `rebirthCap` (tu i tam 16, +27% dochodu, ceny ×1,2). 16 receptur w pierwszym świecie nie zużywa limitu zimowego. Po limicie licznik rośnie dalej i daje przepisy, a ceny i dochód stoją.
- **Złote Przepisy**: jedyna rzecz liczona **wspólnie**: należą się za sumę receptur z obu światów (razem z mistrzostwem), bez limitu 16. Dochodzą 3 ulepszenia kuli. W pierwszym przejściu premie ze świata 1 (przepisy, album, towarzysze) są **zamarznięte** i odmarzają po pierwszej zimowej recepturze, żeby nikt nie przeskoczył nowości.
- **Album**: 2 nowe strony, 12 zimowych potworów, każda pełna strona +3% w obu światach.
- **Towarzysze**: 4 nowi (5 zakupów tutaj, 1. i 3. zimowa receptura, 6 bałwanów), po +1%.
- **Głodomór**: oba światy karmią ten sam brzuch. Na środku krainy stoi Wielki Bałwan, który rośnie razem z nim, a deszcz cukierków pada wszędzie.

## Uczciwość
Całość za darmo, zero losowań za pieniądze, nowych przepustek ani odliczań. Bez nowych płatnych rzeczy w tym projekcie.

## Liczby (`python tools/worlds_sim.py`, model, nie prawdziwa gra)
Ceny: `src/shared/Worlds/Ice/Purchases.json` (układ jak w świecie 1), reszta: `World.json` obok.
„Nowość” to coś zdobytego pierwszy raz: zakup, potwór, bałwan, zwierzak, wygląd albo przepis. Po każdej liczymy najwyżej 15 minut, więc samo czekanie nie podbija wyniku. Powtórki fabryki się nie liczą.

| | aktywny | zwykły |
| --- | --- | --- |
| Zamrażarka otwiera się po | 1,9 h | 2,4 h |
| Nowości w Lodowej Krainie | **3,7 h** (72 rzeczy) | **5,9 h** |
| Najdłużej bez żadnej nowości | 15 min | 45 min |
| Pierwsze przejście | 28 min | 36 min |
| Kolejne przejścia | 12–18 min | 20–36 min |
| Najdłużej bez zakupu w pierwszym przejściu | 2:34 | 3:38 |
| Świat 1 tą samą miarą | 7,7 h | 8,3 h |

- Liczone na balansie z 13.12 (rebirth +27%, limit 16, towarzysz +1%, strona albumu +3%, bez paczek monet). Te liczby symulacja czyta z plików gry.
- Bez żadnych premii (bez kul, napiwków i deszczu) pierwsze przejście trwa 48 min, a najdłuższe czekanie 3:50.
- Razem z pierwszym światem wychodzi ok. **11 h** nowości u aktywnego i **14 h** u zwykłego gracza. To nie jest jeszcze 30 h.
- Do 30 h trzeba świata 1 i **7 takich światów** (aktywny) albo **4** (zwykły). Samymi światami to drogo: jeden to ok. 60 nowych modeli.
- Najtańsze godziny dają kolekcje z własną czynnością. Zakupy kończą się po pół godzinie, a od drugiej godziny nowości to głównie bałwany. Świat 3 warto zacząć od takiej kolekcji.
- Nowe strony i zwierzaki działają też w świecie 1 (razem najwyżej +6% i +4%), więc przed wpięciem trzeba jeszcze raz puścić `tools/fullbalance.py`.
- Miara dla świata 1 jest łagodniejsza niż wcześniejsze „ok. 5 h”, bo liczy też rzadkie ostatnie poziomy przepisów.
