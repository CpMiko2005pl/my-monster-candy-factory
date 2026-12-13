# Klienci
W `App/Guests.attach` na każdy model Factory przypada jeden uchwyt.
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

## Próba w Studio
6 pełnych działek, własna atrapa, 1450×764, 23 s, średnio 14,8 kl./s dla całej sceny.
Szczyt 28 widocznych, 14 ponownych użyć, 37 reakcji, 339 aktualizacji blisko i 108 daleko.
Jedno kliknięcie wywołało serve raz, wynik zasymulowano lokalnie. Po destroy pozostało 0 atrap i dymków.
Zrzuty lokalne w `.agenci/zrzuty/klienci/` to `smakosz2.jpg`, `wynik.jpg` i `obsluga.jpg`.
Lune sprawdza rozmieszczenie przycisku na telefonie. Brak pomiaru na urządzeniu i z docelowymi modelami.
