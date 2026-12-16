# Zasoby i ich źródła

Każdy dźwięk, obraz, model i czcionka spoza kodu ma tu wpis: plik lub identyfikator, autor, źródło, licencja, data.

Na razie gra nie używa żadnych zewnętrznych zasobów.

## Dźwięki (Efekty)

Wszystkie z Creator Store, konto Roblox (UserId 1), pole „IsPublicDomain: true” w API zasobów, sprawdzone 2026-12-13. Niczego nie wysyłano na konto. Dźwięku nikt jeszcze nie odsłuchał, długość wczytaną w Studio podaje `docs/EFEKTY.md`.
Nowe sygnały Gwiazdek, Wymiany i Sąsiadów (16.12) też składają się wyłącznie z poniższych identyfikatorów, bez nowych zasobów. Głośności wyrównano miernikiem, tabela w `docs/DZWIEKI.md`.
Sygnały planu Akcja (Szał, poziomy, progi, misje, niespodzianki, taśma) składają się wyłącznie z tych samych identyfikatorów, różnymi wysokościami i odstępami — bez nowych zasobów. Lista zdarzeń: `docs/DZWIEKI.md`.

| Klucz | Identyfikator | Nazwa | Autor | Licencja |
| --- | --- | --- | --- | --- |
| click | 15675059323 | Roblox_UI_Bright_Click | Roblox | Creator Store, darmowy |
| tick | 15675032796 | Roblox_UI_Small_Click | Roblox | Creator Store, darmowy |
| pop | 15675055424 | Roblox_UI_Cute_Pop | Roblox | Creator Store, darmowy |
| purchase | 17208380755 | Roblox GUI - Purchase | Roblox | Creator Store, darmowy |
| stinger | 15675043410 | Roblox_UI_Tonal_Stinger | Roblox | Creator Store, darmowy |
| coin | 127645268874265 | CoinTransfer_01 | Roblox | Creator Store, darmowy |
| denied | 17208353912 | Roblox GUI - Negative | Roblox | Creator Store, darmowy |
| notify | 17208361335 | Roblox GUI - Notification High | Roblox | Creator Store, darmowy |
| sweep | 15675046931 | Roblox_UI_Sweep | Roblox | Creator Store, darmowy |
| aura | 17208327798 | Roblox GUI - Aura | Roblox | Creator Store, darmowy |
| whoosh | 15674975792 | Roblox_UI_Whoosh_03 | Roblox | Creator Store, darmowy |
| hello | 15675016548 | Roblox_UI_Piano_Hello | Roblox | Creator Store, darmowy |
| music | 15675069601 | Roblox_UI_Loop_Calm_Music | Roblox | Creator Store, darmowy |
| work | 9118934517 | Servo Motor 11 (SFX) | Roblox | Creator Store, darmowy |

## Dźwięki Lodowej Krainy (Swiat2Teksty)

Z Creator Store, konto Roblox (UserId 1), sprawdzone 2026-12-13: lista 302 zasobów konta (`toolbox-service`, filtr po twórcy) oraz `economy.roblox.com/v2/assets/<id>/details` → `IsPublicDomain: true`, `Creator.Id: 1`, bez ceny. Niczego nie wysyłano na konto, niczego nie wpięto do gry. Kod: `src/shared/Worlds/Ice/Sounds.luau`. Dźwięku nikt jeszcze nie odsłuchał, przypisania do czynności wynikają tylko z nazw zasobów.

| Klucz | Identyfikator | Nazwa | Autor | Licencja |
| --- | --- | --- | --- | --- |
| roll | 16480554368 | Audio/Roblox_Pinball_Rolling_Single_Loop_01 | Roblox | Creator Store, darmowy |
| wind | 15675021174 | Roblox_UI_Loop_Air_Whooshes | Roblox | Creator Store, darmowy |
| snowmanDone | 17208335138 | Roblox GUI - Hello | Roblox | Creator Store, darmowy |
| freezerOpen | 365549814 | FridgeOpen | Roblox | Creator Store, darmowy |
| freezerClose | 365572712 | FridgeCloseShort | Roblox | Creator Store, darmowy |
| squeak | 15675062723 | Roblox_UI_Whistle_Low | Roblox | Creator Store, darmowy |
| react_snowcone | 12221976 | clickfast.wav | Roblox | Creator Store, darmowy |
| react_cocoa | 12222152 | splat.wav | Roblox | Creator Store, darmowy |
| react_pepper | 15675012262 | Roblox_UI_Whoosh_04 | Roblox | Creator Store, darmowy |
| react_icicle | 16480576087 | Audio/Roblox_Pinball_Ball_Plastic_Slide_04 | Roblox | Creator Store, darmowy |
| react_penguin | 12221952 | bfsl-minifigfoots1.mp3 | Roblox | Creator Store, darmowy |
| react_caramel | 12222124 | Short spring sound.wav | Roblox | Creator Store, darmowy |
| react_aurora | 16480570986 | Audio/Roblox_Pinball_Bumper_Low_Bells_02 | Roblox | Creator Store, darmowy |
| react_truffle | 9120031442 | Thunder With Lion Roar Searing Blast Growl 3 (SFX) | Roblox | Creator Store, darmowy |

## Strona gry

Obrazy wygenerowane 13.12.2026 wbudowanym generatorem OpenAI ImageGen na podstawie projektu gry, bez zewnętrznych ilustracji. Wszystkie pliki poniżej są w `assets/store/`.

| Grupa | Nazwy plików bez rozszerzenia |
| --- | --- |
| Ikony gry | chili, mint, berry |
| Miniatury | reactions, factory, glutton |
| Przepustki | boots, auto, double, vip, haunted, ice, galaxy |
| Produkty | small, large, rain |
| Odznaki | purchase, built, rebirth1, rebirth5, rebirth10, full, page, album |

## Niespodzianki
Balon, piniata, złoty smakosz, meteoryt i cukierki są własnymi modelami z brył w src/client/Surprises/Art.luau. Dźwięki z istniejącego SoundCatalog przez Fx.

## Gwiazdki
Budka, sprzedawca, ozdoby i miniatury to własne modele z brył w `src/client/Stars`. Dźwięk gwiazdek korzysta z istniejącego pop przez Fx.

## Miniatury i ikony 16.12

Pliki w `assets/store/`: thumb_trade.jpg, thumb_glutton.jpg, thumb_pets.jpg, thumb_build.jpg (1920x1080) oraz icon2.jpg, icon3.jpg (512x512). Źródło: ComfyUI lokalnie, model Z-Image Turbo (z_image_turbo-Q8_0.gguf), 16.12.2026. Obrazy bez tekstu wygenerowane modelem, napisy (TRADE WITH FRIENDS!, FEED THE GIANT GLUTTON!, CUTE PETS & STARS!, BUILD YOUR CANDY FACTORY!) nałożone Pillow z czcionką Arial Black (Windows) jako obróbka. Skala i JPG przez Pillow.
