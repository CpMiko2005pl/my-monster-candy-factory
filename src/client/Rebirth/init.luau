--!strict
-- Rebirth party, part 2: "turbo start". When the party is over the Golden Recipes panel opens by itself with one
-- upgrade marked "Buy first" (RecipeUi does the marking); the child may close it and ignore it. Docs: docs/REBIRTH.md.
local Players = game:GetService("Players")
local Plan = require(script.Plan)

local Rebirth = {}
export type Panel = { open: () -> (), isOpen: () -> boolean, recommended: () -> string? }

-- Returns the cleanup function. The panel opens after the party, only when there is something to buy.
function Rebirth.start(panel: Panel): () -> ()
	local player = Players.LocalPlayer
	local previous = player:GetAttribute("Rebirths")
	local generation = 0
	local connection = player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		local count = player:GetAttribute("Rebirths")
		local was = previous
		previous = count
		if type(count) ~= "number" or type(was) ~= "number" or count <= was then
			return
		end
		generation += 1
		local mine = generation
		task.delay(Plan.duration, function()
			if mine ~= generation or panel.isOpen() then
				return
			end
			if panel.recommended() then
				panel.open()
			end
		end)
	end)
	return function()
		generation += 1
		connection:Disconnect()
	end
end

return Rebirth
