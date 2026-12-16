# Szlif2: poprawki po Maratonie (16.12)

## 1. Gwiazdkowy sklep zostaje otwarty
Zbliżenie kamery po zakupie ozdoby (`Stars/Closeup.luau`) zniknęło razem z `World.focus`. Kupiona karta robi teraz krótki podskok przycisku (skala 1 → 1,3 → 1, bez błysku), na chwilę robi się miętowa, leci z niej gwiazdka, a przycisk pokazuje „✔ Masz” (`owned` w `shared/Stars/Text.luau`, 9 języków). Okno zamyka dziecko krzyżykiem. „Załóż” nie jest potrzebne: zakup od razu włącza efekt (docs/GWIAZDKI.md).

## 2. Panel Przepisów po rebirth
Pomiar w grze (próbnik klienta, czas od zmiany `Rebirths`): przed zmianą panel otwierał się po 6,47 s na PC i na telefonie, czyli tak samo. Wrażenie „3 s” i „wcale” w Maratonie wzięło się z kolejności zrzutów, nie z różnicy urządzeń. Mimo to panel zasłaniał koniec finału (6,4 s), więc teraz otwiera się po `Plan.duration + Rebirth.settle` = 7,2 s (zmierzone: 7,32 s telefon, 7,30 s PC). Gdy rada „Kup najpierw” nie jest jeszcze gotowa (późna migawka), pętla czeka do 4 s zamiast się poddać. Przycisku „Dalej” nie dodawałem.

## 3. Ozdoby taśmy
Miętowa i jagodowa taśma to teraz 10 pasów na stronę w dwóch kontrastowych kolorach (mięta + ciemna zieleń, jagoda + krem, obie razem mięta + malina), wyższe i grubsze, z lekkim połyskiem (`Reflectance`) i kulką na każdym pasie. Zrzuty: `.agenci/zrzuty/szlif2/decor_pc_*.jpg`, `decor_tel_blisko.jpg`.

## 4. Strzałka do budki
Działa. Dotknięcie ⭐ z daleka ustawia `StarRoute`, a `Guide/Road` rysuje miętowe szewrony po ziemi w stronę budki (33 części, pomiar w grze) i skaczącą strzałkę nad budką. Zrzut: `pc3_strzalka_gracz.png`. Kod Guide bez zmian.

Skrypty próbne: `.agenci/szlif2/` (`reb.py`, `shop.py`, `decor.py`, `arrow3.py`).

## Czego nie sprawdzono
- Prawdziwego dotknięcia przycisku ⭐ i kart sklepu na symulatorze telefonu: narzędzie myszy trafia tam obok przycisków (przesunięcie wcięć ekranu), więc na telefonie sklep otwierałem z kodu, a zakup wysyłałem żądaniem. Okno, karty i „✔ Masz” na iPhone XR widać na `tel4_sklep_po.png`. Sam podskok karty (animacja po kliknięciu) widziałem tylko w kodzie, na PC z prawdziwymi kliknięciami zrzut po 0,1 s to `pc_mint_efekt.png`.
- Dwóch graczy naraz (ozdoby sąsiada), czasu klatki.
