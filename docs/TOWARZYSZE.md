# Towarzysze
Osiem małych potworów za grę (`src/shared/PetConfig.luau`): 5 zakupów, 1/2/3 pełne strony albumu i cały album, 1/3/5 nowych receptur.
Posiadanie serwer wylicza z postępu, więc nie da się go zgubić ani podrobić. Zapisuje się tylko wybór: `p.pets = { chosen = id | "none" }`.

## Serwer (`Pets = require(script.Parent.Pets)`)
1. `Profile.valid`: dodaj `Pets.valid(p.pets)` (brak pola jest poprawny). `Profile.prepare`: `p.pets = p.pets or Pets.new()`.
2. `Production.rate`: pomnóż stawkę przez `Pets.multiplier(p)` (1 do 1,16), także offline. Przed zmianą stawki rozlicz stary czas.
3. `Runtime.refresh`: `Pets.sync(player, p)`. Ustawia `Player.Pets` (maska posiadanych) i `Player.Pet` (wybrany albo "none").
4. Zdarzenie klient → serwer `ChoosePet`(id): `Settings.cooldowns.ChoosePet = 0.3`, w `Requests.valid`
   `count == 1 and Pets.request(a)`, w `dispatch` `if Pets.choose(p, a) then Pets.sync(player, p) end`. Nie wymaga stania przy działce.

## Klient
```luau
local pets = require(client.Pets).start({ monsters = require(client.Monsters), click = Fx.click,
    choose = function(id) net.send("ChoosePet", id) end,
    unlocked = function(sentence) hud.notify(sentence) end })
```
W obsłudze Snapshot wywołaj `pets.setAlbum(data.album)`, na końcu `pets.destroy()`. Zakupy i receptury moduł widzi sam z atrybutów.
Teksty (`pet...`, 9 języków) są w `Shared/Locales`, a język i jego zmiana w `client/Language`. Przycisk „Pupile” jest pod portfelem. Z własnym przyciskiem w menu podaj `button = false` i wołaj `pets.open()`.
