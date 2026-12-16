# Wydajność

Pomiar: `python tools/perf.py <imię> <etykieta> 6 [level1|level2|level3]` po `reload` i `play`. Dzieli czas skryptów na moduły (ScriptProfilerService), liczy wywołania rysowania i ruszające się części.
**Nie patrz na klatki w Studio.** Okno bez fokusu dostaje stałe 66,7 ms na klatkę (15 kl./s), także przy jednej fabryce. Stąd wzięło się 14,8 kl./s.

| 6 pełnych fabryk, widok z działki | przed | poziom 3 (komputer) | poziom 2 (telefon) | poziom 1 (słaby telefon) |
| --- | --- | --- | --- | --- |
| skrypty klienta, ms na klatkę | 6,28 | 4,24 | 3,68 | 3,02 |
| w tym skrypty samego Robloxa | 0,79 | 0,69 | 0,63 | 0,60 |
| części ruszane w klatce | 881 | 676 | 550 | 434 |
| wywołania rysowania | 205 | 198 | 198 | 194 |
| trójkąty (tys., waha się z klientami) | 388 | 395 | 363 | 325 |

Moduły przed → poziom 3 (ms): Monsters 2,42 → 1,56, FactoryFx 1,11 → 1,09, WorldFx 0,65 → 0,03 (Głodomór poza ekranem stoi), Holiday 0,58 → 0,40, Guide 0,42 → 0,16. Serwer: 0,03 ms.
Symulowany telefon w Studio: start na poziomie 2, skrypty 3,19 ms. Obiekty w świecie co minutę przy 6 fabrykach: 9284, 9590, 9661, 9633, 9519 (4 minuty, bez wzrostu).
Jedna fabryka: 4,64 ms i 195 wywołań, czyli sąsiedzi prawie nic nie dokładają. Pomiary różnią się między próbami o kilkanaście procent, bo na komputerze pracuje wiele programów.

## Jak działa `src/client/Quality`
- Start: ekran dotykowy 2, reszta 3. Średnia klatka dłuższa niż 24 ms przez 6 s obniża poziom, 40 s płynnej gry podnosi, ale nigdy do poziomu, który już zawiódł. W Studio poziom się nie zmienia sam, ustawia go lokalny atrybut `workspace.QualityLevel`.
- `Quality.interval(camera, pozycja, promień)`: co ile sekund ruszać rzecz, 0 co klatkę, nil poza ekranem. `Quality.guests(n)`: ilu klientów pokazać (100%, 60%, 35%).
- Poziom 1 wyłącza też cienie, poświatę i lampy na mapie. Obraz jest wtedy jaśniejszy i bardziej płaski.

## Sprawdzone i odrzucone
- Scalanie brył i ukrywanie modułów: ukrycie całych fabryk (2604 części) zmienia liczbę wywołań o ok. 15, bo silnik sam grupuje jednakowe bryły.
- Chowanie drobnych odległych części: 1954 ukryte dają 10% mniej trójkątów i tyle samo wywołań.
- StreamingEnabled: wyłączone. Mapa to ok. 5700 części, a moduły trzymają odwołania do wszystkich działek.

## Pomiar 16.12 (po Akcji: poziomy, klikanie, Szał, niespodzianki, zabawki, prezenty, rebirth)
Jedna sesja Studio, 6 pełnych fabryk, okno z fokusem (16,7 ms), więc ms na klatkę porównywalne tylko w tej tabeli. Pliki: `.agenci/Wydajnosc/po1.json`, `po2.json`, `po3.json`.

| 6 fabryk, widok z działki | poziom 3 | poziom 2 | poziom 1 |
| --- | --- | --- | --- |
| skrypty klienta, ms na klatkę | 4,09 | 2,88 | 1,85 |
| części ruszane w klatce | 675 | 457 | 126 |
| wywołania rysowania / trójkąty | 221 / 425 tys. | 220 / 395 tys. | 376 / 467 tys. (pomiar pierwszy, inni klienci) |
| serwer, ms na klatkę | 0,06 | 0,06 | 0,04 |

Instancji ok. 73–74 tys., części ok. 7,1 tys. (FactoryArt 2604, World 1200, działki 684, FactoryFx do 626, klienci do 535, Holiday 350, zabawki 211). Pamięć Studio ok. 2,9 GB (z edytorem, nie miara telefonu). Sieć w spoczynku: 32 RemoteEventy, w 3 s ciszy prawie nic nie leci (Surprise 0,3/s); atrybuty Hunger, Amount i Coins w tej próbie się nie zmieniały, bo fabryki wypełnia skrypt bez właścicieli. Ruch przy prawdziwej grze liczy teraz `churn` w `tools/perf.py`, do zmierzenia przy 6 graczach.
Najdroższe u klienta: FactoryFx (BulkMoveTo 1,00 ms na poziomie 3), Monsters (BulkMoveTo 0,69 i apply 0,42), potem Guide, Holiday, Plot. Razem nowe rzeczy z Akcji mieszczą się w budżecie 1,5 ms na poziomie 1 (całość 1,85 ms ze starymi modułami i Robloxem 0,38).

## Poprawki 16.12 (Wydajność)
- `Quality.scale(n)` i `Quality.particles()`: poziom 2 pokazuje 60% dekoracji i połowę cząstek, poziom 1 to 35% i zero cząstek (`Pace.scale`, `Pace.particles`, test `tests/quality.luau`). `dress` stosuje to do wszystkich ParticleEmitterów od razu przy starcie i zmianie poziomu; od tury 2 emitery powstałe później dostają ustawienia od razu po wejściu do workspace.
- `Candies` (zapasowa taśma): wcześniej co klatkę ruszała do 16 cukierków na fabrykę, także poza ekranem. Teraz pyta `Quality.interval`, skaluje liczbę i rusza przez BulkMoveTo.
- `WorldFx/Rain`: bufory części i RaycastParams używane ponownie (wcześniej nowe tabele co krok i nowe parametry co start kropli), liczba kropli 84 → 51 (tel.) → 30 (słaby tel.).
- `Holiday`: śnieg skalowany poziomem (20 → 12 → 7 płatków).
- `Pets`: zwierzak poza ekranem nie robi raycastu ani pozy; dalekie dalej co najwyżej 15 razy na sekundę.
- `tools/perf.py`: nowy pomiar `churn` (RemoteEventy i zmiany atrybutów na sekundę u klienta).

## Uwagi dla właścicieli (nie ruszałem ich modułów)
- Jasno (Clicks, Levels, Guide, Feed): Guide.Pad ustawia CFrame co klatkę (0,03–0,04 ms); Levels ma jedyny błąd lint w repo (`Panel.luau:109`); pętle Heartbeat w Clicks i Feed warto przepuścić przez `Quality.interval` dla rzeczy poza ekranem.
- Drobne (Gifts, Toys): Toys Heartbeat kosztuje 0,04 ms stale, także bez zabawek na ekranie; `ToysLocal` to 211 części.
- Serwer (Runtime, plik wspólny i zajęty): `step` ustawia `Hunger` co 0,1 s i po deszczu wielokrotnie `RainBy` na tę samą wartość. Propozycja: zapisywać Hunger po zaokrągleniu do 0,005 i tylko przy zmianie, a RainBy czyścić raz.
- Wszyscy: u klienta są 22 pętle PreRender i Heartbeat. Każda nowa ma pytać `Quality.interval` i `Quality.scale`, inaczej poziom 1 przestaje pomagać.

## Tura 2, 16.12 (FactoryFx i Monsters)
Ta sama sesja pomiarowa przed i po, 6 pełnych fabryk. Pliki: `.agenci/Wydajnosc/przed3.json`, `przed2.json`, `po3b.json`, `po2b.json`, `stres3.json`, `telefon2b.json`.

| 6 fabryk, widok z działki | przed | po |
| --- | --- | --- |
| poziom 3, skrypty klienta ms | 5,11 | 2,81 |
| w tym FactoryFx / Monsters ms | 1,73 / 1,94 | 0,85 / 0,84 |
| poziom 2, skrypty klienta ms | 2,98 | 1,75 |
| części ruszane (działka / środek) | 670 / 880 | 506 / 667 (pomiar pośredni, przed krokiem co drugą klatkę) |

- Bliska fabryka rysuje się co drugą klatkę (`Pose.NEAR` 0,02 s; krok taśmy to 1/3 studa), sąsiedzi rzadziej niż dawniej (50/100/180/260 studów). Potwory: poza ekranem idą i kończą akcje, ale nic nie jest wypychane do silnika; dalej niż 80 studów rusza się tylko sylwetka (bez źrenic, błysków, policzków, kłów i języka); dalej niż 15 studów animacja co drugą klatkę, idące i jedzące co najwyżej co 0,06 s. Progi `Pace` dla wszystkich modułów są ostrzejsze (poziom 3: 50/100/190).
- `Enum.BulkMoveMode.FireNone` w silniku nie istnieje (sprawdzone w Studio); Batch, Monsters i Candies biorą go przez `pcall` z powrotem do `FireCFrameChanged`, więc dziś działa stary tryb, a zysk jest z mniejszej liczby ruchów, nie z trybu.
- Emitery cząstek powstałe po starcie dostają ustawienia poziomu od razu (`workspace.DescendantAdded` w `Quality`, baza w rejestrze, czysty `Pace.emitter` z testem). Na żywo: nowy emiter Rate 20 na poziomie 2 ma 10, na 1 jest wyłączony, po powrocie na 3 znowu 20.
- Scenariusz Szał + deszcz + piniata naraz (atrybuty i prawdziwy RemoteEvent `Surprise`, bo `studio.py luau` działa we własnym stanie modułów i `Clicks.fever` z niego nie sięga żywej gry): poziom 3 dalej 2,80 ms (deszcz dokłada WorldFx 0,24). Dowód w interfejsie: `.agenci/zrzuty/wydajnosc/stres_pc.png`.
- Telefon: symulator iPhone XR (896×414) przez `.agenci/koord/phone.luau`, poziom 2: 2,01–2,14 ms (w tym naturalne Niespodzianki 0,11 i rdzeń dotykowy Robloxa); ten sam poziom w oknie komputera 1,75 ms. Zrzut `.agenci/zrzuty/wydajnosc/telefon_po.png`: fabryki i potwory wyglądają jak przedtem, nic ważnego pod joystickiem ani skokiem.

## Czego nie wiadomo bez telefonu
Liczba klatek, nagrzewanie, pamięć i czas karty graficznej. Cienie w Studio nie były rysowane (0 wywołań), więc ich koszt jest nieznany. Próg 24 ms i podział na poziomy to założenia. Pierwsza próba: średni telefon, 6 pełnych fabryk, 10 minut, F9 lub MicroProfiler.
