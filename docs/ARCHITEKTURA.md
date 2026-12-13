# Architektura rdzenia

## Przebieg gry
- Rojo mapuje src/server do ServerScriptService.Server, src/client do PlayerScripts.Client i src/shared do ReplicatedStorage.Shared.
- Server uruchamia Runtime.start(). Plot1…Plot6 są modelami w Workspace. Atrybut Owner zawiera UserId, brak oznacza wolną działkę.
- Lokalna oś +Z wskazuje środek mapy. Początek układu działki daje plot:GetPivot(). Środek świata jest wolny.
- Runtime sprawdza żywą postać właściciela, wejście w promień Pad lub Pile, wysokość i odstęp czasowy. Nie ma RemoteEvent ani RemoteFunction.
- Economy liczy stawkę i koszt z Purchases.json. Maszyny się sumują, mnożniki się mnożą. Cena po rebirth jest zaokrąglana w górę.
- Dostępny jest jeden kolejny zakup. Pole count oznacza kupiony prefiks listy. Zmiana kolejności wymaga migracji.
- Po ostatnim zakupie różowy Pad rozpoczyna nową recepturę i zeruje fabrykę, stos i portfel.

## Podłączanie modułów
- Factory.builders[id] buduje model zakupu pod PlotN.Factory. Wpis dostaje model i CFrame działki. Części dekoracyjne są zakotwiczone bez kolizji.
- Klient obserwuje istniejące Factory oraz plot.ChildAdded. Przy rebirth i wyjściu odłącz nasłuchy przy usunięciu Factory.
- Factory replikuje atrybuty Count, Price i Amount (całe monety na stosie). Pad i Pile wskazują pozycje w świecie.
- Dźwięki i efekty można podłączyć do wzrostu Count oraz spadku Amount. Przy pierwszym odczycie zapamiętaj stan bez efektu.
- Player replikuje Coins, Income i Rebirths. HUD czyta je przez GetAttributeChangedSignal. Format skraca kwoty.
- Client.Candies porusza lokalną pulą po osi X na Z=0. Settings wyznacza początek, koniec i prędkość.
- Potwory można umieścić przy końcu taśmy (beltEnd), smak wybrać z kupionych wpisów kind=machine.
- Wydarzenia serwerowe podłącz w Runtime.accrue i refresh. Przed zmianą stawki rozlicz czas ze starą. Runtime.progress(player) daje serwerowi bieżący stan lub nil.

## Zapis i testy
- Session przyjmuje update(key, transform). Studio używa Session.memory() do końca próby. Poza Studio Runtime używa UpdateAsync z kluczem UserId.
- Rekord zawiera data (version, coins, pile, count, rebirths), owner (unikalny token) i expires. Zapis okresowy odnawia blokadę.
- Obca aktywna sesja, nieznana wersja lub błąd odczytu blokują grę i zapis. Wyjście i BindToClose kończą sesję.
- Parametry w Settings, testy Lune w tests. Całość uruchamia python tools/check.py.