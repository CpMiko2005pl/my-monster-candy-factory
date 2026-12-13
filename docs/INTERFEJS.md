# Podłączenie interfejsu
W skrypcie Client zastąp tymczasowy FactoryHUD. Wywołaj raz po uzyskaniu PlayerGui.

```luau
local Ui = require(script:WaitForChild("Ui"))
local hud = Ui.mount(playerGui, actions)
hud.setCoins(1200)
hud.setIncome(25)
hud.setAlbum({ [1] = { en = "Pip", pl = "Pip" } })
hud.setGift(4, 600, true)
hud.setRebirth(1, false)
hud.setOwned({ boots = true })
```

- Przekaż funkcje `actions.buyPass(id)`, `buyProduct(id)`, `rebirth()`, `claimGift()` i `setSetting(key, value)`. Id to tekstowe `ShopCatalog.id`.
- Ustawienia to `music` i `effects` (boolean) oraz `language` ("pl" albo "en"). Dźwięk i zapis obsługuje gra.
- Metody wywołuj przez kropkę. Z serwera podawaj saldo, stawkę na sekundę, pełny album (indeksy 1–24, brak oznacza cień) i zbiór przepustek.
- Prezent przyjmuje dzień, monety i dostępność. Receptura przyjmuje liczbę ukończonych resetów i możliwość kolejnego. Aktualizuj po odpowiedzi serwera.
- Po rozliczeniu nieobecności wywołaj `hud.showOffline(kwota)`. `hud.notify("saved")` przyjmuje klucz Locale, np. `discovered` lub `error`.
- Przed sprzedażą właściciel wpisuje identyfikatory Roblox do katalogu. Przy zerze zakup jest wyłączony. Paczki pokazują pełne minuty stawki zaokrąglone w dół do całej monety.
- Serwer sprawdza uprawnienia i przyznaje nagrody. Przy odłączaniu użyj `hud.destroy()`.
