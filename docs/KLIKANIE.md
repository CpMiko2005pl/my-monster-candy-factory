# Klikanie, kombo, Cukrowy Szał

## Stan 13.12 i następny krok
Działa (testy Lune `tests/clicks_logic.luau`, `tests/clicks_service.luau`, `python tools/check.py`, poza cudzym formatem w `App/Interface.luau` i `client_contract.luau`):
- Reguły wspólne `src/shared/Clicks` (Config, Logic): pasek kombo, Szał 12 s, przerwa 5 s, limity zysku (0,5 dochodu, w Szale 3, bank 1 s), 10 dotknięć/s na gracza.
- Serwer `src/server/Clicks`: żądanie `Tap(1-5)`, atrybuty `Combo` i `FeverUntil`, zysk dopisywany do monet. Test nadużyć: bot 1000 kliknięć/s zarabia ok. 2% więcej niż najszybszy gracz (limit 10/s z umowy).
- Klient `src/client/Clicks`: mysz, palec, pad, przytrzymanie; maszyna się zgniata, dodatkowy cukierek (hooki `FactoryFx.poke` i `FactoryFx.fever`), liczba przez `Juice.number`, dźwięk `Fx.tap` rośnie w skali pentatonicznej. Wpięte w `Runtime.start` i `init.client.luau`.

NIE sprawdzone w Studio: nic z klienta nie było jeszcze widziane w działającej grze (próba zaczęta, brak zrzutów, brzmień nikt nie ocenił). Możliwy duplikat liczb z Juice (obserwuje wzrost Coins).
Nie zrobione: pasek kombo (UI), wizualia Szału (taśma x3 jest podpięta, brak banera, tańca potworów `Juice.cheer`, przyspieszenia muzyki), skacząca dłoń, zrzuty PC i telefon, balans (maniak klikający ma ok. 2-3x dochodu, do oceny z Poziomami).
Następny krok: reload, `.agenci/klikanie/hook_edit.luau` (kupuje 8 zakupów), kliknąć maszynę przez `user_mouse_input`, obejrzeć, potem Meter, Hint, Szał.
