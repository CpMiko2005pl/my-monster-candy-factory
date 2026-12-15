--!strict
-- Abuse tests of the server rules: the bot, the flood, the stranger and the broken packet.
local Config = require("../src/shared/Clicks/Config")
local Service = require("../src/server/Clicks/Service")

local function world(rate: number)
	local w: any = { clock = 1000, coins = 0, ok = true, attrs = {} :: { [string]: number } }
	local player = { UserId = 7 }
	w.player = player
	w.service = Service.new({
		now = function()
			return w.clock
		end,
		serverNow = function()
			return 5e6 + w.clock
		end,
		allowed = function()
			return w.ok
		end,
		rate = function()
			return rate
		end,
		pay = function(_, coins)
			w.coins += coins
		end,
		publish = function(_, key, value)
			w.attrs[key] = value
		end,
	})
	return w
end

local rate = 200
-- Counts what clicking added while the Frenzy was off and while it was on.
local function run(packetsPerSecond: number, perPacket: { number }, seconds: number)
	local w = world(rate)
	local calm, fever = 0, 0
	local feverTime = 0
	local steps = seconds * packetsPerSecond
	for i = 1, steps do
		w.clock += 1 / packetsPerSecond
		local inFever = w.service.state(w.player) and w.clock < (w.service.state(w.player) :: any).feverUntil
		local paid = w.service.tap(w.player, perPacket[(i - 1) % #perPacket + 1])
		if inFever then
			fever += paid
			feverTime += 1 / packetsPerSecond
		else
			calm += paid
		end
	end
	w.feverTime = feverTime
	return w, calm, fever, feverTime
end

-- The fastest honest player the rules allow: 4 packets a second, 10 taps a second (2, 3, 2, 3 ...).
local human, humanCalm, humanFever, humanTime = run(4, { 2, 3 }, 60)
-- The cheater: one thousand taps per second, in a thousand packets per second.
local bot, botCalm, botFever, botTime = run(1000, { 1 }, 60)
-- Another one sends packets of 1000 taps, four times a second.
local fat = run(4, { 1000 }, 60)

-- Over any stretch the clicks pay at most cap x income per second, feverCap x while a Frenzy runs, plus the bank.
local function ceiling(feverTime: number): number
	return (Config.cap * (60 - feverTime) + Config.feverCap * (feverTime + 1) + 2 * Config.bank) * rate
end
for name, w in { human = human, bot = bot, fat = fat } do
	assert(w.coins <= ceiling(w.feverTime), `{name} earned {w.coins}, ceiling {ceiling(w.feverTime)}`)
end
assert(botFever <= (Config.feverCap * (botTime + 1) + Config.bank) * rate, `bot in Frenzy {botFever}`)
assert(humanFever <= (Config.feverCap * (humanTime + 1) + Config.bank) * rate, `human in Frenzy {humanFever}`)
assert(botCalm <= (Config.cap * 60 + Config.bank) * rate, `bot calm {botCalm}`)
assert(bot.coins <= human.coins * 1.1 + rate, `the bot earned {bot.coins}, a fast player {human.coins}`)
assert(fat.coins <= human.coins * 1.1 + rate, `packets of 1000 earned {fat.coins}`)
-- Clicking is worth real money but never more than the contract: 40% of income, double in a Frenzy.
assert(humanCalm > 0.25 * rate * 20, "clicking must pay something")

-- Balance over 10 minutes: the fastest clicker adds at most 40% of income outside a Frenzy and under double overall.
local long, longCalm, longFever, longTime = run(4, { 2, 3 }, 600)
assert(longCalm <= 0.4 * rate * (600 - longTime) + Config.bank * rate * 2, `calm share {longCalm / (rate * 600)}`)
assert(long.coins <= 0.9 * rate * 600, `the fast clicker added {long.coins / (rate * 600)} of income`)
assert(longTime <= 600 * 0.25, `Frenzy ran {longTime} s of 600`)
assert(long.service.state(long.player).fevers >= 8, "a Frenzy still comes about once a minute")

-- A young factory (2 coins/s): the coin floors. A child tapping 4 a second gets minCapCoins per second, and the bot
-- or the fat packets get no more than the child.
do
	local low = 2
	local function lowRun(packetsPerSecond: number, perPacket: number, seconds: number)
		local w = world(low)
		local calm, feverTime = 0, 0
		for _ = 1, seconds * packetsPerSecond do
			w.clock += 1 / packetsPerSecond
			local st = w.service.state(w.player) :: any
			local inFever = st and w.clock < st.feverUntil
			local paid = w.service.tap(w.player, perPacket)
			if inFever then
				feverTime += 1 / packetsPerSecond
			else
				calm += paid
			end
		end
		return w.coins, calm, feverTime
	end
	local kid, kidCalm, kidFever = lowRun(4, 1, 60)
	local botLow = lowRun(1000, 1, 60)
	local fatLow = lowRun(4, 1000, 60)
	local ceil = Config.minCapCoins * (60 - kidFever) + Config.feverMinCapCoins * (kidFever + 1) + 4 * Config.bank * low
	assert(kid <= ceil, `child at income 2 earned {kid}, ceiling {ceil}`)
	assert(kidCalm >= 0.9 * Config.minCapCoins * (60 - kidFever) - 2, `child calm {kidCalm} in {60 - kidFever} s`)
	assert(botLow <= kid * 1.1 + 2 * Config.feverMinTapCoins, `bot at income 2 earned {botLow}, child {kid}`)
	assert(
		fatLow <= kid * 1.1 + 2 * Config.feverMinTapCoins,
		`packets of 1000 at income 2 earned {fatLow}, child {kid}`
	)
	-- A calm child, 1.5 taps a second, gets exactly one coin per tap.
	local w = world(low)
	for _ = 1, 30 do
		w.clock += 2 / 3
		w.service.tap(w.player, 1)
	end
	assert(w.coins >= 29 and w.coins <= 30, `30 calm taps paid {w.coins}`)
end

-- Frenzy pays, but capped at 2x income for its 10 s (plus the bank).
local f = world(rate)
local before = f.coins
for _ = 1, 400 do
	f.clock += 0.05
	f.service.tap(f.player, 1)
end
assert(f.coins - before <= (Config.cap * 20 + Config.feverCap * Config.feverSeconds + 2 * Config.bank) * rate)

-- A stranger (not allowed: wrong plot, dead, too far, session not active) gets nothing and keeps no state.
local s = world(rate)
s.ok = false
for _ = 1, 100 do
	s.clock += 0.1
	assert(s.service.tap(s.player, 5) == 0)
end
assert(s.coins == 0 and s.service.state(s.player) == nil and s.attrs.Combo == nil)

-- Broken packets: nan, zero, negative, strings, tables, infinity.
local b = world(rate)
for _, v in { 0 / 0, 0, -3, math.huge, -math.huge, "5", {}, false, 0.5 } do
	b.clock += 1
	local paid = b.service.tap(b.player, v :: any)
	assert(paid == 0 or (v == math.huge and paid <= rate), `packet {tostring(v)} paid {paid}`)
	assert(b.coins <= rate * 2)
end

-- Zero income pays nothing, however much is tapped.
local z = world(0)
for _ = 1, 50 do
	z.clock += 0.25
	z.service.tap(z.player, 2)
end
assert(z.coins == 0)

-- The bar and the Frenzy are published, and drop back to zero after the Frenzy and the idle drain.
local p = world(rate)
for _ = 1, 100 do
	p.clock += 0.25
	p.service.tap(p.player, 1)
	if p.attrs.FeverUntil and p.attrs.FeverUntil > 0 then
		break
	end
end
assert(p.attrs.FeverUntil and p.attrs.FeverUntil > 5e6 + p.clock, "FeverUntil is in server time")
assert(p.attrs.Combo == 100)
p.clock += Config.feverSeconds + 1
p.service.step()
assert(p.attrs.FeverUntil == 0 and p.attrs.Combo == 0)

-- Players do not share anything; leaving clears the state.
local one = world(rate)
local two = { UserId = 8 }
one.service.tap(one.player, 5)
one.service.tap(two, 1)
assert(one.service.state(one.player) ~= one.service.state(two))
one.service.remove(two)
assert(one.service.state(two) == nil)
print("clicks service ok", math.floor(human.coins), math.floor(bot.coins))
