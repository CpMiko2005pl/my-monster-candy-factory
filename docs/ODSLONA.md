# Odsłona: HUD po kolei i „Następny smak” (GRYWALNOSC pkt 6 i 7)

Moduł kliencki `src/client/Reveal` (logika czysta w `Logic.luau`, teksty 9 języków w `Text.luau`), test `tests/reveal_logic.luau`. Zrzuty i logi prób: `.agenci/zrzuty/odslona/`, skrypty prób `.agenci/odslona/` (`probe.py pc|phone|closeup|closeup_phone|rebirth`).

## HUD odsłaniany po kolei (pkt 7)
Na starcie: portfel, cel, misja, „Opcje” (ustawienia zostają zawsze: muzyka i język muszą być pod ręką), kombo i „Ulepsz” dochodzą z własnych modułów. Reszta wyskakuje z podskokiem (sprężyna) i różową tabliczką „Nowe!” na górnej krawędzi przycisku (na dolnej dla Pupili i Zadań, bo nad nimi leży menu i portfel). Tabliczka znika po pierwszym dotknięciu przycisku, pulsuje wolniej niż 1,5 razy na sekundę.

| Przycisk | Pojawia się, gdy |
| --- | --- |
| Pupile | gracz ma pierwszego pupila (atrybut `Pets` > 0, czyli 5 zakupów) |
| Album | album ma pierwszy wpis (pierwszy obsłużony smakosz) |
| Prezent i Zadania | po 120 s od wczytania (`Logic.giftSeconds`) |
| Sklep | 9. zakup albo ma przepustkę (`Logic.shopAt`) |
| Przepis | `CanRebirth` albo choć jeden rebirth |

Zadania dzienne nie były w opisie punktu 7; dałem je razem z Prezentem, żeby start miał najwyżej 6 elementów.

**Stary postęp:** przy pierwszej decyzji po wczytaniu (`Ready`, własny `Count` i `Snapshot`, najpóźniej po 8 s) gracz z rebirthem, 4 zakupami lub więcej, wpisem w albumie, pupilem albo przepustką dostaje wszystko od razu i bez „Nowe!” (`Logic.veteran`). Po rebirth fabryka zaczyna od 0, ale `Rebirths > 0` trzyma wszystkie przyciski. Sprawdzone na prawdziwym stanie w Studio (drugi kontroler na zakupie 6: `fresh` puste).

**Tabliczki płytek naprzód** (`Levels/Pads.luau`): pokazują cenę tylko gdy cena ≤ portfel + 60 s dochodu (`Logic.padVisible`). Płytka pod nogami pokazuje zawsze. Na starcie zostaje jedna tabliczka (140, 300 i 1,9K zniknęły).

Przepięcia we wspólnych plikach: `Ui/init.luau` (`setMenu`, `isOpen`, przyciski menu stawiane od prawej, przesuwają się płynnie), `App/Extras.luau` (włącza przycisk Pupili i launcher Zadań), `App/Guidance.luau` (`count` w ofercie celu), `App/Guests.luau` (haczyk na jedzenie), `Levels/Pads.luau`.

## „Następny smak” (pkt 6)
Okienko celu dostaje po lewej kółko z małym potworem (`Teaser.luau`, jeden `ViewportFrame`, ta sama pętla `Monsters`, potwór je cukierek wybranego smaku bez przerwy) i znaczek z liczbą zakupów do najbliższej niekupionej maszyny („!” gdy to następny zakup). Druga linia zmienia się co 2,6 s: cena celu ↔ „Chili za 2 zakupy” (polski z poprawną odmianą, 9 języków). Przy 139 × 29 px na Galaxy A06 oba teksty są czytelne.

**Zbliżenie po zakupie maszyny** (`Closeup.luau`): gdy gracz kupi maszynę, pierwszy potwór jego fabryki, który zje ten smak, dostaje 2 s zbliżenia (0,4 s dojazd, 1,2 s stoi, 0,4 s powrót, węższe pole widzenia). Raz na maszynę w wizycie. Pomija się je ruchem, skokiem albo otwartym oknem; nie startuje, gdy postać się rusza lub okno jest otwarte (czeka na następnego jedzącego). Kamera wraca dokładnie tam, gdzie była. Kamera mierzy potwora tylko po częściach przy jego osi, bo `GetBoundingBox` liczy części, które potwór trzyma „zaparkowane” daleko (80 studów).

## Ograniczenia
- Reakcja w kółku trwa tyle, ile reakcja smaku (2,2–3,0 s), nie 1 s: przyspieszenie psułoby rysunek ruchu. Ogień, lód i błyski potwora to efekty z puli w świecie gry, w `ViewportFrame` ich nie widać; kółko pokazuje pozę, barwę smaku i cukierek w kolorze smaku.
- „Raz na maszynę” liczy się na wizytę, bez zapisu na serwerze.
- Album odsłania się z pierwszym wpisem: na żywo w Studio nie przeszedłem pełnej drogi (smakosz), sprawdzone logiką w Lune.
