--!strict
-- Neighbor requests (docs/SASIEDZI.md) attacked like a hacked client would: malformed
-- packets, visits to empty or own plots, heart floods (a heart works from anywhere,
-- so its only gates are the pair cooldown and the Guard), dead or session-less
-- players, and firework spam. The real Service and Guard run on fakes.
local Config = require("../src/shared/Neighbors/Config")
local Guard = require("../src/server/Guard")
local Service = require("../src/server/Neighbors/Service")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local purchases = serde.decode("json", fs.readFile("src/shared/Purchases.json"))

type Player = {
	id: number,
	name: string,
	p: any,
	at: any,
	income: number,
	paid: number,
	told: { string },
	moved: { number },
}

local PLOTS = 6
local function world()
	local w: any = { clock = 1000, owners = {} :: { [number]: Player }, counted = 0, bursts = {} :: { number } }
	local guard = Guard.new({
		Visit = Config.visitGap,
		VisitHome = Config.homeGap,
		NeighborHeart = Config.heartGap,
	}, function()
		return w.clock
	end)
	local pos: { [number]: any } = {}
	for i = 1, PLOTS do
		pos[i] = { X = i * 1000, Z = 0 }
	end
	w.pos = pos
	w.service = Service.new({
		now = function()
			return w.clock
		end,
		progress = function(player: Player)
			return player.p
		end,
		plots = PLOTS,
		ownerOf = function(plot: number)
			return w.owners[plot]
		end,
		plotOf = function(player: Player)
			for i, owner in w.owners do
				if owner == player then
					return i
				end
			end
			return nil
		end,
		where = function(player: Player)
			return player.at
		end,
		teleport = function(player: Player, plot: number): boolean
			if not player.at then
				return false
			end
			table.insert(player.moved, plot)
			player.at = { X = pos[plot].X + Config.gate.x, Z = pos[plot].Z + Config.gate.z }
			return true
		end,
		income = function(player: Player)
			return player.income
		end,
		pay = function(player: Player, coins: number)
			player.paid += coins
			player.p.coins += coins
		end,
		countHeart = function(_voter: Player, _plot: number): boolean
			w.counted += 1
			return true
		end,
		allow = function(player: Player, kind: string): boolean
			return guard.allow(player.id, kind)
		end,
		tell = function(player: Player, kind: string, value: any)
			table.insert(player.told, kind .. ":" .. tostring(value))
		end,
		celebrate = function(plot: number)
			table.insert(w.bursts, plot)
		end,
		facts = function(player: Player)
			return if player.p then { count = player.p.count, fever = player.p.fever } else nil
		end,
		machineAt = function(index: number): boolean
			local item = purchases.purchases[index]
			return item ~= nil and item.kind == "machine"
		end,
		name = function(player: Player): string
			return player.name
		end,
		id = function(player: Player): number
			return player.id
		end,
	})
	function w.player(id: number, name: string, plot: number?): Player
		local p: Player = {
			id = id,
			name = name,
			p = { coins = 0, count = 0, fever = false },
			at = { X = 0, Z = 0 },
			income = 100,
			paid = 0,
			told = {},
			moved = {},
		}
		if plot then
			w.owners[plot] = p
			p.at = { X = pos[plot].X, Z = pos[plot].Z }
		end
		return p
	end
	return w
end

local w = world()
local ania = w.player(10, "Ania", 1)
local ben = w.player(20, "Ben", 2)
local cid = w.player(30, "Cid", 3)

-- Malformed packets move nobody, count nothing and pay nothing.
local badPlots: { any } = { nil, "2", true, {}, 0, 7, -1, 1.5, 0 / 0, math.huge, -math.huge, 2 ^ 53 }
for _, bad in badPlots do
	w.clock += 10
	assert(w.service.visit(ania, bad) == false, "visit accepted " .. tostring(bad))
	assert(w.service.heart(ania, bad) == false, "heart accepted " .. tostring(bad))
end
w.clock += 10
assert(w.service.visit(ania) == false and w.service.visit(ania, 2, 2) == false)
assert(w.service.heart(ania) == false and w.service.heart(ania, 2, "x") == false)
assert(w.service.home(ania, 1) == false)
assert(#ania.moved == 0 and w.counted == 0 and ben.paid == 0)

-- Empty plots and your own plot are not a visit; a heart needs an owner who is playing.
w.clock += 10
assert(w.service.visit(ania, 4) == false, "visited an empty plot")
w.clock += 10
assert(w.service.visit(ania, 1) == false, "visited herself")
w.clock += 10
assert(w.service.heart(ania, 4) == false and w.service.heart(ania, 1) == false)
assert(#ania.moved == 0 and w.counted == 0)

-- A heart from far away works (the ♥ on the neighbors list, sent from your own
-- factory): once per pair per cooldown, however often it is sent after that.
ania.at = { X = w.pos[1].X, Z = w.pos[1].Z }
w.clock += 10
assert(w.service.heart(ania, 2) == true, "a heart from your own factory should work")
assert(w.counted == 1 and ben.paid == 1000)
for _ = 1, 5 do
	w.clock += 10
	assert(w.service.heart(ania, 2) == false, "a repeat inside 10 minutes paid again")
end
assert(w.counted == 1 and ben.paid == 1000)
-- Fresh counters and a waited-out cooldown, so the gate heart below starts clean.
w.clock += Config.heartCooldown
w.counted = 0
ben.paid = 0
ben.p.coins = 0

-- A real visit lands at the neighbor's gate and says so; flooding right after does not move.
w.clock += 10
assert(w.service.visit(ania, 2) == true)
assert(ania.moved[1] == 2 and ania.told[#ania.told] == "visited:2")
assert(w.service.visit(ania, 3) == false, "a second visit inside the Guard gap moved the player")
assert(#ania.moved == 1)
w.clock += Config.visitGap
assert(w.service.visit(ania, 3) == true and ania.moved[2] == 3)

-- Back home lands at your own gate and is paced too.
w.clock += 10
assert(w.service.home(ania) == true)
assert(ania.moved[#ania.moved] == 1 and ania.told[#ania.told] == "home:1")
assert(w.service.home(ania) == false)

-- A heart at the gate pays the owner 10 seconds of their income once, counts once,
-- and tells both sides. Inside 10 minutes a repeat is worth nothing.
w.clock += 10
assert(w.service.visit(ania, 2) == true)
w.clock += 10
assert(w.service.heart(ania, 2) == true)
assert(ben.paid == math.floor(ben.income * Config.heartBonusSeconds) and ben.p.coins == ben.paid)
assert(w.counted == 1)
assert(ben.told[#ben.told] == "liked:Ania" and ania.told[#ania.told] == "heartOk:Ben")
for _ = 1, 10 do
	w.clock += 30
	assert(w.service.heart(ania, 2) == false, "a heart inside 10 minutes paid again")
end
assert(w.counted == 1 and ben.paid == 1000)
w.clock += Config.heartCooldown
assert(w.service.heart(ania, 2) == true and w.counted == 2 and ben.paid == 2000)

-- Another giver is a different pair; an owner without income is thanked but paid zero.
cid.at = { X = w.pos[2].X, Z = w.pos[2].Z + 20 }
w.clock += 10
assert(w.service.heart(cid, 2) == true and w.counted == 3)
ben.income = 0
cid.at = { X = w.pos[1].X, Z = w.pos[1].Z + 10 }
ania.income = 0
w.clock += 10
assert(w.service.heart(cid, 1) == true and ania.paid == 0 and w.counted == 4, "a zero income pays zero, still kindly")

-- NaN positions, dead players and players without a session can neither move nor heart;
-- an owner without a session cannot be paid.
local ghost = w.player(40, "Ghost", 4)
ghost.at = { X = 0 / 0, Z = 0 }
w.clock += 10
assert(w.service.heart(ghost, 2) == false)
ghost.at = nil
w.clock += 10
assert(w.service.visit(ghost, 2) == false and w.service.heart(ghost, 2) == false and w.service.home(ghost) == false)
ghost.at = { X = w.pos[2].X, Z = w.pos[2].Z }
ghost.p = nil
w.clock += 10
assert(w.service.heart(ghost, 2) == false and w.service.visit(ghost, 2) == false)
local frozen = w.player(50, "Frozen", 5)
frozen.p = nil
cid.at = { X = w.pos[5].X, Z = w.pos[5].Z }
w.clock += 10
assert(w.service.heart(cid, 5) == false, "a frozen session took a heart")
assert(w.counted == 4)

-- Removing a player forgets their baseline, but not their heart pairs: leaving and
-- rejoining this server inside the cooldown must not pay the same owner again.
w.service.remove(ania)
ania.at = { X = w.pos[2].X, Z = w.pos[2].Z + 5 }
w.clock += 10
assert(w.service.heart(ania, 2) == false, "a rejoin reset the heart cooldown")
w.clock += Config.heartCooldown
assert(w.service.heart(ania, 2) == true, "after the cooldown the heart works again")

-- Fireworks: joining is silent, a fever start bursts once, a machine inside 10 seconds
-- waits, a later machine bursts, small purchases and a rebirth rollback stay quiet.
local machinePurchase = 0
local plainPurchase = 0
for i, item in purchases.purchases do
	if item.kind == "machine" and machinePurchase == 0 then
		machinePurchase = i
	end
	if item.kind ~= "machine" and plainPurchase == 0 then
		plainPurchase = i
	end
end
assert(machinePurchase > 0 and plainPurchase > 0)
ben.p.count = machinePurchase
ben.p.fever = true
w.service.stepPlayer(ben)
assert(#w.bursts == 0, "the first sight of a rich player burst a firework")
ben.p.fever = false
w.service.stepPlayer(ben)
ben.p.fever = true
w.service.stepPlayer(ben)
assert(#w.bursts == 1 and w.bursts[1] == 2, "a Sugar Fever start should be visible from far away")
for _ = 1, 5 do
	w.service.stepPlayer(ben)
end
assert(#w.bursts == 1)
-- Buying one plain (non-machine) thing is quiet: baseline just before it, then cross only it.
local quiet = w.player(60, "Quiet", 6)
quiet.p.count = plainPurchase - 1
w.service.stepPlayer(quiet)
local burstsBeforePlain = #w.bursts
quiet.p.count = plainPurchase
w.service.stepPlayer(quiet)
assert(#w.bursts == burstsBeforePlain, "a non-machine purchase burst a firework")
-- ...and a rebirth rolling the count back is quiet too.
local before = #w.bursts
quiet.p.count = 0
w.service.stepPlayer(quiet)
assert(#w.bursts == before, "a rebirth rollback burst a firework")
-- A new machine right after a burst on the same factory waits out the 10 seconds.
ben.p.count = #purchases.purchases
w.service.stepPlayer(ben)
assert(#w.bursts == before, "a second firework inside 10 seconds slipped through")
w.clock += Config.celebrateCooldown
ben.p.fever = false
w.service.stepPlayer(ben)
ben.p.fever = true
w.service.stepPlayer(ben)
assert(#w.bursts == before + 1 and w.bursts[#w.bursts] == 2)

print("abuse_neighbors ok")
