--!strict
-- Publishes pets as player attributes, so every client can draw everybody's pet. See docs/TOWARZYSZE.md.
local Logic = require(script.Logic)

local Pets = {
	new = Logic.new,
	valid = Logic.valid,
	request = Logic.request,
	multiplier = Logic.multiplier,
	choose = Logic.choose,
}

-- Call after loading and after every change of progress or choice. Equal values do not replicate.
function Pets.sync(player: Player, p: any)
	player:SetAttribute("Pets", Logic.owned(p))
	player:SetAttribute("Pet", Logic.active(p))
end

return table.freeze(Pets)
