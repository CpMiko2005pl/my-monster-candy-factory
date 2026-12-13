# Efekty i dźwięki (moduł Fx)

Moduł `src/client/Fx`, dane w `src/shared/SoundCatalog.luau`, źródła dźwięków w `ASSETS.md`. Jeszcze **niepodłączony** do gry.
**Brzmień nikt nie ocenił**: nikt z nas nie słyszy dźwięku. Sprawdzono tylko wczytanie (długość > 0) i że sygnał płynie przez szyny.

```lua
local Fx = require(script.Parent.Fx)    -- Client.Fx
Fx.purchase(model, { rich = true }?)    -- sprężysty wyskok, konfetti, dźwięk; drogie (górne 34% cen) bogaciej
Fx.collect(position, tier)              -- monety lecą do gracza (tier 1-5), szybkie zbieranie podnosi ton
Fx.denied(position?)  Fx.rebirth(plotModel)  Fx.click()  Fx.notify()  Fx.serverEvent()
Fx.startAmbient()  Fx.stopAmbient()     -- cicha muzyka
local hum = Fx.work(position, 1)        -- szum pracy, cichnie z odległością (90 studów); hum:SetLevel(0-1), hum:Destroy()
Fx.setMusic(0..1)  Fx.setEffects(0..1)  -- osobne szyny głośności
```

Podłączenie: `purchase` gdy w `Factory` pojawia się model (atrybut `Count`), `collect` przy kliknięciu stosu (tier z `Amount`),
`denied` po odmowie serwera, `rebirth` po rebirth, `work` raz na maszynę, `startAmbient` na starcie, suwaki Interfejsu na `setMusic` i `setEffects`.

- Po `purchase` model ma dokładnie pierwotne CFrame i rozmiar, także po `Fx.cancelAll()`, powtórnym wywołaniu i zniszczeniu modelu w trakcie.
- Części z puli (`workspace.FxClient`), po jej napełnieniu brak nowych obiektów. Limity w `SoundCatalog.limits`: telefon 6 dźwięków, 36 konfetti, 10 monet naraz; komputer 12, 90, 24.
- Audio API: AudioPlayer, AudioFader (szyna efektów i muzyki), AudioDeviceOutput; szum przez AudioEmitter i AudioListener na kamerze.
- Złe argumenty nie rzucają błędu. `Fx.destroy()` sprząta wszystko, `Fx.stats()` podaje liczniki.
- Test: `Fx.test.setManual(true)` i `Fx.test.advance(dt)` sterują czasem ręcznie (zrzuty klatek).
- Dowody z prób w Studio (tabela dźwięków z długościami, 200 wywołań, arkusze klatek): `.agenci/zrzuty/efekty/` (lokalnie).
