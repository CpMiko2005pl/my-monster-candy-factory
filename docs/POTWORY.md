# Potwory: jak użyć modułu

Moduł kliencki `src/client/Monsters` (ModuleScript pod skryptem `Client`). Potwory są tylko obrazem: serwer o nich nie wie.

```lua
local Monsters = require(script.Monsters)          -- z init.client.luau
local h = Monsters.create("gumball", workspace, CFrame.lookAt(punktNaPodlodze, punktNaPodlodze + kierunek))
task.wait(h:walkTo(okienko))                       -- zwraca czas dojścia w sekundach
local czas = h:eat("chili")                         -- cała reakcja, zwraca 1,5–3 s
h:idle()                                            -- przerywa ruch i reakcję
h:destroy()
```

- `cframe` to punkt na podłodze pod stopami, `LookVector` to kierunek patrzenia. Uchwyt: `model`, `species`, `walkTo`, `eat`, `idle`, `destroy`. Działa też zapis z kropką (`h.eat("chili")`).
- Gatunki: `src/shared/MonsterSpecies.luau` (`list` z 24 wpisami: `id`, `name`, `page` 1–4, `slot` 1–6, `body`, `eyes`, `detail`, trzy kolory hex; `pages` to nazwy stron albumu). Nieznany gatunek kończy się błędem.
- Smaki: `strawberry, lime, chili, fizzy, mint, jelly, thunder, galaxy`. Czasy, kolor cukierka i moment szczytu (`peak`) są w `Monsters/Flavors.luau`. Nieznany smak daje ostrzeżenie i zwraca 0.
- `eat` zatrzymuje chód, `walkTo` przerywa reakcję. Każda reakcja: cukierek leci do buzi, chrup, żucie, przygotowanie, przesada, powrót do spokoju.
- Podgląd i testy: `Monsters.setTimeScale(0)` zamraża wszystko, `Monsters.step(dt)` przesuwa czas ręcznie, `Monsters.stats()` podaje liczbę części i koszt klatki (`avgMs`, `fxMs`, `moveMs`).
- Wydajność: 17–24 części na potwora, jedna wspólna pętla `PreRender` i jeden `BulkMoveTo` na klatkę, efekty z puli (`workspace.MonsterFx`). Dalsze i spokojne potwory odświeżają się rzadziej.
- Pliki: `init.luau` (budowa i ruch), `Shapes.luau` (proporcje i 24 szczegóły sylwetki), `Reactions.luau` (8 reakcji), `Fx.luau` (pule efektów), `Flavors.luau` (dane smaków).
- Zasoby: tylko bryły Robloxa (kula i klocek) i wbudowane efekty (`ParticleEmitter` z domyślną teksturą, `PointLight`, `BillboardGui` z ramek). Nic z Toolboxa, nic wysłanego na konto.
- Test danych: `tests/monsters.luau`. Zrzuty: `.agenci/zrzuty/potwory/`.
