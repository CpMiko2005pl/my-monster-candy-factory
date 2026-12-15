# Sok (src/client/Juice)

API: `Juice.number(punkt, tekst, kolor)`, `Juice.coins(skąd, ile)`, `Juice.banner(tekst, kolor?)`, `Juice.shake(siła 0-1)`, `Juice.cheer(działka)`, `Juice.stats()`.
`punkt` to Vector3 (świat) albo Vector2 (ekran). Start: `Juice.start()` z `App/Interface.luau`. Haki w `Fx`: `collect`, `purchase`, `rebirth`, `setEffects`.
Pule: etykiety 12 (telefon 6), monety 24 (telefon 10). Rzeczy świata idą przez `Fx.stage` (te same pule co Fx).


## Stan 15.12

Klikanie i Niespodzianki pokazują własną kwotę. Sok nie nasłuchuje już zmian Coins, bo obejmują też inne wypłaty i mogą przyjść razem. Przy zbieraniu Guidance przekazuje spadek Amount jako trzeci argument Fx.collect. To różnica widoczna u klienta, więc przy opóźnieniu może pominąć ostatnią porcję produkcji. Zostaje jeden lot do środka Wallet.Icon, z dźwiękiem lądowania. Na telefonie łuk przechodzi poniżej menu. Baner zostawia wolne dolne rogi i podnosi się nad widoczny pasek ClicksGui.Meter.

Na własnej działce co 0,58 / 0,75 / 1,05 s (jakość 3 / 2 / 1) z widocznej kadzi unosi się para lub bąbel. Przed zakupem bąble pojawiają się przy przycisku. Co 4–6 s widoczny potwór dmucha gumę. Kula podąża za częścią Mouth, nie przestawia potwora. Poza zasięgiem Quality i po wyłączeniu efektów nowe kule nie powstają. Wszystkie korzystają z istniejącej puli Fx.Parts.

### Próby w Studio

- Arkusze lokalne w `.agenci/zrzuty/sok/` to `before/sheet.jpg`, `pc/sheet.jpg` i `phone/sheet.jpg`. Pierwsze trzy rzędy pokazują zbieranie, serię trzech zakupów i rebirth po 0,15 / 0,45 / 0,90 s. Skrypty `.agenci/sok/run.py` i `s_*.luau` wywołują efekty w trybie ręcznym Fx na pełnej fabryce. Nie przechodzą gospodarki od zera. W pierwszej próbie kamera zmieniała się między wywołaniem a zrzutem, więc pozycje oceniamy na końcowych arkuszach.
- PC 1450×764 i symulator Samsung Galaxy A06 705×338. Próba `verify.luau` naśladuje trafienie przez Juice.number i zmianę Coins, liczy etykiety po 0,35 s we wszystkich JuiceGui (skrypt Studio ma osobny moduł). W obu próbach jedna kwota za trafienie i jedna za stos. Najmniejsza odległość środka lecącej monety od środka ikony wyniosła 0,00 px. Po 500 wywołaniach do puli wróciły wszystkie etykiety i monety, 12/24 na PC i 6/10 na telefonie.
- Ruch bez ręcznego wywoływania efektu w 90/90 próbkach na każdym ekranie, najwyżej 4 kule naraz. Gumę wykryto w 29 próbkach PC i 31 na telefonie. Logi `.agenci/sok/pc.txt` i `.agenci/sok/phone.txt`. Zbliżenia słabo pokazują gumę, bo klienci idą dalej przy zatrzymanym zegarze Fx. Na telefonie tablica przycisku nadal nachodzi na cel pod portfelem.
- Testy Lune w `tests/juice.luau`, `tests/juice_layout.luau` i `tests/juice_motion.luau` obejmują pule, tempo, języki, układ i przebieg animacji.

### Pomiar

`python tools/perf.py Sok sok_base 6 level2` oraz `python tools/perf.py Sok sok_pc 6 level2`. Wyniki w `.agenci/Wydajnosc/` pod tymi samymi nazwami z rozszerzeniem json.

| Widok działki, 6 fabryk | Przed | Po |
| --- | ---: | ---: |
| Skrypty klienta, ms/klatkę | 4,09 | 3,96 |
| Juice, ms/klatkę | 0,02 | 0,22 |
| Fx, ms/klatkę | 0,08 | 0,16 |
| Ruchome części | 558 | 586 |
| Wywołania rysowania | 194 | 199 |

Między próbami zmieniały się również dekoracje i inne moduły. Różnicy całości nie można przypisać samemu Sokowi. Brakuje pomiaru na fizycznym telefonie i próby z prawdziwym dotknięciem maszyny podczas zbierania.
