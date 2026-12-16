--!strict
-- Server rules of the neighborhood (docs/SASIEDZI.md): visits, hearts and distant fireworks.
-- No Roblox types are needed, so the Lune abuse tests run the real rules with a fake world.
-- The client only names a plot; owners, distances, money and cooldowns are decided here.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Neighbors.Logic)
	else require("../../shared/Neighbors/Logic")

export type Deps = {
	now: () -> number, -- monotonic seconds
	progress: (player: any) -> any?, -- active session data, nil while the player may not act
	plots: number,
	ownerOf: (plot: number) -> any?, -- the player owning that plot right now
	plotOf: (player: any) -> number?, -- the player's own plot index
	where: (player: any) -> any?, -- root world position {X, Z}, nil when dead or missing
	teleport: (player: any, plot: number) -> boolean,
	income: (player: any) -> number,
	pay: (player: any, coins: number) -> (),
	countHeart: (voter: any, plot: number) -> boolean, -- Social's saved counter and sign
	allow: (player: any, kind: string) -> boolean, -- Guard, asked only for well formed packets
	tell: (player: any, kind: string, value: any) -> (), -- one player: visited, home, liked, heartOk
	celebrate: (plot: number) -> (), -- everyone: a firework over that factory
	facts: (player: any) -> Logic.Facts?,
	machineAt: (index: number) -> boolean, -- is purchase #index a machine?
	name: (player: any) -> string,
	id: (player: any) -> number,
}

local Service = {}

function Service.new(deps: Deps)
	local hearts: { [string]: number } = {}
	local fireworks: { [number]: number } = {}
	local seen: { [any]: Logic.Facts } = {}
	local self = {}

	local function ready(player: any): boolean
		return deps.progress(player) ~= nil and deps.where(player) ~= nil
	end

	-- Visit(plot): stand at the gate of someone else's occupied factory.
	function self.visit(player: any, ...: any): boolean
		local index = ...
		local plot = Logic.plotIndex(index, deps.plots)
		if select("#", ...) ~= 1 or not plot or not deps.allow(player, "Visit") or not ready(player) then
			return false
		end
		local owner = deps.ownerOf(plot)
		if not owner or owner == player or deps.plotOf(player) == plot then
			return false
		end
		if not deps.teleport(player, plot) then
			return false
		end
		deps.tell(player, "visited", plot)
		return true
	end

	-- VisitHome(): back to the gate of your own factory.
	function self.home(player: any, ...: any): boolean
		if select("#", ...) ~= 0 or not deps.allow(player, "VisitHome") or not ready(player) then
			return false
		end
		local own = deps.plotOf(player)
		if not own or not deps.teleport(player, own) then
			return false
		end
		deps.tell(player, "home", own)
		return true
	end

	-- NeighborHeart(plot): one heart per pair and cooldown, counted by Social, paid from
	-- the owner's own income, and said out loud to the owner. No ranking anywhere.
	-- From anywhere on the server (the neighbors list included): a place check would only
	-- teach a child that the ♥ button sometimes does nothing. The per-pair cooldown and
	-- the Guard are the gates; a broken (NaN) position is still refused.
	function self.heart(player: any, ...: any): boolean
		local index = ...
		local plot = Logic.plotIndex(index, deps.plots)
		if select("#", ...) ~= 1 or not plot or not deps.allow(player, "NeighborHeart") or not ready(player) then
			return false
		end
		local owner = deps.ownerOf(plot)
		if not owner or owner == player or not deps.progress(owner) then
			return false
		end
		local at = deps.where(player)
		if not at or at.X ~= at.X or at.Z ~= at.Z then
			return false
		end
		if not Logic.heart(hearts, deps.id(player), deps.id(owner), deps.now()) then
			return false
		end
		if not deps.countHeart(player, plot) then
			return false
		end
		local coins = Logic.bonus(deps.income(owner))
		if coins > 0 then
			deps.pay(owner, coins)
		end
		deps.tell(owner, "liked", deps.name(player))
		deps.tell(player, "heartOk", deps.name(owner))
		return true
	end

	-- One look at one player: a fresh Sugar Fever or a new machine earns the street a firework.
	function self.stepPlayer(player: any)
		local facts = deps.facts(player)
		local plot = deps.plotOf(player)
		if not facts or not plot then
			seen[player] = nil
			return
		end
		local now = { count = Logic.whole(facts.count), fever = facts.fever == true }
		if Logic.bigMoment(seen[player], now, deps.machineAt) and Logic.celebrate(fireworks, plot, deps.now()) then
			deps.celebrate(plot)
		end
		seen[player] = now
	end

	function self.remove(player: any)
		seen[player] = nil
		-- Only expired heart pairs go. The leaving player's unexpired pairs stay, so
		-- rejoining this server inside the cooldown cannot hand back a fresh heart
		-- (and a fresh payout); pruning on every leave also keeps the map bounded.
		Logic.pruneHearts(hearts, deps.now())
	end

	return self
end

return Service
