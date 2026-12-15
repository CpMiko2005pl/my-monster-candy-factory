# Start: ekran wczytywania (dla Klienta)
Na samym początku `init.client.luau`, zanim cokolwiek się wczyta:
```luau
local Start = require(script:WaitForChild("Start"))
local startH = Start.show(player:WaitForChild("PlayerGui"))
```
Gdy gra jest gotowa do pokazania: `startH.ready()` — ekran znika miękko, najszybciej po 1 s od pokazania.
Bez `ready()` znika sam po 12 s. `startH.destroy()` usuwa od razu; oba wywołania są bezpieczne wielokrotnie.
Sam ekran nie ma przycisków ani tekstu poza nazwą gry i napisem „Loading...”.

# Start: żywa działka od pierwszej minuty (`src/client/Plot`)

Właściciel po 10 minutach gry: na początku jest pusto. Moduł `Plot` ubiera każdą działkę po stronie klienta, zanim cokolwiek kupisz. Serwer niczego nie dopłaca: to sam wygląd, bez wpływu na pieniądze, zapisy i zakupy.

Wpięcie (zrobione): na końcu `init.client.luau`, wzorem `Clicks`:
```luau
local plot = script:FindFirstChild("Plot")
if plot and plot:IsA("ModuleScript") then
	scope.add(require(plot).start())
end
```
`Plot.start()` obserwuje `Plot1`…`Plot6`, zwraca `destroy` (bezpieczne dwa razy), a `Plot.stats()` daje średni czas pętli w ms, liczbę ruszonych części i części na działkę.

## Co stoi na działce od startu
- Ogrodzenie z kremowych słupków i różowo-fioletowych poręczy od frontu, tyłu i zachodu, z bramką na wprost miejsca pojawienia gracza (lokalnie x=-2). Wschód jest otwarty, bo tam klienci podchodzą do okienek i nie mogą przechodzić przez płot.
- Ścieżka z 12 krążków: bramka → płytka zakupu → wzdłuż taśmy i do stosu monet.
- 4 lampiony (kule neonowe). Światło `PointLight` mają tylko dwa przy bramce i tylko na działce lokalnego gracza, przy poziomie jakości powyżej 1. Pozostałe istnieją, ale są wyłączone.
- 4 krzaki z cukierków i szyld z nazwą właściciela (`DisplayName`, przycięta do 20 znaków przez `Layout.signText`, bez właściciela „Candy Factory”). Szyld stoi obok bramki od zachodu, napisem do miejsca pojawienia. Nad bramką zasłaniał etykietę płytki, na telefonie całkowicie (zrzuty `.agenci/zrzuty/start/`).
- 3 potwory-pomocnicy po 8 części (`Helpers.luau`): nosiciel chodzi od pierwszej maszyny do stosu, ogrodnik między krzakami, witający przy bramce. Każdy zatrzymuje się na przystankach i pochyla trzymany cukierek. To nie są klienci ani towarzysze: nie płacą, nie kupują i nie da się ich kliknąć. Przy poziomie 1 chodzi 2.

Układ liczy czysty `Layout.luau` bez obiektów Robloxa. `Layout.keepOut` to ślady wszystkich 24 zakupów, płytek, stosu i miejsca smakosza: dekoracje i trasy pomocników nigdy ich nie przecinają, także przy pełnej fabryce. Wyjątek świadomy: płot biegnie po krawędzi działki, dokąd sięga druga pozycja płytki zakupu. Test: `tests/plot_layout.luau` (próbkuje trasy co 0,1 s przez dwa obiegi).

## Pierwsza maszyna i dokąd lecą cukierki
Darmowa maszyna truskawkowa nadal wymaga stanięcia na płytce (to decyzja serwera i `Purchases.json`, bez zmian). Zanim to nastąpi, w jej miejscu (x=-21, z=-6, tam gdzie buduje `FactoryArt`) stoi półprzezroczysty duch maszyny z 8 części, lekko podskakujący. Od niego do stosu jadą świecące kule-cukierki trasą `Layout.trail`: wylot maszyny → taśma → koniec taśmy → stos monet, z prędkością taśmy. Duch znika przy `Count` 1, kule przy `Count` 2, gdy prawdziwe cukierki z `FactoryFx` już pokazują resztę. Podgląd nie zarabia i nie zastępuje zakupu.

Płytki zakupów (`Guide/Pad.luau`): strzałki prowadzące były; doszedł podskok całej tabliczki i powiększanie ceny, gdy gracza stać (ok. 1 raz na sekundę, poniżej limitu migotania z docs/AKCJA.md).

## Wydajność i telefon
Budżet: najwyżej 150 części na działkę i 0,5 ms na klatkę. Stan: 122 części w najgorszym razie na działkę (statyczne 82 + pomocnicy 24 + trasa 8 + duch 8), na cudzych działkach 114 bez ducha. Jedna wspólna pętla `PreRender`, ruch przez `BulkMoveTo`, dalekie działki pomijane wg `Quality.interval`. Pomiar `python tools/perf.py start start-przed|start-po 6` (6 pełnych fabryk): moduł `Plot` 0,11 ms na klatkę, wywołania rysowania z widoku działki 204 → 195 (szum), części w świecie 5734 → 6412. Wyniki w `.agenci/Wydajnosc/start-przed|start-po.json`.

Na telefonie (symulator Galaxy A06): szyld to `SurfaceGui` w świecie, nie nakładka na ekran, więc nie zasłania postaci jak tabliczka `BillboardGui`. Słaby punkt: w pierwszym kadrze telefonu szyld przy zachodnim boku częściowo chowa się pod panelem portfela; po wejściu na działkę jest czytelny, a płytka zakupu w środku widoku zostaje wolna. Zrzuty przed i po, PC i telefon: `.agenci/zrzuty/start/przed_pc.png`, `przed_telefon.png`, `po_pc.png`, `po_pc_zakup.png`, `po_telefon.png`.

## Czego nie zrobiono i co dalej
- Prawdziwa maszyna „od razu pracuje” wymagałaby startu zapisu z `count` 1 (serwer, `Profile`, balans zwrotu przepisów). Świadomie bez zmian: duch z trasą pokazuje działanie za darmo i nie rusza ekonomii. Decyzja dla Serwera i Poziomów, linia w TASKS.md.
- Pomocnicy `Helpers` to uproszczone bryły, bo pełne potwory z `Monsters.create` ×3 ×6 działek nie zmieściłyby się w budżecie 0,5 ms. Gdyby miały reagować na smaki, to praca dla właściciela `Monsters`.
- Nie sprawdzono na prawdziwym telefonie, tylko symulator w Studio. Szyld z bliska (widok od środka działki) ma drugą stronę z tym samym napisem.
