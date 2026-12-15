--!strict
-- Server side of showing off: keeps the overhead tag fresh and reads out rare moments.
-- Plain deps, so Lune runs the real crossing and cooldown rules. The first read of a player
-- is only a baseline: joining with a finished factory announces nothing.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Brag.Logic)
	else require("../../shared/Brag/Logic")

export type Facts = { rebirths: number, count: number, albumFull: boolean, galaxy: boolean }

export type Deps = {
	now: () -> number, -- monotonic seconds
	facts: (player: any) -> Facts?, -- live progress, nil while loading or leaving
	name: (player: any) -> string, -- display name for announcements
	tag: (player: any, text: string) -> (), -- publishes the overhead tag text
	announce: (kind: string, name: string) -> (), -- sends one announcement to everyone
	total: number, -- purchases in a full factory, for "18/24"
}

local Service = {}

function Service.new(deps: Deps)
	local seen: { [any]: Logic.Seen } = {}
	local shown: { [any]: string } = {}
	local gate = Logic.gate()
	local self = {}

	function self.stepPlayer(player: any)
		local facts = deps.facts(player)
		if not facts then
			return
		end
		local text = Logic.tag(facts.rebirths, facts.count, deps.total, facts.albumFull)
		if shown[player] ~= text then
			shown[player] = text
			deps.tag(player, text)
		end
		local before = seen[player]
		if not before then
			seen[player] = Logic.seen(facts.rebirths, facts.count, facts.albumFull, facts.galaxy)
			return
		end
		for _, kind in Logic.crossed(before, facts.rebirths, facts.albumFull, facts.galaxy) do
			gate.offer(kind, deps.name(player))
		end
		-- The baseline only moves forward on the announced flags, so a moment is said once
		-- even when the facts flicker while a rebirth rebuilds the factory.
		seen[player] = Logic.seen(
			math.max(before.rebirths, facts.rebirths),
			facts.count,
			before.album or facts.albumFull,
			before.galaxy or facts.galaxy
		)
	end

	-- Lets one queued announcement out when the cooldown allows. Call about once a second.
	function self.step()
		local item = gate.take(deps.now())
		if item then
			deps.announce(item.kind, item.name)
		end
	end

	function self.remove(player: any)
		seen[player] = nil
		shown[player] = nil
	end

	return self
end

return Service
