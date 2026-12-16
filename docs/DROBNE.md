# Drobne poprawki (Drobne, 16.12)

- **Dwa prezenty.** Menu ma „Prezent” (dzienny, `Ui`), a karta przy prawej krawędzi to paczka za czas gry. Karta mówi teraz „Paczka za 2:30” / „Paczka czeka!” (9 języków, `src/shared/Gifts/Text.luau`), ma złotą plakietkę i miętową ramkę, więc nie wygląda jak drugi „Prezent”. Samego przycisku menu nie ruszano (`Ui/*` to wspólny plik).
- **Napisy zabawek.** `Toys/Effects.hint`: jeden napis na cały ekran (nowy zastępuje stary), mniejszy (`3 study + 70 px`, tekst do 18), widoczny tylko z bliska (`MaxDistance` 42, było 90).
- **Finał rebirth.** Pięć fal konfetti (0,7 / 1,6 / 1,9 / 5,6 / 6,0 s) oprócz pierwszego rzutu i fontanny, większe rzuty (PC 46, telefon 20, sufit i tak daje pula z `SoundCatalog`: 90 / 36 części), potwory skaczą (`Monsters.hop`, kroki `hop` w `Rebirth/Plan`, nie świecą, więc nie liczą się do limitu 3/s), licznik bonusu to wielkie „×1,27” rosnące z 0,8 do 1,1 skali. `tests/rebirth_party.luau` dalej pilnuje 3 jasnych zdarzeń na sekundę.
- **Smoke.** `python .agenci/koord/smoke.py <imię> [zrzut.png]` (bierze okno, haczyk monet, 10 zakupów, zrzut, zwalnia). Sama część w grze: `.agenci/koord/smoke.luau`. Folder `.agenci` jest w `.gitignore`, więc pliki leżą tylko lokalnie.

Dowody: `.agenci/zrzuty/drobne/` (`pc_toys.png`, `pc_rebirth.png`, `tel_toys.png`, `tel_rebirth.png`).
Nie sprawdzono: napisu zabawki w kadrze (zrzuty go nie złapały), skoku potworów na żywo (tylko brak błędów), czasu klatki w finale.
