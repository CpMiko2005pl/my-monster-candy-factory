# Klikanie, kombo, Cukrowy Szał

## Stan 15.12 i następny krok
Działa (testy Lune `tests/clicks_logic.luau`, `tests/clicks_service.luau`; w Studio zrzuty `.agenci/zrzuty/klikanie/`: `h7.png` dłoń, `m1.png` pasek kombo, `m2.png` Szał na komputerze, `p1.png`, `p2.png` telefon 800x360):
- Reguły `src/shared/Clicks` (Config, Logic). Balans po zmianie: dotknięcie = 0,1 dochodu (w Szale 0,25), poza Szałem klikanie dopłaca najwyżej +40% (`cap`), w Szale +200% (`feverCap`). Szał trwa 10 s, potem 40 s przerwy, pasek ładuje 40 dotknięć (`gain` 2,5).
  Pomiar `.agenci/klikanie/measure.luau` (dochód 100/s, 10 minut): maniak 10 dotknięć/s +70% łącznie (było +210%), 4/s +50%, 2/s +24%; Szał 19% czasu, ok. 12 razy na 10 min (było co 19 s).
  Pierwszy Szał: po 30 s klikania pasek ładuje się 3 razy szybciej, po 75 s pierwsze dotknięcie od razu go zaczyna (`guaranteeAfter`, liczone od pierwszego dotknięcia). Gdy ktoś klika od pierwszej minuty, Szał jest przed końcem 2. minuty.
- Serwer `src/server/Clicks`: bez zmian, limity z Config (test nadużyć: bot 1000/s nie zarabia więcej niż najszybszy człowiek, 10 minut, tabela w teście).
- Klient `src/client/Clicks`: `Meter` (pasek kombo na dole pośrodku, w Szale tęczowy z odliczaniem, ukryty gdy nic się nie dzieje), `Hint` (skacząca dłoń nad pierwszą maszyną do 6 dotknięć, tylko przed pierwszym rebirthem; rysowana na ekranie, bo BillboardGui nie było widać na zrzutach), `Text` (9 języków).
  Szał: baner przez `Juice.banner`, wstrząs 0,3, taśma x3, muzyka 1,2x (odtwarzacz `SoundService.FxAudio.music`), tańczące potwory `Juice.cheer` co 2,2 s (telefon co 3 s). Klient sam nie zaczyna Szału: czeka na `FeverUntil` z serwera.
- Umowa z Poziomami: dotknięcie maszyny (ekran lub mysz) klika, a przycisk ulepszenia przy maszynie to przycisk interfejsu, który przejmuje dotyk (`processed`), więc nie klika.

Nie sprawdzone: dźwięk (czy tempo muzyki i skala tonów brzmią dobrze), taniec potworów w kadrze (konfetti z `Juice.cheer` nie było na zrzutach), połączenie z przyciskiem Poziomów (nie istnieje jeszcze w grze), pad, przytrzymanie palca, wydajność (`tools/perf.py`), dłoń na telefonie jest przy krawędzi ekranu pod przyciskami górnymi (zależy od kamery).
Następny krok: po wpięciu przycisku Poziomów sprawdzić, że jego dotknięcie nie klika maszyny; ocenić dźwięk z właścicielem; `perf.py` w Szale.
