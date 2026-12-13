# Społeczność

## Podłączenie przez koordynatora
1. Na serwerze przed Runtime.start wywołaj `Social.start(Runtime.progress)` z modułu Server.Social.
2. W walidatorze Session.load dodaj `Social.valid(p.social)`. Brak pola w starym zapisie jest poprawny.
3. Po wczytaniu i przy każdej zmianie postępu lub stawki wywołaj `Social.sync(player, plot, p, rate, full)`.
   Przekaż rzeczywiste dane sesji. Moduł zastępuje p.social nową tabelą, którą zapisuje Session.
   Przy napełnieniu Głodomora przekaż full = true każdemu aktywnemu uczestnikowi. Poza tym pomiń argument.
4. Mnożnik online pobierz przez `Social.multiplier(player)`. Zmiana atrybutu FriendMultiplier wymaga
   rozliczenia starej stawki i przeliczenia nowej. Nie doliczaj premii do dochodu offline.
5. Na kliencie wywołaj raz `require(script.Social).start()`. Przy własnej tabliczce kliknięcie otwiera
   zaproszenia Roblox, przy cudzej wysyła Net.Like z numerem działki.
6. W dispatch po Guard i sprawdzeniu sesji obsłuż Like przed testem odległości od własnej działki.
   Wywołaj `Social.like(player, a)` i zakończ tę gałąź. Tylko przy true wyślij Notice("like").
   Moduł weryfikuje zasięg przy cudzej tabliczce i ustawia PlotN.Likes.

## Zasady i publikacja
- +10% za znajomego na serwerze, maks. +30%. [Party](https://create.roblox.com/docs/reference/engine/classes/SocialService) samo nie potwierdza znajomości.
- Serce raz dziennie UTC na właściciela, bez monet. Licznik przechodzi między działkami i przez rebirth.
- Dochód to rekord pełnych monet/s z premiami. Rebirthy i rekord trafiają do leaderstats oraz dwóch OrderedDataStore.
- Co 120 s maks. 12 pozycji po 3 próby oraz dodatkowa partia przy zamknięciu. Klucz to tostring(UserId).
- Plac pokazuje po 5 wyników. Do pierwszego udanego niepustego odczytu pokazuje bieżący serwer.
- Po publikacji właściciel rejestruje CandyRebirths_v1 i CandyPeakIncome_v1 w [Creator Hub](https://create.roblox.com/docs/players/leaderboards).
  Dla Friends/Global można aktywować tylko jeden ranking naraz. Proponuję CandyRebirths_v1, malejąco.
- Wpisz robloxId według [listy odznak](PREMIERA.md#odznaki) w SocialConfig.badges. Zero wyłącza przyznawanie.
- W Studio zapisy rankingów i odznaki są wyłączone. Testy Lune uruchamia `python tools/check.py`.
