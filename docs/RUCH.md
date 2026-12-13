# Ruch fabryki i cukierki

Klient podłącza to w `App/Factories.attach`: `scope.add(FactoryFx.attach(m).destroy)`. `src/client/Candies.luau` jest już zbędny.
- `attach(Factory)` sam śledzi zakupy, usunięcia i zmianę wyglądu. Nowy model rusza po 1,1 s, żeby nie przeszkadzać `Fx` w wyskakiwaniu.
- `destroy` można wołać wielokrotnie. Przywraca położenie, rozmiar i kolor części. Drugie `attach` na tej samej fabryce przejmuje ją po pierwszym. Ostatni uchwyt zatrzymuje pętlę i usuwa pulę.
- Serwerowe Pad, Pile, Coin i Belt nie są ruszane. Wszystko dzieje się lokalnie.
- `FactoryFx.stats()` podaje czas pętli w ms, liczbę cukierków i ruszonych części.

Każda maszyna wypluwa cukierka swojego smaku w osobne miejsce na taśmie, więc cukierki się nie zderzają. Ulepszenie pojawia się dopiero pod bramką, która wtedy błyska. Układ i tempo: `FactoryFx/Line.luau`.
Odległość kamery: do 72 studów pełny ruch co klatkę, do 145 bez mrugania, pary i drobiazgów 22 razy na sekundę, do 260 same cukierki 9 razy na sekundę, dalej lub za plecami nic.
Na ekranie dotykowym i poniżej ok. 45 klatek na sekundę maszyny odświeżają się na zmianę, co drugą klatkę.
Pomiar w Studio na PC (6 pełnych fabryk): pętla średnio 1,0 ms, najwyżej 2,6 ms. Na telefonie nie mierzono.

`CandyArt.create(smak, ulepszenia)` zwraca zakotwiczony Model stojący na swoim punkcie (`PivotTo`, `ScaleTo`), na przykład dla klientów lub interfejsu.
Smaki jak w `FeatureConfig.flavors` albo id maszyny. Ulepszenia: `glaze`, `sprinkles`, `chocolate`, `gift`, `rainbow` albo id z `Purchases.json`.
Kształt ma najwyżej 4 bryły, pełny zestaw ulepszeń najwyżej 17. Przepisy: `CandyArt/Recipes.luau`, test: `tests/candy_art.luau`.
