# Modele fabryki

W `Factory.luau` dodaj `local FactoryArt = require(script.Parent.FactoryArt)`.
W `Factory.build` zachowaj utworzenie `item`, `cf = m:GetPivot()` i blok taśmy dla `i == 1`.
Zastąp `builders[id](item, cf)` wywołaniem `FactoryArt.build(id, item, cf, themeId)`.
Stare funkcje modeli i tabelę `builders` można wtedy usunąć. Zostaw `part`, `model`, działkę, ofertę i stos.
Serwer przekazuje wybrany wygląd przy zakupie i odtwarzaniu zapisu. Zmiana wymaga odbudowania modeli.
`ThemeConfig` używa kluczy `default`, `haunted`, `ice`, `galaxy`. Brak lub obcy klucz daje wygląd zwykły.
Nazwy są w `en` i `pl`, kolory w `colors` jako RGB hex. Motyw zmienia ozdoby i zwieńczenia.

## Ruch po stronie klienta
Odczytaj atrybut `FactoryMotion` części, zapamiętaj początkowy CFrame i animuj względem niego.
`Spin` obraca wirnik wokół lokalnej osi Z. `Drip` opuszcza kroplę o maksymalnie 0,25 studa.
Dla bąbelków i pary `Bubble` oznacza unoszenie, `Wisp` falowanie, `Snow` opadanie, `Orbit` małe koło w XY.
Bez animatora detale są statyczne. Wspólna aktualizacja klienta może pomijać dalekie działki.

## Liczba części w każdym wyglądzie
Kolejność według `Purchases.json`. Pierwszy zakup dostaje dodatkowo 16 części taśmy w `Factory.build`.
- 01–06 · Truskawka 21 (+16), okienko 14, lukrownica 11, limonka 20, ściany 20, posypka 13.
- 07–12 · Chili 19, drugie okienko 14, dach 20, napój 21, czekolada 14, mięta 20.
- 13–18 · Piętro 20, galaretka 22, pomocnicy 30, pakowarka 12, grom 18, ogród 20.
- 19–24 · Turbo 14, galaktyka 17, tęcza 14, wieża 16, królewskie okienko 17, komin 11.

418 dekoracji + 16 taśmy + 5 przycisku i stosu + 4 działki = **443 BasePart**. Sześć działek ma 2658 części.
