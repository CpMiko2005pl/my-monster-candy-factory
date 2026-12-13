# Wydarzenia w Runtime
1. Wczytaj moduły z Shared.Features i FeatureConfig. Utwórz jeden g = Gobbler.new() na serwer.
2. W danych gracza trzymaj album, gift i offline. W Session.load sprawdź każdy przez valid(dane).
   Dla nowego zapisu i brakujących pól starego zapisu użyj new(). Odrzuć uszkodzone pola.
3. Po wczytaniu utwórz order = Gourmet.new() na sesję. Nie zapisuj order ani g.
   Zawsze podstawiaj zwrócony stan i dodawaj zwróconą kwotę do coins bez oddawania sterowania.
4. Stawka = Gobbler.income(g, t, Economy.rate(C, p), Album.multiplier(p.album), passes.effects(userId).income).
   Używaj t = time(). Bez przepustek podaj 1. Dla offline podstaw pusty Gobbler.new() zamiast g.
5. Raz na wejście wykonaj Offline.enter(p.offline, os.time(), session.token, stawkaOffline).
   Przed każdym zapisem podstaw Offline.checkpoint(p.offline, os.time()). Zapisuj razem z monetami.
6. W jednym kroku dla wszystkich nalicz Economy.accrue według stawki z początku przedziału.
   Podziel przedział na granicy g.rainEnd. Zsumuj przyrosty stosów przed odbiorem i odpowiadające im stawki.
   g, pełny = Gobbler.feed(g, t, sumaSprzedaży, sumaStawek). Pomiń napiwki, prezenty i offline.
   Pasek = g.fill / FeatureConfig.fillSeconds. Po zatwierdzeniu paragonu raz wywołaj g = Gobbler.rain(g, t).
7. Wywołuj order = Gourmet.tick(order, t, u, v, liczbaMaszyn) z dwoma niezależnymi losowaniami serwera
   z [0, 1) przy t >= order.nextAt. Pusty flavor oznacza brak oferty. Wyślij id, flavor i czas do expires.
8. Po kontroli sesji, właściciela, typu, odległości i limitu żądań rozlicz darmowe kliknięcie przez
   Gourmet.serve(order, t, id, stawka) lub DailyGift.claim(p.gift, os.time()). Pokaż FeatureConfig.gifts.
   Dzień zmienia się o północy UTC. Po siódmym prezencie wraca pierwszy.
9. Po obsłużeniu potwora na serwerze podstaw p.album = Album.serve(p.album, species.id) z MonsterSpecies.
   Przelicz stawkę po zmianie albumu, przepustek, zakupie, rebirth oraz na początku i końcu deszczu.

## Godzina w tests/features_balance.luau
Model tools/balance.py daje 2555,48 s. Przy kroku 0,1 s baza wynosi 2556 s, sam deszcz 2196 s.
Przy natychmiastowej obsłudze wszystkich zamówień same napiwki dają 1783,3 s solo i średnio 1794,23 s dla sześciu.
Razem 1544,4 s i 1567,75 s (krócej o 39,6% i 38,7%). Po ostatnim zakupie fabryki dalej produkują.
W obu grupach brzuch pełny od 605. sekundy co 600 s. Bez przepustek, albumu, prezentów i płatnego deszczu.
