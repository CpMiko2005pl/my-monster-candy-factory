# Rebirth jako święto i „turbo start” (Rebirth, GRYWALNOSC pkt 10)

Serwer bez zmian: liczby, Przepisy i `Rebirth` liczy jak dotąd (`fullbalance.py` dalej spełnia cele, nic w konfiguracji nie ruszone).

## Finał (ok. 6,4 s, `Juice.reborn`)
Rozkład w czasie to czysta logika w `src/client/Rebirth/Plan.luau`, Juice go tylko wykonuje. Start: `Fx.rebirth` (fanfara, jeden złoty krąg, pierwszy rzut konfetti, najwyżej 40 części, telefon 20), potem:
- 0 s baner „Nowa receptura!”, wstrząs 1, potwory z działki wiwatują (`Juice.cheer`; potem w 2,5 s i 4,4 s);
- 0,7 / 1,9 / 5,6 s rzuty konfetti z pierścieniem (kółka mniejsze niż przed zmianą, bo duże żółte tarcze zasłaniały kadr);
- 1,3–6,2 s tabliczka `Counter`: „Receptura nr N” i „Dochód ×1,27 na zawsze”, licznik liczy od starego do nowego mnożnika 1,6 s (`1 + incomeBonus × min(N, rebirthCap)`, jak `Economy.rate`), jedno wejście z podskokiem i wygaszenie;
- 3,0 s po 1., 3. i 5. rebirth „Nowy wygląd fabryki!” (`Settings.styleMilestones`);
- 3,3–5,3 s fontanna cukierków ze środka działki (5 rzutów co 0,5 s).
Granice, pilnowane przez `tests/rebirth_party.luau`: w żadnej sekundzie najwyżej 3 jasne zdarzenia, całość kończy się przed `Plan.duration`. Przełącznik Efekty wyciszony: bez wstrząsów, mniej cząstek. Brak błysku całego ekranu: w arkuszu klatek średnia jasność kadru skoczyła najwyżej o 4–10% między kadrami co 0,5 s (limit 30%).
Tabliczka stoi na PC nad środkiem (0,21 wysokości), na telefonie pośrodku (0,5), żeby nie wchodziła pod menu, kartę misji ani joystick. Teksty w 9 językach: `Rebirth/Text.luau`.

## Turbo start
Po finale (`Rebirth.start(recipes)` w `App/Extras`) panel Złotych Przepisów otwiera się sam, ale tylko gdy jest co kupić. Panel zaznacza jeden przepis złotą ramką i paskiem „Kup najpierw”, przewija do niego. Wybiera go `Rebirth/Advice.luau`: pierwszy z kolejności Szybki start, Taśma, Zniżka, Napiwki, Okienko, Sprinter, Głodomór, Deszcz, Offline, na który stać gracza. Podpowiedź jest zawsze w panelu, gdy są wolne punkty, nie tylko po rebirth. Dziecko może zamknąć panel i zignorować radę. Szybki start (3 darmowe zakupy po resecie) to najlepszy pierwszy wybór, bo skraca właśnie ten moment bez niczego, co dziecko już ma.

## Dowody
Arkusze klatek: `.agenci/zrzuty/rebirth/pc/sheet.jpg` i `phone/sheet.jpg` (kadry co 0,5 s w trybie ręcznym Fx, panel na końcu), skrypty `.agenci/rebirth/`. Próba w czasie rzeczywistym (`live.luau`): baner 0 s, licznik 1,0 → 1,27 od 1,3 s, podpis wyglądu 3 s, wszystko znika przed 6,6 s.

## Czego nie sprawdzono
Czasu klatki w trakcie finału (tylko budżet części), prawdziwego rebirth z serwera ze świeżymi Przepisami (panel sprawdzony na stanie testowym), marszu potworów do Głodomora (zastąpiony wiwatem w miejscu), odsłuchu.
