--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local Config = require(shared.Purchases)
local Chain = require(shared.Missions)
local Missions = {}

local function update(player: Player, p: any, rate: number, event: string, amount: number)
	local old = p.mission
	local paid = Chain.record(Config, p, rate, event, amount)
	if paid > 0 then
		player:SetAttribute("Coins", p.coins)
	end
	if old == p.mission and event ~= "buy" and event ~= "enter" then
		return
	end
	local m = p.mission
	-- Send the whole card in one attribute, so the next goal never shows the previous counter.
	local kind = if p.count == 0 then "start" else m.kind
	local data = table.concat({ m.index, kind, m.done, m.goal, m.reward }, ":")
	if player:GetAttribute("Mission") ~= data then
		player:SetAttribute("Mission", data)
	end
end

function Missions.record(player: Player, e: any, event: string, amount: number?)
	if e.leaving or e.session.state == "closed" or e.session.expires <= os.time() then
		return
	end
	update(player, e.session.data, e.rate, event, amount or 1)
end

-- Called after Logic.accept and before Clicks publishes this packet's new FeverUntil.
function Missions.tap(player: Player, n: number, active: boolean)
	local p = require(script.Parent.Runtime).progress(player)
	if p and p.mission then
		local start = active and (player:GetAttribute("FeverUntil") or 0) == 0
		local fever = start and p.mission.kind == "fever"
		update(player, p, player:GetAttribute("Income") or 0, if fever then "fever" else "tap", if fever then 1 else n)
	end
end
return Missions
