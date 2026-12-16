--!strict
-- Two players on one server (docs/DWOCH.md): the real Runtime, Trade, Neighbors, Feed and Stars run
-- on the fake Roblox of abuse_harness, and two clients play every shared feature through the remotes,
-- exactly as Studio could not (tools/studio.py drives one client).
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local Harness = require("./abuse_harness")
local Trade = require("../src/shared/Trade/Config")
local Neighbors = require("../src/shared/Neighbors/Config")
local Feed = require("../src/shared/Feed/Config")

local world = Harness.new({ Neighbors = true, Trade = true, Stars = true, Config = true })
world.listPlayers = true
local a = world.join(1)
local b = world.join(2)
assert(a.plot and b.plot and a.plot ~= b.plot, "both players need their own plot")
world.buy(a, 3)
world.buy(b, 2)
world.tick(1)

local function last(player: any, remote: string, kind: string): any
	local found
	for _, args in world.messages(player, remote) do
		if args[1] == kind then
			found = args
		end
	end
	return found
end
-- Heartbeats arrive 0.2 s apart; the street looks at players every 0.5 s.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds / 0.25) do
		world.tick(0.25)
	end
end
local function plotIndex(player: any): number
	return tonumber((string.match(player.plot.Name, "%d+"))) :: number
end

-- Trade: both stand at the same spot, one offers 7 stars and a mint, the other 3 stars; countdown, swap.
local pa, pb = world.progress(a), world.progress(b)
pa.stars, pa.items = 20, { mint = 2 }
pb.stars, pb.items = 5, {}
local spot = world.away() + Vector3.new(0, 0, 60)
a.root.Position, b.root.Position = spot, spot + Vector3.new(3, 0, 0)
world.fire(a, "Trade", "request", b.UserId)
assert(last(b, "Trade", "invite"), "B got no invitation")
world.fire(b, "Trade", "respond", true)
world.tick(0.3)
assert(last(a, "Trade", "state") and last(b, "Trade", "state"), "no trade window state")
-- Trade packets are paced by the Guard (0.2 s per player), so every step waits a little.
world.fire(a, "Trade", "offer", 7, { mint = 1 })
world.fire(b, "Trade", "offer", 3, {})
world.tick(Trade.remoteCooldown + 0.05)
world.fire(a, "Trade", "ready", true)
world.fire(b, "Trade", "ready", true)
for _ = 1, 40 do
	world.tick(0.25)
end
assert(last(a, "Trade", "done") and last(b, "Trade", "done"), "trade never completed")
assert(pa.stars == 16 and pb.stars == 9, "stars: " .. pa.stars .. "/" .. pb.stars)
assert(pa.items.mint == 1 and pb.items.mint == 1, "ornament did not change hands")
assert(#pa.tradeLog == 1 and #pb.tradeLog == 1 and pa.tradeLog[1] == pb.tradeLog[1], "trade id missing in a log")
print("two_players trade ok")

-- Visit and heart: A walks to B's gate, hearts B; B is paid 10 s of income once per pair and cooldown.
world.fire(a, "Visit", plotIndex(b))
local visited = last(a, "Neighbors", "visited")
assert(visited and visited[2] == plotIndex(b), "A was not sent to B")
local gate = b.plot:GetPivot() * Vector3.new(-2, 6, 31)
assert((a.root.Position - gate).Magnitude < 1, "A is not at B's gate")
local likesBefore = b.plot:GetAttribute("Likes") or 0
local coinsBefore = pb.coins
world.fire(a, "NeighborHeart", plotIndex(b))
world.tick(0.5)
assert(last(b, "Neighbors", "liked") and last(a, "Neighbors", "heartOk"), "heart was not delivered")
assert((b.plot:GetAttribute("Likes") or 0) == likesBefore + 1, "heart counter")
assert(pb.coins > coinsBefore, "owner got no bonus")
local paid = pb.coins - coinsBefore
world.fire(a, "NeighborHeart", plotIndex(b))
world.tick(0.5)
assert(
	pb.coins - coinsBefore < paid * 1.5 and (b.plot:GetAttribute("Likes") or 0) == likesBefore + 1,
	"heart paid twice"
)
world.tick(Neighbors.heartCooldown + 1)
world.fire(b, "NeighborHeart", plotIndex(b)) -- own plot: refused
world.tick(Neighbors.heartGap + 0.1)
assert((b.plot:GetAttribute("Likes") or 0) == likesBefore + 1, "a heart on one's own plot counted")
world.fire(b, "NeighborHeart", plotIndex(a))
world.tick(0.5)
assert((a.plot:GetAttribute("Likes") or 0) >= 1, "B could not heart A back")
world.fire(a, "VisitHome")
assert(last(a, "Neighbors", "home"), "no way home")
print("two_players visit+heart ok")

-- Fireworks: when A's Sugar Fever starts, and later when A buys a machine, B hears about A's plot.
local function celebrations(player: any, plot: number): number
	local n = 0
	for _, args in world.messages(player, "Neighbors") do
		if args[1] == "celebrate" and args[2] == plot then
			n += 1
		end
	end
	return n
end
world.tick(Neighbors.celebrateCooldown + 1)
local base = celebrations(b, plotIndex(a))
a:SetAttribute("FeverUntil", world.workspace:GetServerTimeNow() + 60)
wait(1)
assert(
	celebrations(b, plotIndex(a)) == base + 1 and celebrations(a, plotIndex(a)) == base + 1,
	"fever firework missing"
)
wait(1)
assert(celebrations(b, plotIndex(a)) == base + 1, "firework repeated")
a:SetAttribute("FeverUntil", 0)
world.tick(Neighbors.celebrateCooldown + 1)
local machineBase = celebrations(b, plotIndex(a))
for _ = 1, 12 do
	world.buy(a, 1)
	wait(1)
	world.tick(Neighbors.celebrateCooldown + 1)
end
assert(celebrations(b, plotIndex(a)) > machineBase, "no firework for a new machine")
print("two_players fireworks ok")

-- Feeding the Glutton together: sales fill 80%, both players tap the last 20%, both are named and paid alike.
local ws = world.workspace
for _ = 1, 8 do
	world.tick(100)
	if (ws:GetAttribute("Hunger") or 0) >= 0.79 then
		break
	end
end
wait(1)
assert(
	ws:GetAttribute("FeedPhase") == "feed",
	"feeding never opened: " .. tostring(ws:GetAttribute("FeedPhase")) .. " " .. tostring(ws:GetAttribute("Hunger"))
)
local plaza = Vector3.new(4, 3, 4)
a.root.Position, b.root.Position = plaza, plaza + Vector3.new(6, 0, 0)
local taps = { [a] = 0, [b] = 0 }
local feeders = { a, b, a, b }
local i = 0
while ws:GetAttribute("FeedPhase") == "feed" and i < 200 do
	i += 1
	local who = feeders[(i - 1) % 2 + 1]
	world.fire(who, "Feed", 1)
	taps[who] += 1
	world.tick(0.2)
end
assert(ws:GetAttribute("FeedPhase") == "catch", "belly never filled after " .. i .. " taps")
assert(i >= 38 and i <= 42, "40 taps of 3 s fill the last 20%, took " .. i)
local helpers = tostring(ws:GetAttribute("FeedHelpers"))
assert(string.find(helpers, "P1", 1, true) and string.find(helpers, "P2", 1, true), "helpers: " .. helpers)
for _, who in { a, b } do
	local told = world.messages(who, "Notice")
	local rain = false
	for _, args in told do
		rain = rain or args[1] == "rain"
	end
	assert(rain, who.Name .. " was not told about the rain")
end
print("two_players feeding ok: taps A/B", taps[a], taps[b], "helpers", helpers)

-- Catching: 12 candies stand at fixed spots on the plaza, each helper is paid once, the same amount.
local Logic = require("../src/shared/Feed/Logic")
local coins = { [a] = world.progress(a).coins, [b] = world.progress(b).coins }
local rewards = { [a] = 0, [b] = 0 }
for id = 1, Feed.candies do
	local x, z = Logic.candyXZ(id)
	for _, who in { a, b } do
		who.root.Position = Vector3.new(x, 3, z)
		world.fire(who, "FeedCatch", id)
	end
	world.tick(0.4)
end
for _, who in { a, b } do
	for _, args in world.messages(who, "FeedReward") do
		rewards[who] += args[1]
	end
end
for _, who in { a, b } do
	local income = who:GetAttribute("Income") :: number
	assert(rewards[who] > 0, who.Name .. " got no catch reward")
	local seconds = rewards[who] / income
	-- the budget (partyShare of what the player earned) can cap the 30 s, never exceed it
	assert(seconds <= Feed.rewardSeconds + 0.5, who.Name .. " was paid " .. seconds .. " s of income")
	print("  ", who.Name, "paid", string.format("%.1f", seconds), "s of own income")
	assert(#world.messages(who, "FeedReward") == 1, "reward paid more than once")
end
print("two_players catching ok: paid", rewards[a], rewards[b], "(at most 30 s of own income each)")
