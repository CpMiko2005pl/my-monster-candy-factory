# Dźwięki akcji (agent Dźwięki)

Dane: `src/shared/SoundCatalog.luau`. Odtwarzanie: `src/client/Fx` (szyny w `Fx/Audio.luau`).
Źródła i licencje: `ASSETS.md`. Testy: `tests/sounds.luau`, `tests/sounds_events.luau`.

**Brzmień nikt z agentów nie słyszał i nie usłyszy.** Dźwięki dobrano po nazwach zasobów konta Roblox
i długościach wczytanych w Studio. Każde zdarzenie ma własny krótki wzór (kolejne tony, wysokość,
odstępy), więc da się je rozróżnić słuchem, ale czy są przyjemne, oceni dopiero właściciel w grze.
Wyniki próby wczytania są na końcu tego pliku.

## Zdarzenia: co gra i skąd

| Zdarzenie | Dźwięk (cue) | Wywołanie |
| --- | --- | --- |
| Dotknięcie maszyny, kombo | pojedynczy `pop`, ton rośnie z kombo (`Logic.pitch`) | `Clicks` → `Fx.tap` |
| Start Cukrowego Szału | `feverStart`: wznoszący wymiatacz + sygnał + wysoki pop | `Clicks` → `Fx.fever(true)` |
| Koniec Cukrowego Szału | `feverEnd`: opadający wymiatacz + cichy tik | `Clicks` → `Fx.fever(false)` |
| Ulepszenie +1 / +10 / MAX | `levelUp` / `levelUpMany` / `levelMax`: coraz dłuższy wzrost | `Levels` → `Fx.levelUp(amount)` |
| Próg poziomu 10/25/50/100 | `mark`: sygnał + aura + przywitanie | `Levels` → `Fx.mark()` |
| Misja ukończona | `mission`: powiadomienie + moneta | `Missions` → `Fx.mission(big)` |
| Co 5. misja (duża nagroda) | `missionBig`: jak wyżej + sygnał i przywitanie | `Missions`, `index % Chain.giftEvery == 0` |
| Niespodzianka się pojawia | `surprise`: powiadomienie + wymiatacz | `Surprises` → `Fx.surprise(kind, "start")` |
| Trafienie niespodzianki | `hit`: krótki wysoki tik | `Surprises` → `Fx.surprise(kind, "hit")` |
| Balon pęka | `balloonPop`: szybki pop + świst | faza `burst`, rodzaj `Balloon` |
| Meteoryt trafia | `meteorBurst`: niski świst + niski pop | faza `burst`, rodzaj `Meteor` |
| Złoty smakosz złapany | `gourmetGold`: przywitanie + aura | faza `burst`, rodzaj `Gourmet` |
| Piniata pęka | `pinataBurst`: pop + sygnał + dwa rosnące tiki | faza `burst`, rodzaj `Pinata` |
| Darmowa taśma do kasy | `belt`: wymiatacz + moneta + sygnał, raz przy odblokowaniu | `Levels` → `Fx.belt()` |
| Zakup maszyny lub bramki | `pop`, drogie zakupy `rich` | `App/Guidance` → `Fx.purchase` |
| Zebranie stosu monet | `coin`, ton rośnie przy szybkim zbieraniu | `App/Guidance` → `Fx.collect` |
| Rebirth (nowa receptura) | `rebirth`: świst, aura, sygnał, przywitanie | `App/Interface` → `Fx.rebirth` |
| Klik w interfejsie, powiadomienie | `click`, `notify` | jak dotąd przez `Fx.click`, `Fx.notify` |
| Deszcz cukierków i beknięcie Głodomora | `event` + `burp` | `App/Interface` → `Fx.serverEvent` |
| Odmowa | `denied` jest gotowe w `Fx`, ale nic go nie woła | celowo bez wpięcia: automatyczne ścieżki (budżet poziomów) wołałyby je bez kliknięcia gracza |

Nagroda z niespodzianki nadal leci i dzwoni przez `Fx.collect`, więc pęknięcie i monety słychać osobno.
Zakup za Robuxy nie ma własnego sygnału po stronie klienta (serwer nie wysyła takiego powiadomienia);
w sklepie słychać klik przycisku, a skutek zakupu brzmi jak zwykły zakup lub powiadomienie.

## Głośność i powtórzenia (wszystko w `SoundCatalog`)

- Dotknięcia maszyny: mnożnik `tapVolume` 0,45, losowe rozstrojenie `tapJitter` ±5% przy każdym tonie
  kombo, dźwięki częstsze niż co `tapMinGap` 0,05 s składane w jeden. Przy 10 dotknięciach na sekundę
  gra cicho i każdy ton jest trochę inny, więc po 20 minutach nie brzmi jak jeden wiertarkowy dźwięk.
- Szybkie sygnały mają wspólny ogranicznik `minGap` (ulepszenie 0,09 s, trafienie 0,07 s, pojawienie 0,2 s),
  więc przytrzymany przycisk nie układa dźwięków w syrenę. Szyna efektów ma limit głosów:
  6 naraz na telefonie, 12 na komputerze (`limits`).
- Ważne chwile (`mark`, co 5. misja, start Szału, MAX, rebirth) mają wyższy szczyt głośności niż tik
  trafienia i dotknięcie maszyny; pilnuje tego `tests/sounds.luau`.
- Muzyka: jeden odtwarzacz `music` na szynie muzyki, trochę głośniej niż dotąd (0,42).
  W Szale ten sam odtwarzacz gra 1,2× szybciej i 1,15× głośniej (`Audio.setMusicSpeed`),
  po Szale wraca do 1×. `Audio.startMusic` nie startuje drugiej kopii, gdy muzyka już gra.
  Wcześniej `Clicks` zmieniał prędkość, sięgając wprost do odtwarzacza `FxAudio`; teraz woła `Fx.fever`.
- Opcje: w grze są **przełączniki** Muzyka i Efekty (wł./wył.), nie suwaki. Działają przez
  `Fx.setMusic(0..1)` i `Fx.setEffects(0..1)` na osobne szyny `AudioFader`, więc samo audio suwaki
  już obsługuje. Prawdziwe suwaki wymagają liczby zamiast prawdy/fałszu w `SetSetting`
  (`src/server/Net/Requests.luau`, zapis ustawień) i zmiany w `Ui` — to pliki Serwera i Ekrana,
  prośba jest na tablicy `TASKS.md`.

## Zasoby

Bez nowych zasobów: wszystkie wzory składają się z 14 dźwięków konta Roblox (UserId 1) już wpisanych
w `ASSETS.md` (sprawdzone `IsPublicDomain: true`, 2026-12-13). Różnice między zdarzeniami biorą się
z wysokości (`speed`), głośności warstw i odstępów, nie z nowych plików.

## Próba w Studio

(stan: do uzupełnienia po próbie — `Fx.test.sounds()` wypisuje `IsLoaded` i długość każdego dźwięku)
