--!strict
-- Rebirth party, part 2: "turbo start". When the party is over the Golden Recipes panel opens by itself with one
-- upgrade marked "Buy first" (RecipeUi does the marking); the child may close it and ignore it. Docs: docs/REBIRTH.md.
local Players = game:GetService("Players")
local Plan = require(script.Plan)

local Rebirth = {}
Rebirth.settle = 0.8 -- seconds after Plan.duration before the panel opens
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
		-- Plan.duration is the end of the timetable; the extra beat lets the last banner fade before the panel covers it.
		-- The panel's advice comes from the snapshot after the rebirth, so a late snapshot is waited for (up to 4 s).
		task.delay(Plan.duration + Rebirth.settle, function()
			local waited = 0
			while mine == generation and not panel.isOpen() do
				if panel.recommended() then
					panel.open()
					return
				end
				if waited >= 4 then
					return
				end
				waited += 0.5
				task.wait(0.5)
			end
		end)
	end)
	return function()
		generation += 1
		connection:Disconnect()
	end
end

return Rebirth
