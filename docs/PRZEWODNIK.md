# Przewodnik: podłączenie (dla koordynatora, w `init.client.luau`)
Moduł: `require(script:WaitForChild("Guide"))`. Wszystko rysuje klient, serwer dalej liczy zakupy i dotyk pada.
W `attach(plot, m)` po znalezieniu `pad`/`pile`, tylko dla własnej działki:
```luau
local item = C.purchases[count + 1]
local padH = Guide.pad(pad, { name = nazwa, price = cena, id = item and item.id, kind = item and item.kind })
local pileH = Guide.pile(pile, amount, income)
local leadH = Guide.lead(function()
	local pick = Guide.logic.pick({ purchases = count, coins = coins, pileAmount = amount, nextPrice = cena })
	return (if pick == "pad" then pad elseif pick == "pile" then pile else nil), count
end)
```
Aktualizacje: zmiana `Coins` → `padH.update(coins)`; zmiana `Count`/`Price` → `padH.update(coins, { name=, price=, id=, kind=, caption= })` (ikonka przebuduje się sama przy zmianie `id`; `caption` pokazuje się zamiast ceny przy `price` 0); zmiana `Amount` → `pileH.update(amount, income)`. Po zakupie lub zebraniu monet: `leadH.poke()` (zeruje bezczynność; bez tego liczy ją zmiana liczby zakupów).
Trzecia wartość zwrotna `getTarget` to opcjonalna bezczynność w sekundach; bez niej strzałki znikają po 5 zakupach i wracają po 40 s bez postępu.
Uwaga: `Guide.pile` lokalnie chowa serwerowe `Coin1..3` i przywraca je w `destroy`. W `m.Destroying`: `padH.destroy()`, `pileH.destroy()`, `leadH.destroy()`.
Stare etykiety `buy`/`cash` można wtedy usunąć, bo nazwę i cenę pokazuje pad, a stos nie ma tekstu.
