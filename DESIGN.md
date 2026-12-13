# My Monster Candy Factory: projekt gry

## Temat i dlaczego ten
Prowadzisz fabrykę słodyczy dla potworów, a każdy smak robi z klientem coś śmiesznego: po chili zieje ogniem, po napoju gazowanym puchnie i odlatuje.
Gry typu „My … Factory” właśnie rosną (13.12.2026: My Cookie Factory 12 tys. graczy naraz), ale żadna znaleziona gra nie łączy fabryki z potworami i ich reakcjami.
Reakcja jest zrozumiała bez czytania, dobrze wygląda na miniaturze i w krótkim filmie, a my zrobimy ją z własnych prostych brył.

## Pętla gry
1. Maszyna robi cukierki, taśma wiezie je przez ulepszacze.
2. Potwory przy okienku jedzą, reagują i płacą. Monety rosną na stosie.
3. Gracz wchodzi na stos, zbiera monety i staje na kolejnym przycisku zakupu.
4. Nowa rzecz wyskakuje z efektem i dźwiękiem, fabryka widocznie rośnie.
5. Na końcu rebirth („Nowa receptura”): fabryka od zera, dochód na stałe wyższy.

Zajęcie dla aktywnych: co ok. 45 s przychodzi **smakosz** z zamówieniem. Obsłużenie go kliknięciem daje napiwek wart ok. 10 s dochodu. Zamówienie tworzy i rozlicza serwer.

## Smaki i reakcje
| Smak | Reakcja potwora |
| --- | --- |
| Truskawka | podskakuje, serduszka |
| Kwaśna limonka | twarz zapada się do środka |
| Chili | zieje ogniem |
| Napój gazowany | puchnie i odlatuje |
| Lodowa mięta | zamarza w kostce lodu |
| Galaretka | trzęsie się i odbija |
| Grom | futro staje dęba, iskry |
| Galaktyka | świeci gwiazdami |

## Wspólna rzecz na środku mapy: Wielki Głodomór
Serwer ma 6 działek wokół olbrzymiego potwora. Sprzedaż wszystkich fabryk zapełnia jego brzuch. Gdy jest pełny, beka deszczem cukierków i cały serwer ma 2x dochód przez 2 minuty. Daje to powód, by grać ze znajomymi.

## Pierwsze 10 minut
| Minuta | Co się dzieje |
| --- | --- |
| 0:00 | Gracz stoi przed swoją działką, strzałka prowadzi do darmowej maszyny. |
| 0:10 | Pierwsze monety i drugi zakup. Żadnych okienek i ofert. |
| 0:50 | Druga maszyna: pierwsza reakcja „kwaśna mina”. |
| 2:30 | Chili: potwór zieje ogniem. Pierwszy moment wart nagrania. |
| 4:30 | Dach i neon z nazwą fabryki. |
| 5:30 | Napój gazowany: klienci odlatują. |
| 8:30 | Lodowa mięta. Razem 12 zakupów w 10 minut. |

## Zakupy i rebirth
Źródłem prawdy jest `src/shared/Purchases.json` (24 zakupy). `python tools/balance.py` liczy z niego czasy:
- najdłuższe czekanie na jeden zakup w pierwszym przejściu: ok. 4 min,
- pierwszy rebirth po ok. 42 min bez żadnych bonusów, a z napiwkami i Głodomorem (`python tools/fullbalance.py`) po ok. 29 min u aktywnego i 34 min u zwykłego gracza,
- rebirth daje +27% dochodu podstawowego (`rebirth.incomeBonus`), a ceny rosną 1,2 raza. Liczą się tylko pierwsze 16 rebirth (`rebirth.rebirthCap`): dalej dochód i ceny stoją (przejście ok. 24 min, najdłuższe czekanie ok. 2,3 min), a każdy kolejny rebirth daje Złote Przepisy,
- okno rebirth podaje te liczby z konfiguracji, a po 16. rebirth mówi, że dochód i ceny już się nie zmieniają.

To wynik modelu. Trzeba go potwierdzić prawdziwą grą.

## Powody, by wrócić
- Album potworów: 24 gatunki, każda pełna strona daje +3% dochodu (`pageBonus`). Towarzysze: +1% za każdego (`PetConfig.bonus`).
- Prezent dzienny o stałej, jawnej zawartości. Przerwa nie zeruje postępu.
- Dochód pod nieobecność: 25% stawki, najwyżej 2 godziny.
- Wygląd fabryki zmienia się po 1., 3. i 5. rebirth.

## Na czym zarabia
Ceny startowe w Robuxach, do sprawdzenia testami po publikacji.

| Przepustka (na stałe) | Cena | Co daje |
| --- | --- | --- |
| Szybkie buty | 79 | szybsze bieganie |
| Automatyczna kasa | 149 | monety zbierają się same |
| 2x monety | 199 | podwójny dochód |
| VIP | 249 | złota taśma, znacznik, +10% dochodu |
| Wygląd: Nawiedzona, Lodowa | 299 | nowy wygląd całej fabryki |
| Wygląd: Galaktyczna | 399 | jw., z efektami |

| Produkt (wielokrotny) | Cena | Co daje |
| --- | --- | --- |
| Mała / duża paczka monet | 25 / 79 | **wyłączone na premierę** (`enabled = false` w ShopCatalog): niewidoczne, bez wyceny, serwer nie przyjmuje paragonu. Kod zostaje |
| Deszcz cukierków dla serwera | 49 | 2x dla wszystkich na 2 min, z podpisem fundatora |

Najbardziej liczymy na wyglądy (widać je u sąsiadów), automatyczną kasę (realna wygoda) i deszcz cukierków (miły gest dla wszystkich).

### Uczciwość wobec dzieci
- Żadnych skrzynek, kół ani innych płatnych losowań.
- Żadnych fałszywych odliczań, „ostatniej szansy” ani udawanych przecen.
- Okno zakupu otwiera się tylko po kliknięciu gracza w sklepie. W pierwszych 10 minutach gra o sklepie nie mówi.
- Cena i dokładna zawartość są zawsze widoczne. Grę da się przejść w całości bez płacenia.
- Nie zawstydzamy niepłacących i nie blokujemy postępu, by sprzedać obejście.

## Wygląd
Cukierkowy wieczór: ciepłe światło, zaokrąglone bryły, gładkie tworzywa i neonowe akcenty. Kolory: fiolet `#965AEB`, róż `#FF6FB5`, mięta `#5FE3B4`, krem `#FFF1DC`, ciemny granat `#2A2350`. Potwory mają duże oczy i jeden wyraźny szczegół sylwetki.

## Język
Teksty w grze po angielsku, z polskim tłumaczeniem.
