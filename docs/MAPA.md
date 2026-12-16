# Mapa i Wielki Głodomór

## Serwer: `ServerScriptService.Server.World`
- `World.build()` stawia wyspę (teren), plac, ścieżki, rośliny, horyzont, barierę i światło, usuwa `Baseplate` i zwraca `workspace.World`. Wywołanie drugi raz nic nie psuje. Trwa ok. 0,1 s.
- Pliki: `Ground` (teren), `Scenery` (rozmieszczenie), `Kit` (lizak, drzewo z waty, żelek, miś, makaronik, lampa, góra lodów), `Sky` (światło i mgła). Wymiary i kolory: `src/shared/WorldConfig.luau`.
- `Ground.height(x, z)` podaje wysokość gruntu. W kole o promieniu 124 jest zawsze 0, tam stoją działki.
- Dalej są wzgórza, plaża i morze (poziom -4). Niewidzialna bariera stoi na promieniu 184, z wody da się wyjść pieszo.

## Klient: `StarterPlayerScripts.Client.WorldFx`
- `start()` buduje Głodomora na tym kliencie. Oddycha, mruga i obraca się do gracza, więc każdy widzi go z przodu.
- `setHunger(0..1)` ustawia poziom cukierków w brzuchu, zmiana jest płynna.
- `burp()` (nazwa historyczna) to radosny okrzyk Głodomora bez beknięcia i 9 s deszczu cukierków. Opróżnia brzuch, potem znów rządzi `setHunger`. W trakcie beknięcia (4 s) kolejne wywołanie jest pomijane.
- `destroy()` usuwa wszystko, potem można znów wywołać `start()`.
- Dźwięku tu nie ma. Serwer nie zna tego modelu: ma tylko niewidzialną zaporę `GluttonGuard`.

## Koszt
- 1200 części na serwerze i 181 na kliencie, do tego 94 w deszczu (z puli). Cienie rzucają tylko duże bryły.
- Ustawienie całej pozy Głodomora: ok. 0,23 ms na PC, 30 razy na sekundę.

## Uwaga
- Przy niskiej jakości grafiki Roblox ukrywa wszystko dalej niż ok. 600 studów. Dlatego niebo to wbudowane `Sky` i `Atmosphere`, a góry stoją najwyżej 430 studów od środka.
