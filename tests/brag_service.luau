--!strict
-- The brag service: the tag follows progress, rare moments are said once and never in a flood.
local Service = require("../src/server/Brag/Service")

local function world()
	local w: any = { clock = 1000, facts = {}, tags = {}, said = {} }
	w.service = Service.new({
		now = function()
			return w.clock
		end,
		facts = function(player)
			return w.facts[player]
		end,
		name = function(player)
			return player.Name
		end,
		tag = function(player, text)
			w.tags[player] = text
		end,
		announce = function(kind, name)
			table.insert(w.said, kind .. ":" .. name)
		end,
		total = 24,
	})
	w.add = function(name: string, rebirths: number, count: number, album: boolean, galaxy: boolean)
		local player = { Name = name }
		w.facts[player] = { rebirths = rebirths, count = count, albumFull = album, galaxy = galaxy }
		w.service.stepPlayer(player)
		return player
	end
	return w
end

local w = world()
-- Joining rich is silent: the tag shows it, the server does not shout about it.
local ola = w.add("Ola", 3, 24, true, true)
w.service.step()
assert(w.tags[ola] == "★ 3 · 24/24 ◆" and #w.said == 0)

-- Crossing a moment while playing is said once, however long the facts stay that way.
local max = w.add("Max", 0, 19, false, false)
w.facts[max].count = 20
w.facts[max].galaxy = true
for _ = 1, 10 do
	w.service.stepPlayer(max)
	w.service.step()
end
assert(#w.said == 1 and w.said[1] == "galaxy:Max", table.concat(w.said, ","))
assert(w.tags[max] == "★ 0 · 20/24")

-- A rebirth rebuild drops the count and the Galaxy flag: silent, and the tag follows.
w.facts[max].rebirths = 1
w.facts[max].count = 0
w.facts[max].galaxy = false
w.service.stepPlayer(max)
w.clock += 100
w.service.step()
assert(#w.said == 2 and w.said[2] == "rebirth:Max")
assert(w.tags[max] == "★ 1 · 0/24")
-- The second run's Galaxy machine is not a first Galaxy any more: still silent.
w.facts[max].count = 20
w.facts[max].galaxy = true
w.service.stepPlayer(max)
w.clock += 100
w.service.step()
assert(#w.said == 2)

-- Two moments in the same second come out one cooldown apart, in order.
local w2 = world()
local a = w2.add("Ala", 0, 19, false, false)
local b = w2.add("Bob", 0, 10, false, false)
w2.facts[a].galaxy = true
w2.facts[b].albumFull = true
w2.service.stepPlayer(a)
w2.service.stepPlayer(b)
w2.service.step()
assert(#w2.said == 1 and w2.said[1] == "galaxy:Ala")
w2.clock += 19
w2.service.step()
assert(#w2.said == 1, "the second announcement broke the 20 s rule")
w2.clock += 1
w2.service.step()
assert(#w2.said == 2 and w2.said[2] == "album:Bob")

-- A crowd crossing at once is trimmed to the queue limit instead of spamming everyone.
local w3 = world()
for i = 1, 8 do
	local p = w3.add("P" .. i, 0, 19, false, false)
	w3.facts[p].galaxy = true
	w3.service.stepPlayer(p)
end
for _ = 1, 10 do
	w3.service.step()
	w3.clock += 25
end
assert(#w3.said <= 4, `a flood got through: {#w3.said}`)

-- Loading or leaving players (no facts) keep no tag updates and say nothing.
local ghost = { Name = "Ghost" }
w.service.stepPlayer(ghost)
w.service.remove(ola)
w.facts[ola].rebirths = 9
w.service.stepPlayer(ola) -- a fresh baseline after removal: silent again
w.clock += 100
w.service.step()
assert(#w.said == 2)

print("brag service ok")
