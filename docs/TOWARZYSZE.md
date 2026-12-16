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

## Życie pupila (Pupile2, 16.12)
Wszystko po stronie klienta, serwer bez zmian. Nic tu nie daje nagród.
- **Bawi się i śpi** (`Motion`): gdy gracz stoi, po ok. 5 s co 4–10 s mała zabawa (trzy podskoki, piruet albo kołysanie). Po 30 s bezczynności zasypia (oczy zamknięte, zwinięty, nad głową „z z z”). Ruch gracza, dotknięcie albo reakcja budzi.
- **Reakcje**: radość przy zakupie i odblokowaniu (jak dawniej), taniec przez cały Cukrowy Szał (atrybut gracza `FeverUntil`, 2,2 podskoku/s, widzą go też sąsiedzi), skok po monetę przy `Fx.collect`, zdziwienie z „!” przy `Fx.surprise(…, "start")`, radość z ⭐ przy wzroście atrybutu `Stars`. Sygnały z innych modułów idą przez `Pets/Cues` (`Cues.fire("catch" | "wonder")`, dwie linijki w `Fx`), reagują tylko pupilowi właściciela.
- **Głaskanie**: dotknięcie albo kliknięcie dowolnego pupila (promień od 34 do 200 px, bo to palec). Serduszka, dźwięk `Fx.heart`, najwyżej raz na 0,35 s na pupila. Tylko efekt lokalny, żadnego żądania do serwera.
- **Znaki nad głową** (`Bubble`): cztery etykiety na pupila, tworzone przy pierwszym użyciu, aktualizowane tylko gdy któraś leci.
- **Ozdoby** (`Decor`): kokarda i korona ze Sklepu Gwiazdek to prawdziwe części pupila (kokarda 5, korona 9), widoczne też u sąsiadów, bo atrybuty `Star_bow` i `Star_crown` są na graczu. Ruszają się razem z nim (pochylenie, podskok, lekkie kołysanie). Miejsce liczy `Decor.auto` z kształtu ciała, wyjątki w tabeli `crowns` (Batty: korona na cylindrze). Dawny emoji nad głową (`StarBadge` w `Stars/World`) usunięty.
- **Koszt**: pupil stojący dostaje pozę 20 razy na sekundę, śpiący 12, cudzy biegnący 30, własny biegnący co klatkę; poza ekranem nic (`Quality.interval`). `workspace.Pets` ma atrybut `Ms` (średni koszt pętli pupili w ms, dla narzędzi pomiarowych).
