# Poziomy po stronie gracza

Kod: `src/client/Levels/` (`init` spina, `Signs` przyciski przy maszynach, `Pads` napisy płytek zakupu, `Offers`, `Panel` okno „Ulepsz”, `Widgets`, `Layout` rozmieszczanie). Cenę i limit poziomu czyta z `src/shared/Levels`, żądanie to `LevelUp(id, 1|10|-1)`.

- Przy maszynie przycisk „Poz. 1 → 2” z ceną i ikoną monety oraz „+1”. Szary, gdy nie stać, podskakuje, gdy stać. Przytrzymanie kupuje dalej.
- Przycisk „Ulepsz” u dołu ekranu (strefa `upgrade` z `Ui/Layout`) otwiera panel: lista maszyn z poziomem, następnym progiem, zyskiem na sekundę, oznaczeniem „Najbardziej się opłaca” i przyciskiem „Ulepsz wszystko, na co mnie stać”.
- `Layout.place` układa napisy wokół stref HUD, postaci i siebie nawzajem. Gdy na wąskim telefonie nie ma miejsca nad i pod postacią, szuka luki obok niej.
- Testy: `tests/levels_ui.luau`, `tests/levels_ui_layout.luau`.

Sprawdzone w Studio 15.12 (komputer 1450 × 764, Galaxy A06): zrzuty `.agenci/zrzuty/poziomyui/{pc,phone}_{a_machines,b_afterbuy,c_panel,d_after_all}.png`, konsola bez błędów. Słabe miejsca: na telefonie panel pokazuje około dwóch wierszy naraz, resztę trzeba przewinąć; przy trzech maszynach obok siebie telefon pokazuje tylko ten przycisk, na który starcza miejsca.
