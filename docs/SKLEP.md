# Sklep serwerowy

## Podłączenie przez koordynatora
Wywołaj raz `Store.Marketplace.bind(opcje)` po stronie serwera. Przykład z atrapami jest w `tests/store_marketplace.luau`.
- `market = MarketplaceService`, `enums = Enum`, `catalog = ShopCatalog`. Domyślnie działa [BindReceiptHandler](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#BindReceiptHandler) dla DeveloperProduct.
- Opcja `legacy = true` wybiera wyłącznie [ProcessReceipt](https://create.roblox.com/docs/production/monetization/developer-products). Nie rejestruj drugiego odbiorcy ani nie przyznawaj produktu przy zamknięciu okna.
- `player(uid)` zwraca bieżącego gracza, `find(uid)` jego Session albo nil przy wyjściu, bez modelu lub podczas zamykania serwera. Obie funkcje synchroniczne.
- `save = Session.save`, `attempts = Settings.attempts`, `pause = task.wait`, `limit` to stała dodatnia liczba ostatnich paragonów. Dodaj limit do konfiguracji wspólnej.
- `archive(key, transform)` zwraca wynik UpdateAsync z osobnego, trwałego DataStore dla PurchaseId. Zachowuj wpisy bezterminowo. Nie zmieniaj nazwy magazynu.
- Wpis 0 oznacza sprawdzony numer, UserId oznacza rozliczony zakup. Usuwamy z profilu tylko numer wcześniej zapisany w archiwum. Identyfikatory ponad 50 bajtów pozostają nierozliczone.
- Zachowuj w profilu `receipts, archived, quotes, rainCredits` także przy rebirth. Przy stanie saving wstrzymaj wydawanie monet i rebirth. Po niepewnym zapisie sklep zamyka sesję, by nie nadpisać możliwego sukcesu.
- `rate(data)` zwraca serwerowy dochód na sekundę. Pokazuj wyłącznie wynik `shop.quote(uid, robloxId)`, nil wyłącza zakup paczki. Nie przyjmuj kwoty od klienta.
- Paragon nie wiąże się z konkretną wyceną. Maksimum zapisanych wycen dla paczki jest trwałym minimum wypłaty, także po rebirth. Wyższy aktualny dochód podnosi wypłatę.
- `changed(uid)` odświeża widok i efekty, także przy powtórzeniu. Nie dodawaj tam monet. Jeden zakup rain daje jeden trwały kredyt w `rainCredits`.
- Podłącz odbiór kredytów po zapisie i przy wejściu. Rozlicz każdy raz, uruchom `Gobbler.rain` z podpisem gracza. Sam moduł nie uruchamia wydarzenia.
- Dodaj w shared `benefits` z polami double (2), vip (1,1) i speed (docelowa szybkość do ustalenia). Przekaż je w opcjach.
- Przy wejściu wywołaj `shop.passes.refresh(uid)`. Odczyt `effects(uid)` zwraca income, speed, auto, vip i skins. Zdarzenie zakupu odświeża cache natychmiast.
- Przy wyjściu wywołaj `shop.passes.remove(uid)` i `guard.remove(uid)`. Wyłącz okresy próbne [przepustek](https://create.roblox.com/docs/production/monetization/passes).
- `Guard.new(cooldowns, os.clock)` przyjmuje mapę zdarzeń na sekundy. Najpierw `guard.allow(player.UserId, nazwaZSerwera)`, potem Guard.id, finite, text(tekst, bajty), właściciel, odległość i cena.

## Właściciel po publikacji
- Utwórz przepustki boots, auto, double, vip, haunted, ice, galaxy oraz produkty small (15 min), large (60 min), rain. Ceny bazowe według ShopCatalog.
- Wpisz właściwe robloxId w katalogu. Zero blokuje zakup. Włącz sprzedaż po podłączeniu efektów i sprawdzeniu paragonów, bez ofert zewnętrznych dla paczek.
- Klient pobiera [cenę regionalną](https://create.roblox.com/docs/production/monetization/regional-pricing) przez GetProductInfoAsync z właściwym InfoType. Przy błędzie ukrywa zakup. Okno tylko po kliknięciu.
- Brak płatnych losowań i handlu. [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService) sprawdź ponownie przed zmianą zakresu funkcji.

## Audyt rdzenia
Lokalne testy regresji uruchom przez `lune run .agenci/sklep/NAZWA.luau`. Obecnie wszystkie trzy ujawniają błąd.
- Session.luau 105–112, `session_expired` — opóźniona odpowiedź load aktywuje sesję po wygaśnięciu i przejęciu blokady. Sprawdź expires przed aktywacją.
- Runtime.luau 255–257, `runtime_closed` — progress zwraca zapisywalną tabelę zamkniętej sesji. Sprawdź stan i ważność blokady.
- Economy.luau 23 i 67, `economy_precision` — valid dopuszcza saldo 2^60, zakup za 20 przechodzi bez obciążenia. Ogranicz liczby do bezpiecznych liczb całkowitych. Nie wykazano dostępu klienta do takiego salda.
