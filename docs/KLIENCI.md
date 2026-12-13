# Klienci
W `App/Factories.attach` dla każdego modelu Factory utwórz jeden uchwyt.
```luau
local h = Customers.start({factory = m, monsters = Monsters, serve = function(id)
    if plot:GetAttribute("Owner") == player.UserId then serveGourmet:FireServer(id) end
end})
scope.add(h.destroy)
```
Tylko do uchwytu swojej fabryki przekaż `h.gourmet(order)` z GourmetOrder bez przeliczania czasu.
Pola to `id`, `species` (numer lub identyfikator), `flavor`, `expiresAt` według GetServerTimeNow.
Z GourmetResult wywołaj `h.gourmetResult(id, ok)`. Kwotę wyświetla HUD.
Zwykła obsługa jest dekoracją. Serwer sam rozlicza postęp albumu, pieniądze i napiwki.
Count odblokowuje okienka przy zakupach 2, 8 i 23. Lista smaków pochodzi z identyfikatorów maszyn.
Punkty kolejki są na poziomie stóp. Przyjęto ruch walkTo z prędkością 7 studów/s i metody z kropką.
Jedna pętla PreRender aktualizuje odległe działki co 0,2 s. Limit 29 zwykłych klientów obejmuje powroty.
Pole `h.stats` zawiera `visible` i `updates`. Ponowne wywołanie destroy jest bezpieczne.
