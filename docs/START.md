# Start: ekran wczytywania (dla Klienta)
Na samym początku `init.client.luau`, zanim cokolwiek się wczyta:
```luau
local Start = require(script:WaitForChild("Start"))
local startH = Start.show(player:WaitForChild("PlayerGui"))
```
Gdy gra jest gotowa do pokazania: `startH.ready()` — ekran znika miękko, najszybciej po 1 s od pokazania.
Bez `ready()` znika sam po 12 s. `startH.destroy()` usuwa od razu; oba wywołania są bezpieczne wielokrotnie.
Sam ekran nie ma przycisków ani tekstu poza nazwą gry i napisem „Loading...”.
