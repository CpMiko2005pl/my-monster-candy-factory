# Mapa ekranu

`src/client/Ui/Layout.luau` liczy prostokąty w pikselach bezpiecznego obszaru Robloxa. Początek leży pod górnym paskiem, za lewym wcięciem. Na Galaxy A06 w poziomie z 800 × 360 zostaje 705 × 280. Wielkość pliku PNG zależy od powiększenia symulatora.

| Strefa | Telefon poziomo | Tablet | Komputer |
| --- | --- | --- | --- |
| `wallet`, `goal` | Lewy górny róg, monety 139 × 45, pod nimi cel 139 × 29 | 174 × 56 i 174 × 36 | Jak tablet |
| `mission` | Między monetami a menu, do 248 × 44 | Do 328 × 56 | Do 328 × 56 |
| `menu` | Prawa góra, pięć pól 44 × 44, odstęp 6 | Pięć pól 56 × 56 | Pięć pól 72 × 56 |
| `event` | Pod misją, do 224 × 32 | Do 320 × 40 | Jak tablet |
| `banner` | Pod menu, na lewo od zadań, do 186 × 32 | Do 288 × 40 | Jak tablet |
| `rain`, `pets`, `quests` | Deszcz pod celem, pupile przy lewej krawędzi, zadania przy prawej | Tak samo | Tak samo |
| `center` | Środkowe 20% szerokości od 35% do 73% wysokości zostaje dla postaci | Tak samo | Tak samo |
| `joystick`, `jump` | Dolne narożniki, do 23% szerokości i 38% wysokości każdy | Większy limit do 224 × 200 | Rezerwa także na ekranie dotykowym |
| `combo`, `upgrade` | Razem na dole między kciukami. Kombo do 232 × 56 z zapasem na puls, Ulepsz 106 × 50 po prawej | Kombo do 364 × 68, Ulepsz 106 × 50 | Jak tablet |

O wariancie decyduje miejsce. Telefon ma wysokość poniżej 460 lub szerokość poniżej 760. Od szerokości 1080 przy wystarczającej wysokości włącza się szerokie menu. Zakres prób w poziomie zaczyna się od 530 × 280. W węższym oknie menu schodzi do drugiego rzędu.

## Podłączenie

Ustaw `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets`. Przy montowaniu i na zmianę `AbsoluteSize` oblicz położenie względem rodzica zajmującego cały bezpieczny obszar.

```luau
local Layout = require(client.Ui.Layout)
local function resize()
    local size = gui.AbsoluteSize
    local r = Layout.compute(size.X, size.Y).mission
    card.AnchorPoint = Vector2.zero
    card.Position = UDim2.fromOffset(r.x, r.y)
    card.Size = UDim2.fromOffset(r.w, r.h)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
```

Przy `ScreenInsets.None` dodaj do położenia różnicę `safe.AbsolutePosition - overlay.AbsolutePosition`. Dla kotwicy centralnej dodaj jeszcze połowę wymiarów. Skala względna to `x / width` i `y / height`. Po zmianie rozmiaru przelicz mapę, żeby zachować minimalne pola dotyku.

Klikanie używa `combo`, Misje używają `mission`, PoziomyUI używa `upgrade`. Dla Soku przeznaczone są `banner` i środek `wallet` jako cel monet. `event` mieści krótki podpis zdarzenia lub komunikat HUD. Podczas komunikatu pierwszeństwo ma HUD. Rezerwacja miejsca sama nie przenosi napisów tworzonych przez inne moduły.

Pojedynczą ofertę ustawia `Layout.offer` z punktu `WorldToScreenPoint`. Na telefonie ma 118 × 42, na większym ekranie 184 × 62. Przy braku miejsca zostaje nazwa i cena pod monetami. Kilka ofert równocześnie rozmieszcza `Levels/Pads` według rezerwacji z `Levels/Layout`. Licznik serc znika na telefonie, gdy trafia na dolne sterowanie lub postać.

## Stan (15.12)

Zrobione: mapa stref (`Ui/Layout`, test `tests/layout*.luau`), menu pięć pól na telefonie, portfel, misja i kombo w bezpiecznym obszarze, pojedyncza oferta pod HUD obok postaci (`Layout.offer`), licznik serc chowany na telefonie za sterowaniem i postacią. Uwagi koordynatora załatwione: serca nie wchodzą na joystick (`f71c960`), liczba z klikania jest zaokrąglona od 1 w górę (`Clicks`, „+100” zamiast „+100.1”). Zrzuty przed i po: `.agenci/zrzuty/ekran/` (`before-sheet.jpg`, `final-sheet.jpg`, `final-single-sheet.jpg`), Galaxy A06 i komputer.

Nie sprawdzone: tablet i inne telefony poza Galaxy A06 (tylko testy układu), złożenie wszystkich elementów naraz (kombo, misja, napisy Soku, panel Ulepsz) na jednym zrzucie telefonu. Przyciski ulepszeń przy maszynach i panel Ulepsz opisuje PoziomyUI.
