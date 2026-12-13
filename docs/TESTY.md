# Testy automatyczne

`python tools/e2e.py <imię> [pc|phone|all]` – sam bierze okno, przeładowuje grę, gra postacią i zwalnia okno (też po błędzie). Limit polecenia: 1 h.

- `pc` (okno do 12 min): wejście, klawiatura, darmowa maszyna, monety, 6 zakupów pieszo, 5 okien z prezentem, układ przycisków, śmieciowe żądania, przyspieszenie do 24 (tylko test), pomiar, smakosz, wycieki po 3 min, rebirth.
- `phone` (do 8 min): symulator telefonu, te same okna, rozmiary przycisków, przywrócenie zwykłego ekranu.
- Wynik: `OK` / `FAIL` / `SKIP` (brakuje części gry) / `WARN` (ostrzeżenie z konsoli). Kod wyjścia 1, gdy jest FAIL.
- Pliki: `.agenci/zrzuty/e2e/raport_*.txt` i `arkusz_*.jpg`. Znalezione błędy gry: `docs/BLEDY.md`.

Nadużycia bez Studio: `tests/abuse_*.luau` (biegną z `python tools/check.py`). `abuse_harness.luau` ładuje prawdziwy `Runtime` z atrapą Robloxa; gdy serwer zacznie używać nowej usługi, dopisz ją tam.
Automat zna nazwy z `CandyUI` i `docs/LACZNIK.md`; po ich zmianie popraw `tools/e2e/`.
