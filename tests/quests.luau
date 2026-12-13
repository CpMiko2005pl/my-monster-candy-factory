--!strict
local C = require("../src/shared/Quests/Config")
local Pace = require("../src/shared/Quests/Pace")
local D = require("../src/shared/Quests/Daily")
local Text = require("../src/shared/Quests/Text")
local economy = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local DAY = C.daySeconds
local N = #economy.purchases

local function ctx(count: number, rebirths: number?, undiscovered: number?): D.Context
	return { count = count, rebirths = rebirths or 0, undiscovered = undiscovered or 24, economy = economy }
end
local function ids(s: D.State): { string }
	local list = {}
	for _, q in s.quests do
		table.insert(list, q.id)
	end
	return list
end
local def: { [string]: C.Def } = {}
for _, d in C.quests do
	def[d.id] = d
end

-- the list, texts and the daily budget
assert(#C.quests >= 12 and C.perDay == 3 and DAY == 86400)
local Locales = require("../src/shared/Locales")
local titleKeys = { "collect", "gourmet", "feed", "online", "buy", "discover_s", "discover_l", "rebirth" }
for _, code in Locales.languages do
	local texts = Text[code]
	assert(texts ~= nil, code)
	for key, english in Text.en do
		local text = texts[key]
		assert(text ~= nil and text ~= "", code .. "." .. key)
		assert(select(2, text:gsub("%%s", "")) == select(2, english:gsub("%%s", "")), code .. "." .. key)
		assert(select(2, text:gsub("{[nm]}", "")) == select(2, english:gsub("{[nm]}", "")), code .. "." .. key)
	end
	for key in texts do
		assert(Text.en[key] ~= nil, code .. " extra " .. key)
	end
	for _, key in titleKeys do
		assert(texts[key] ~= nil)
	end
end
for _, d in C.quests do
	assert(d.minutes == (if d.tier == "short" then 0.5 else 1), d.id)
	assert((d.goal ~= nil) ~= (d.paceMax ~= nil), d.id)
end
assert(2 * 0.5 + 1 == 2)

-- old saves and garbage
local fresh = D.new()
assert(D.valid(fresh) and fresh.day == -1 and #fresh.quests == 0)
for _, raw in { false, "", 5, {}, { day = 1 }, { day = 1, quests = {}, stamps = {} } } do
	local loaded = D.load(raw)
	assert(D.valid(loaded) and loaded.day == -1, tostring(raw))
end
assert(D.load(nil).day == -1)
local day0 = 20000 * DAY
local first, carry0 = D.roll(fresh, day0 + 5, ctx(2), 111)
assert(D.valid(first) and carry0 == 0 and first.day == 20000 and #first.quests == 3)
assert(D.load(first) == first)

-- rolling: once per UTC day, boundary to the second, a rolled-back clock gives nothing
assert(select(1, D.roll(first, day0 + DAY - 1, ctx(2), 111)) == first)
assert(select(1, D.roll(first, day0, ctx(2), 111)) == first)
assert(select(1, D.roll(first, day0 - DAY * 5, ctx(2), 111)) == first)
for _, bad in { 0 / 0, math.huge, -math.huge, -1 } do
	local same, paid = D.roll(first, bad, ctx(2), 111)
	assert(same == first and paid == 0)
end
local next1 = D.roll(first, day0 + DAY, ctx(2), 111)
assert(next1 ~= first and next1.day == 20001 and D.valid(next1))
assert(select(1, D.roll(next1, day0 + DAY * 2 - 1, ctx(2), 111)) == next1)
local skipped = D.roll(next1, day0 + DAY * 40, ctx(2), 111)
assert(skipped.day == 20040 and #skipped.quests == 3)

-- the daily set: two short, one long, different subjects, same for the same player and day
local different = {}
for user = 1, 60 do
	local s = D.roll(fresh, day0, ctx(10, 0, 20), user)
	local again = D.roll(fresh, day0 + 3600, ctx(10, 0, 20), user)
	assert(table.concat(ids(s), ",") == table.concat(ids(again), ","))
	assert(
		def[s.quests[1].id].tier == "short"
			and def[s.quests[2].id].tier == "short"
			and def[s.quests[3].id].tier == "long"
	)
	local seen = {}
	for _, q in s.quests do
		assert(not seen[def[q.id].event], "repeated subject")
		seen[def[q.id].event] = true
		assert(q.progress == 0 and q.reward == 0 and not q.done and not q.claimed)
	end
	different[table.concat(ids(s), ",")] = true
end
assert(next(different) ~= nil)
local count = 0
for _ in different do
	count += 1
end
assert(count >= 12, "variety " .. count)
local week = {}
for d = 0, 13 do
	week[table.concat(ids(D.roll(fresh, day0 + d * DAY, ctx(10), 7)), ",")] = true
end
count = 0
for _ in week do
	count += 1
end
assert(count >= 8, "days differ")

-- never impossible and always doable in 3..15 minutes, at every stage of the game
local worstShort, worstLong = math.huge, 0
for rebirths = 0, 6 do
	for have = 0, N do
		for _, undiscovered in { 0, 5, 6, 7, 8, 12, 24 } do
			local c = ctx(have, rebirths, undiscovered)
			local list = D.eligible(c)
			local events = {}
			for _, entry in list do
				events[entry.def.event] = true
				local fast, slow = D.estimate(entry.def, entry.goal, c)
				assert(
					fast >= C.minSeconds and slow <= C.maxSeconds,
					entry.def.id .. " " .. have .. " " .. fast .. " " .. slow
				)
				worstShort = math.min(worstShort, fast)
				worstLong = math.max(worstLong, slow)
				if entry.def.event == "discover" then
					assert(undiscovered >= (entry.def.needsUndiscovered :: number))
				end
				if entry.def.event == "buy" then
					assert(have + entry.goal <= N)
				end
				if entry.def.event == "rebirth" then
					assert(have < N)
				end
				if have == 0 then
					assert(entry.def.event == "online" or entry.def.event == "discover" or entry.def.event == "buy")
				end
			end
			assert(events.online)
			local s = D.roll(fresh, day0, c, 5 + have)
			assert(#s.quests == 3 and D.valid(s))
			for _, q in s.quests do
				assert(q.goal >= 1)
			end
		end
	end
end
-- nothing about a monster when none is left, no rebirth when the factory is finished
for _, entry in D.eligible(ctx(24, 0, 0)) do
	assert(entry.def.event ~= "discover" and entry.def.event ~= "buy" and entry.def.event ~= "rebirth")
end
-- the rebirth quest appears near the end of a run and the buy quest never promises more than is left
local sawRebirth, sawBuy = false, false
for have = 0, N do
	for _, entry in D.eligible(ctx(have)) do
		sawRebirth = sawRebirth or entry.def.event == "rebirth"
		sawBuy = sawBuy or entry.def.event == "buy"
	end
end
assert(sawRebirth and sawBuy)
assert(#Pace.gaps(economy, 0) == N and Pace.most(Pace.gaps(economy, 0), 0, 0) == 0)
-- Pace stops at rebirthCap like Economy does.
local capped = (economy :: any).rebirth.rebirthCap
assert(capped and Pace.span(Pace.gaps(economy, capped), 0, N) == Pace.span(Pace.gaps(economy, capped + 20), 0, N))

-- progress: only the server's events, bad numbers do nothing
local function pick(want: string, long: boolean): D.State
	for user = 1, 500 do
		local s = D.roll(fresh, day0, ctx(10, 0, 20), user)
		for _, q in s.quests do
			if q.id == want then
				return s
			end
		end
	end
	error("no set with " .. want .. tostring(long))
end
local s = pick("gourmet_s", false)
local index = 0
for i, q in s.quests do
	if q.id == "gourmet_s" then
		index = i
	end
end
local t = day0 + 100
for _, bad in { 0, -1, 0 / 0, math.huge, -math.huge } do
	local same, done = D.record(s, "gourmet", bad, 10, t)
	assert(same == s and done == 0)
end
assert(select(1, D.record(s, "nonsense", 1, 10, t)) == s)
assert(select(1, D.record(s, "gourmet", 1, 10, day0 - 1)) == s, "yesterday")
assert(select(1, D.record(s, "gourmet", 1, 10, day0 + DAY)) == s, "tomorrow before roll")
assert(select(1, D.record(s, "gourmet", 1, 10, 0 / 0)) == s)
local running = s
for i = 1, 4 do
	local nextState, done = D.record(running, "gourmet", 1, 10, t + i)
	assert(done == 0 and nextState.quests[index].progress == i and D.valid(nextState))
	running = nextState
end
assert(running.quests[index].reward == 0 and select(2, D.claim(running, index, t)) == 0)
local finished, done = D.record(running, "gourmet", 1, 7.9, t + 5)
assert(done == 1 and finished.quests[index].done and finished.quests[index].progress == 5)
assert(finished.quests[index].reward == math.floor(7.9 * 60 * 0.5) and D.valid(finished))
local again, doneAgain = D.record(finished, "gourmet", 50, 9999, t + 6)
assert(
	doneAgain == 0 and again.quests[index].reward == finished.quests[index].reward and again.quests[index].progress == 5
)
-- a huge amount is capped; a tiny rate pays at least the floor
local tiny = D.record(running, "gourmet", 1e9, 0, t + 7)
assert(tiny.quests[index].progress == 5 and tiny.quests[index].reward == C.minRate * 30)
local nan = select(1, D.record(running, "gourmet", 1, 0 / 0, t + 7))
assert(nan.quests[index].reward == C.minRate * 30)
assert(D.coins(1, 1e300) == 1e15 and D.coins(1, 100) == 6000 and D.coins(0.5, 100) == 3000)

-- claiming: once, only when done, only today, only a real index
assert(select(2, D.claim(finished, index, t)) == finished.quests[index].reward)
local claimed, coins = D.claim(finished, index, t + 10)
assert(coins == finished.quests[index].reward and claimed.quests[index].claimed and D.valid(claimed))
assert(select(2, D.claim(claimed, index, t + 11)) == 0 and select(1, D.claim(claimed, index, t)) == claimed)
for _, bad in { 0, 4, -1, 1.5, "1", false, 0 / 0, math.huge } do
	assert(select(2, D.claim(finished, bad, t)) == 0)
end
assert(select(2, D.claim(finished, index, day0 + DAY)) == 0 and select(2, D.claim(finished, index, day0 - 1)) == 0)
assert(finished.quests[index].claimed == false)

-- an unclaimed reward is paid when the new day starts, exactly once, and a late claim does nothing
local carried, paid = D.roll(finished, day0 + DAY + 1, ctx(10, 0, 20), 5)
assert(paid == finished.quests[index].reward and carried.day == day0 / DAY + 1)
assert(select(2, D.roll(carried, day0 + DAY + 2, ctx(10, 0, 20), 5)) == 0)
assert(select(2, D.claim(carried, index, day0 + DAY + 1)) == 0)
local _, none = D.roll(claimed, day0 + DAY, ctx(10, 0, 20), 5)
assert(none == 0, "claimed rewards are not paid twice")
-- no penalty for a skipped day: the list is simply new
local missed = D.roll(fresh, day0 + 30 * DAY, ctx(10), 5)
assert(#missed.quests == 3 and select(2, D.roll(fresh, day0 + 30 * DAY, ctx(10), 5)) == 0)

-- throttled subjects
local g = pick("collect_s", false)
local ci = 0
for i, q in g.quests do
	if q.id == "collect_s" then
		ci = i
	end
end
local c1 = D.record(g, "collect", 1, 5, t)
assert(c1.quests[ci].progress == 1)
assert(select(1, D.record(c1, "collect", 1, 5, t + C.collectGap - 1)) == c1)
assert(select(1, D.record(c1, "collect", 1, 5, t - 3)) == c1, "clock back")
assert(D.record(c1, "collect", 99, 5, t + C.collectGap).quests[ci].progress == 2)
local cs = g
local reached = 0
for i = 0, 29 do
	cs = D.record(cs, "collect", 1, 5, t + i * C.collectGap)
	reached = i + 1
end
assert(cs.quests[ci].done and reached == 30 and 29 * C.collectGap >= 280)
local f = pick("feed_s", false)
local fi = 0
for i, q in f.quests do
	if q.id == "feed_s" then
		fi = i
	end
end
local f1 = D.record(f, "feed", 100000, 5, t)
assert(f1.quests[fi].progress == C.caps.feed)
local f2 = D.record(f1, "feed", 100, 5, t + 3)
assert(f2.quests[fi].progress == C.caps.feed + 3 + C.feedSlack)
assert(select(1, D.record(f2, "feed", 1, 5, t)) == f2)

-- a tampered state is refused (the client never sends state, but saves are checked anyway)
local function tamper(change: (any) -> ()): boolean
	local copy = D.load(finished)
	local clone = { day = copy.day, quests = {}, stamps = { collect = -1, feed = -1, online = -1 } }
	for i, q in copy.quests do
		clone.quests[i] = table.clone(q)
	end
	change(clone)
	return D.valid(clone)
end
assert(tamper(function() end))
assert(not tamper(function(x)
	x.quests[1].done = true
end))
assert(not tamper(function(x)
	x.quests[1].reward = 100
end))
assert(not tamper(function(x)
	x.quests[1].claimed = true
end))
assert(not tamper(function(x)
	x.quests[1].progress = x.quests[1].goal + 1
end))
assert(not tamper(function(x)
	x.quests[1].goal = 0
end))
assert(not tamper(function(x)
	x.quests[1].minutes = 60
end))
assert(not tamper(function(x)
	x.quests[1].id = "free_money"
end))
assert(not tamper(function(x)
	x.quests[index].reward = 1e300
end))
assert(not tamper(function(x)
	x.quests[1].progress = 0 / 0
end))
assert(not tamper(function(x)
	x.stamps.collect = 0 / 0
end))
assert(not tamper(function(x)
	x.quests[4] = x.quests[1]
end))
assert(not tamper(function(x)
	x.day = 1.5
end))

-- the view for the client
local view = D.view(finished, t)
assert(#view.rows == 3 and view.resetIn == day0 + DAY - t)
assert(D.view(finished, day0 + DAY * 3).resetIn == 0)
for _, row in view.rows do
	assert(row.unit == (if row.event == "feed" or row.event == "online" then "seconds" else "count"))
end
print("quests ok", worstShort, worstLong)
