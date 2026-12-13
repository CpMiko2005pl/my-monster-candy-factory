# Sok (src/client/Juice)

API: `Juice.number(punkt, tekst, kolor)`, `Juice.coins(skąd, ile)`, `Juice.banner(tekst, kolor?)`, `Juice.shake(siła 0-1)`, `Juice.cheer(działka)`, `Juice.stats()`.
`punkt` to Vector3 (świat) albo Vector2 (ekran). Start: `Juice.start()` z `App/Interface.luau`. Haki w `Fx`: `collect`, `purchase`, `rebirth`, `setEffects`.
Pule: etykiety 12 (telefon 6), monety 24 (telefon 10). Rzeczy świata idą przez `Fx.stage` (te same pule co Fx).

## Stan 13.12 i następny krok
Działa (sprawdzone): testy Lune `tests/juice.luau` (pula nie rośnie po 500 wywołaniach, banner co 8 s, nic nie miga >3/s, 9 języków);
w Studio 500 wywołań number/coins/banner/shake/cheer: etykiety 12, monety 24, obiekty 6, bez wzrostu. Zatwierdzone i wpięte (Interface, Fx).
Nie sprawdzone: wygląd. Brak arkuszy klatek zakupu, zbierania i rebirth w `.agenci/zrzuty/sok/`; nie widziałem lotu monet do licznika ani banera,
pozycji celu monet (Wallet), pomiaru `tools/perf.py` przed/po, zachowania na telefonie.
Nie działa / braki: potwory tylko konfetti, pierścień i "!" (skok wymagałby haka w `Monsters`, cudzy moduł); szyldy tylko łagodnie świecą (co 20-40 s).
Następny krok: skrypty `.agenci/sok/s_*.luau`, `adv_*.luau` i `stress.luau` gotowe; uruchomić zakup, zbieranie, rebirth ze zrzutami (kamera `26 14 -60 16 3 -86`),
obejrzeć, poprawić położenie baneru (0,82 wysokości) i cel monet, potem `python tools/perf.py Sok po 6`.
