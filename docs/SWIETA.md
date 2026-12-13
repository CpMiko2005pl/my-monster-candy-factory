# Zimowa premiera

W `src/shared/HolidayConfig.luau` ustaw `enabled = false` i uruchom nowe serwery, aby wyłączyć całość.
Daty są w UTC. Dekoracje działają od 13.12.2026 włącznie do 02.01.2027 wyłącznie.
W działającej sesji koniec sezonu usuwa dekoracje, czapki, płatki i odłącza animację.

## Podłączenie
- Serwer po `World.build()` wywołuje `Holiday.build()`. Wymaga World.Kit, World.Ground i WorldConfig.
- Klient uruchamia `Holiday.start()`, a przy zamknięciu `Holiday.destroy()`.
- Po zbudowaniu potwora wywołaj `Holiday.hat(actor.model)`. Czapka znika po usunięciu modelu.
- Własne bryły bez plików graficznych. 350 części świata, 20 płatków i do 6 czapek po 4 części, razem 394.

## Prezenty
Od 15.12 do 01.01 włącznie odblokowuje się po jednej pozycji z `gifts` na dobę. Kwoty w monetach są jawne.
Zaległe prezenty odbiera się po kolei do końca sezonu. Po terminie ani przy czasie wcześniejszym od ostatniego odbioru nie ma wypłaty.
Serwer przechowuje `holiday = {claimed = 0, lastAt = 0}` w profilu, niezależnie od prezentu dziennego.
`Holiday.Calendar.available(state, os.time(), config)` zwraca liczbę dostępnych prezentów.
Po `ClaimHoliday()` metoda `claim` z tymi samymi argumentami zwraca nowy stan i kwotę albo dwa nil.
Zaktualizuj profil i saldo razem bez przerw, przekaż klientowi `Snapshot.holiday`. Przy kolejnej edycji rozdziel zapisy sezonów.

Testy uruchamia `python tools/check.py`. Kadry w `.agenci/zrzuty/swieta/` wykonano przed przesunięciem girland na boki działek.
