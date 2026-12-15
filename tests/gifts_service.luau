--!strict
-- The gift service against a fake world: early claims, strangers, floods and server changes.
local Logic = require("../src/shared/Gifts/Logic")
local Service = require("../src/server/Gifts/Service")

local day = 86400
local function world(rate: number)
	local w: any = {
		clock = 1000,
		unix = 20000 * day + 3600,
		coins = 0,
		ok = true,
		feverWorks = true,
		fevers = 0,
		saved = Logic.new(),
		views = {},
		results = {},
	}
	local player = { UserId = 7 }
	w.player = player
	w.service = Service.new({
		now = function()
			return w.clock
		end,
		unix = function()
			return w.unix
		end,
		serverNow = function()
			return 5e6 + w.clock
		end,
		allowed = function()
			return w.ok
		end,
		state = function()
			return w.saved
		end,
		store = function(_, state)
			w.saved = state
		end,
		rate = function()
			return rate
		end,
		pay = function(_, coins)
			w.coins += coins
		end,
		fever = function()
			if w.feverWorks then
				w.fevers += 1
			end
			return w.feverWorks
		end,
		publish = function(_, view)
			table.insert(w.views, view)
		end,
		result = function(_, reward)
			table.insert(w.results, reward)
		end,
	})
	-- Advances both clocks together, banking once a second like the real heartbeat.
	w.play = function(seconds: number)
		w.service.stepPlayer(player) -- anchor the join second, like the first heartbeat in game
		for _ = 1, seconds do
			w.clock += 1
			w.unix += 1
			w.service.stepPlayer(player)
		end
	end
	return w
end

-- Too early is free: a thousand claims in the first minutes open nothing and pay nothing.
local early = world(10)
early.play(60)
for _ = 1, 1000 do
	assert(early.service.claim(early.player) == nil)
end
assert(early.coins == 0 and early.saved.claimed == 0 and #early.results == 0)

-- At 3 minutes the first package opens once and pays 30 s of income.
early.play(120)
local first = early.service.claim(early.player)
assert(first and first.coins == 300 and early.coins == 300)
assert(early.service.claim(early.player) == nil and early.coins == 300)

-- A stranger (no plot, dead, too far, session closed) never opens anything,
-- and their played time is not banked by claim attempts either.
local stranger = world(10)
stranger.ok = false
stranger.play(300) -- stepping only runs for loaded, owned plots in the real game; claims still refused
assert(stranger.service.claim(stranger.player) == nil and stranger.coins == 0)

-- Changing server: the saved counters are all the new server has, and they are enough.
local hopper = world(10)
hopper.play(200)
assert(hopper.service.claim(hopper.player) ~= nil)
local savedAtLeave = hopper.saved
local rejoined = world(10)
rejoined.saved = savedAtLeave
rejoined.play(200) -- 400 s today in total: still short of the 8 minute package
assert(rejoined.service.claim(rejoined.player) == nil, "the second server paid package 1 again")
rejoined.play(80) -- 480 s: package 2, exactly once
local second = rejoined.service.claim(rejoined.player)
assert(second and second.index == 2 and rejoined.coins == 600)
assert(rejoined.service.claim(rejoined.player) == nil)

-- The Frenzy package only counts as opened when the Frenzy really starts.
local frenzy = world(10)
frenzy.play(900)
frenzy.service.claim(frenzy.player) -- 1
local two = frenzy.service.claim(frenzy.player) -- 2 is already due at 900 s, so it opens next
assert(two and two.index == 2)
frenzy.feverWorks = false
assert(frenzy.service.claim(frenzy.player) == nil and frenzy.saved.claimed == 2)
frenzy.feverWorks = true
local three = frenzy.service.claim(frenzy.player)
assert(three and three.kind == "fever" and frenzy.fevers == 1 and frenzy.saved.claimed == 3)

-- The published view tells the truth: the next opening time is real server time.
local timed = world(10)
timed.play(1)
local view = timed.views[#timed.views]
assert(view and view.ready == false and view.claimed == 0)
assert(math.abs(view.nextAt - (5e6 + timed.clock + 179)) <= 1, "nextAt is not 3 minutes away")
timed.play(179)
view = timed.views[#timed.views]
assert(view.ready == true, "the package did not flip to ready at 3 minutes")

-- A whole day of honest play opens five packages and no more, for 270 s of income in coins.
local full = world(10)
full.play(2400)
local opened = 0
while full.service.claim(full.player) do
	opened += 1
end
assert(opened == 5 and full.coins == 2700 and full.saved.decor == true)
full.play(3600)
assert(full.service.claim(full.player) == nil)

-- Leaving banks the last seconds, and a removed player is no longer tracked.
local leaver = world(10)
leaver.play(30)
leaver.service.remove(leaver.player)
assert(leaver.saved.elapsed >= 30 and not leaver.service.tracked(leaver.player))

print("gifts service ok")
