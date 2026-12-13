# Plac zabaw

Cztery zabawy na łąkach wokół Głodomora, bez monet: trampoliny (90°), tor po piankach (150°), armatka (210°) z lądowiskiem (330°), zjeżdżalnia (270°). Choinka stoi na 30°.

## Podłączenie
- Serwer, raz, po `World.build()`: `require(script.Parent.Playground).start(function(player, seconds) ... end)`. Funkcja dostaje nowy rekord toru do zapisania, można ją pominąć.
- Po wczytaniu zapisu: `Playground.restore(player, seconds)`. Wartości poza 6,5–180 s są odrzucane.
- Klient, raz: `Playground.start()`, przy zmianie języka `Playground.setLanguage("en" | "pl")`, na końcu `Playground.destroy()`. Dźwięki i konfetti idą przez `Fx`, więc słuchają suwaka głośności.

## Jak to działa
- Wymiary, miejsca i czasy są w `src/shared/PlaygroundConfig.luau`. Kąty i promienie liczone jak w `World/Scenery`. Po zmianie mapy uruchom `lune run tests/playground.luau`: pilnuje odstępów od działek, ścieżek, latarni i misia.
- Ruchem postaci steruje jej właściciel, więc odbicie, lot i zjazd robi klient (`Client/Playground/Ride`). Lot i zjazd idą po stałym torze, więc zawsze kończą się w tym samym miejscu. Po odbiciu z trampoliny nie da się wylecieć poza łąkę.
- Tor sędziuje serwer (`Server/Playground/Track`): kolejność platform, odstępy czasu, minimum 6,5 s. Spadek przenosi na start. Nic nie przychodzi od klienta.
- Atrybuty gracza, ustawia serwer: `TrackStart` (trwa bieg), `TrackLast`, `TrackBest` w sekundach. Tablica pokazuje każdemu jego własny czas.

## Ważne dla zabezpieczeń
- Roblox zaleca dziś Server Authority zamiast własnych kontroli prędkości. Po jego włączeniu `Ride` trzeba przenieść do `src/shared` i uruchamiać po obu stronach przez `BindToSimulation`, inaczej serwer będzie cofał loty.
- Gdyby powstała kontrola prędkości na serwerze: armatka daje do 75 studów/s w poziomie i 150 w pionie przez 1,5 s.
