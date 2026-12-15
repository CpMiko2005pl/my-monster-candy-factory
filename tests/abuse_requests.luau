--!strict
-- Every request from docs/LACZNIK.md with forged arguments: nothing may change and nothing may error.
local Harness = require("./abuse_harness")
local serde = require("@lune/serde")

local world = Harness.new()
local player = world.join(1)
assert(player:GetAttribute("Ready") == true, "player did not finish loading")
world.buy(player, 3)

local function state(): string
	local p = world.progress(player)
	return serde.encode("json", {
		coins = p.coins,
		count = p.count,
		rebirths = p.rebirths,
		settings = p.settings,
		gift = p.gift,
		album = p.album,
		levels = p.levels,
	})
end

local nan = 0 / 0
local hostile: { any } = {
	nan,
	math.huge,
	-math.huge,
	-1,
	0,
	1.5,
	2 ^ 53,
	"1",
	"",
	"nan",
	string.rep("x", 200000),
	"\0",
	"\255\254",
	true,
	false,
	{},
	{ 1, 2, 3 },
	{ coins = 1e12 },
	setmetatable({}, {
		__index = function()
			error("trap")
		end,
		__eq = function()
			return true
		end,
	}),
	function() end,
}

local before = state()
local shots = 0
local function fire(name: string, ...: any)
	world.clock += 5 -- past every cooldown, so only validation can stop the request
	world.stand(player, world.padOf(player))
	world.fire(player, name, ...)
	shots += 1
end

for _, name in { "ClaimGift", "Rebirth", "Quote", "ShopOpened" } do
	-- these take no arguments, so any argument makes the request invalid
	for _, value in hostile do
		fire(name, value)
	end
	fire(name, nil)
	fire(name, nil, nil)
end
for _, name in { "ServeGourmet", "Like" } do
	fire(name)
	fire(name, nil)
	fire(name, 1, 1)
	for _, value in hostile do
		fire(name, value)
	end
end
fire("Like", 7)
fire("LevelUp")
fire("LevelUp", "strawberry_machine")
fire("LevelUp", "strawberry_machine", 1, 1)
for _, value in hostile do
	fire("LevelUp", value, 1)
	if value ~= 1 and value ~= -1 then
		fire("LevelUp", "strawberry_machine", value)
	end
end
for _, id in { "golden_chimney", "STRAWBERRY_MACHINE", "strawberry_machine ", "levels" } do
	fire("LevelUp", id, -1)
end
fire("SetSetting")
fire("SetSetting", "music")
fire("SetSetting", "music", false, false)
for _, key in hostile do
	fire("SetSetting", key, false)
	fire("SetSetting", "music", key == false and "off" or key == true and "on" or key)
	fire("SetSetting", "language", key)
end
for _, key in { "coins", "count", "rebirths", "Music", "language " } do
	fire("SetSetting", key, true)
end
fire("SetSetting", "language", "xx")
assert(state() == before, "forged arguments changed the profile:\n" .. before .. "\n" .. state())
assert(world.quotes == 0, "forged Quote reached the shop")

-- Events the server only sends must ignore whatever a client fires into them, and unknown names go nowhere.
for _, name in { "Snapshot", "Notice", "GourmetOrder", "GourmetResult", "GiveCoins", "Buy" } do
	fire(name, 1e12)
end
assert(state() == before, "a server-to-client event accepted input")

-- A dead, far away or NaN-positioned character may not act.
local gift = function()
	fire("ClaimGift")
end
player.humanoid.Health = 0
gift()
player.humanoid.Health = 100
for _, x in { nan, math.huge, 1e9 } do
	world.clock += 5
	player.root.Position = require("@lune/roblox").Vector3.new(x, 3, 0)
	world.fire(player, "ClaimGift")
end
assert(state() == before, "a request from a dead, distant or NaN character was accepted")

-- The honest request still works, so the checks above tested a live server.
fire("SetSetting", "music", false)
assert(world.progress(player).settings.music == false, "valid SetSetting was refused")
print(`abuse_requests: {shots} forged requests rejected`)
