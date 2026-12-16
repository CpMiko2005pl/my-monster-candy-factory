--!strict
-- One child bot playing 45 minutes on the real server (tests/abuse_harness, the harness tests/soak/World
-- was adapted from). Unlike the soak world this keeps the real prices from src/shared/Purchases.json:
-- the soak divides them by 1500, which is fine for saves and money but useless for how the game feels.
-- Usage: lune run tests/kids/Run.luau <bot> <seed> [minutes]   (bot: klikacz|ulepszacz|zbieracz|roztargniony|maluch)
-- Prints one JSON line: summary plus a timeline sample every 30 s of game time.
local Stars = require("../../src/shared/Stars/Config")
local Feed = require("../../src/shared/Feed/Logic")
local Harness = require("../abuse_harness")
local Levels = require("../../src/shared/Levels")
local Economy = require("../../src/shared/Economy")
local Nudge = require("../../src/shared/Nudge")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local args = require("@lune/process").args

local botName: string = args[1] or "klikacz"
local seed: number = tonumber(args[2]) or 1
local minutes: number = tonumber(args[3]) or 45
local DT = 0.25
local END = minutes * 60

math.randomseed(seed * 10000 + 4242)
local rngState = (seed * 7919 + 17) % 2147483646 + 1
local function rnd(): number
	rngState = rngState * 48271 % 2147483647
	return rngState / 2147483647
end
local function range(a: number, b: number): number
	return a + rnd() * (b - a)
end
local function chance(p: number): boolean
	return rnd() < p
end

local w = Harness.new()
local player = w.join(1)
local c = w.config
w.stand(player, w.away())
local t0clock = w.clock
local t0server = w.unix + w.clock
local function now(): number -- game seconds since join (server clock scale)
	return w.clock - t0clock
end
local function serverNow(): number
	return w.unix + w.clock
end
local function p(): any
	return w.progress(player)
end

-- Per-bot behaviour. taps: taps per second while present and standing still.
-- spend: cheapest = cheapest factory offer or +1 level; upgradeAll = the panel's "Ulepsz wszystko"
-- (src/client/Levels: budget = whole wallet, then +1 of the best gain/price until the budget runs out);
-- factory = factory purchases only; random = a random affordable thing.
-- nudge: chance to act on the "stuck" hint (src/shared/Nudge, the card of src/client/Nudge) when it appears.
local cfg: any = {
	klikacz = { taps = range(5, 8), collectEvery = 6, spendEvery = 1.5, spend = "cheapest", catch = 0.7, serve = 0.8 },
	ulepszacz = { taps = 1.5, collectEvery = 8, spendEvery = 3, spend = "upgradeAll", catch = 0.5, serve = 0.6 },
	zbieracz = {
		taps = 0.5,
		collectEvery = 4,
		spendEvery = 4,
		spend = "factory",
		catch = 0.7,
		serve = 0.9,
		nudge = 0.5,
	},
	roztargniony = {
		taps = 2,
		collectEvery = 10,
		spendEvery = 5,
		spend = "sensible",
		catch = 0.6,
		serve = 0.7,
		absent = true,
	},
	maluch = { taps = 0, collectEvery = 15, spendEvery = 5, spend = "random", catch = 0.4, serve = 0.4, nudge = 0.5 },
}
local B = assert(cfg[botName], "unknown bot " .. botName)

local stats: any = {
	bot = botName,
	seed = seed,
	tapsSent = 0,
	fevers = 0,
	tips = 0,
	surprisesSeen = 0,
	surprisesCaught = 0,
	earnedClicks = 0,
	earnedMissions = 0,
	earnedSurprises = 0,
	earnedTips = 0,
	spentLevels = 0,
	beltAt = -1,
	rebirthAt = -1,
	maxStuck = 0,
	nudges = 0,
	nudgeActs = 0,
}
local timeline: { any } = {}
local novelAt: { number } = { 0 }
local lastNovel = 0
local absentTotal = 0 -- roztargniony's time away: boredom is measured in time actually spent playing
local buyTimes: { number } = {}
local buyPresent: { number } = {} -- the same purchases in time actually spent playing (roztargniony's absence cut out)
local starFirstAt, starAllAt, starsAt10 = -1, -1, -1
local shopOrder: { string } = {}
for id in Stars.items do
	table.insert(shopOrder, id)
end
table.sort(shopOrder, function(a, b)
	local x, y = Stars.items[a].price, Stars.items[b].price
	return if x ~= y then x < y else a < b
end)
local function pnow(): number
	return now() - absentTotal
end
local lastBuyAt = 0 -- last purchase (pad, level, star-shop item) in time spent playing: the client's idle clock
local function novel()
	local t = pnow()
	if t > lastNovel then
		lastNovel = t
		table.insert(novelAt, t)
	end
end

-- Prices the bot can see, worked out like the client does (Shared.Levels / Shared.Economy, discount 1:
-- the bots never buy Golden Recipes, so PriceMult stays 1).
local function levelOptions(prog: any): { any }
	local out = {}
	for i, item in c.purchases do
		if Levels.owned(c, prog, i) and Levels.get(prog, item.id) < Levels.cap(c, prog, i) then
			table.insert(out, { kind = "level", index = i, id = item.id, price = Levels.cost(c, prog, i) })
		end
	end
	return out
end
local function factoryOptions(prog: any): { any }
	local out = {}
	for _, i in Levels.offers(c, prog) do
		table.insert(out, { kind = "factory", index = i, id = c.purchases[i].id, price = Economy.priceAt(c, prog, i) })
	end
	return out
end
local function affordable(prog: any, money: number): { any }
	local out = {}
	for _, list in { factoryOptions(prog), levelOptions(prog) } do
		for _, o in list do
			if o.price <= money then
				table.insert(out, o)
			end
		end
	end
	if prog.count == #c.purchases then
		table.insert(out, { kind = "rebirth", index = 0, id = "", price = 0 })
	end
	return out
end
local function cheapest(list: { any }): any
	local best = nil
	for _, o in list do
		if not best or o.price < best.price then
			best = o
		end
	end
	return best
end

-- Server messages, consumed incrementally (w.sent only grows).
local msgAt = 0
local activeSurprise: any = nil -- {kind, id, data, chase, chaseFrom, ours}
local pendingOrder: any = nil -- {id, expiresAt, serveFrom, want}
local missionFollow: { [number]: boolean } = {}
local function followsMission(prog: any): boolean
	if botName ~= "maluch" then
		return true
	end
	local idx = prog.mission and prog.mission.index or 0
	if missionFollow[idx] == nil then
		missionFollow[idx] = chance(0.5) -- the little one ignores half of the cards
	end
	return missionFollow[idx]
end
local function readMessages()
	while msgAt < #w.sent do
		msgAt += 1
		local m = w.sent[msgAt]
		if m.to ~= player then
			continue
		end
		if m.name == "Surprise" then
			local kind, id, data = m.args[1], m.args[2], m.args[3]
			if data.phase == "start" then
				stats.surprisesSeen += 1
				local prog = p()
				local want = chance(B.catch)
				if prog and prog.mission and prog.mission.kind == "catch" and followsMission(prog) then
					want = true
				end
				activeSurprise =
					{ kind = kind, id = id, data = data, chase = want, chaseFrom = now() + range(0.8, 2), ours = false }
			elseif data.phase == "burst" then
				if activeSurprise and activeSurprise.id == id and activeSurprise.ours then
					stats.surprisesCaught += 1
					stats.earnedSurprises += data.coins or 0
					novel()
				end
				if activeSurprise and activeSurprise.id == id then
					activeSurprise = nil
				end
			elseif data.phase == "end" then
				if activeSurprise and activeSurprise.id == id then
					activeSurprise = nil
				end
			elseif data.phase == "hit" and activeSurprise and activeSurprise.id == id then
				activeSurprise.data.hits = data.hits
			end
		elseif m.name == "GourmetOrder" then
			local o = m.args[1]
			local prog = p()
			local want = chance(B.serve)
			if prog and prog.mission and prog.mission.kind == "gourmet" and followsMission(prog) then
				want = true
			end
			pendingOrder = { id = o.id, expiresAt = o.expiresAt, serveFrom = now() + range(1, 3), want = want }
		elseif m.name == "GourmetResult" then
			if m.args[2] then
				stats.tips += 1
				stats.earnedTips += m.args[3] or 0
			end
			if pendingOrder and pendingOrder.id == m.args[1] then
				pendingOrder = nil
			end
		end
	end
end

-- Novelty ("a new thing"): a purchase, a level, a finished mission, a caught surprise, a Frenzy, a rebirth.
local prev: any = { count = 0, ahead = 0, levels = 0, items = 0, mission = 0, rebirths = 0, fever = false }
local function observe()
	local prog = p()
	if not prog then
		return
	end
	local levels = 0
	for _, v in prog.levels or {} do
		levels += v - 1
	end
	local ahead = 0
	for _ in prog.ahead or {} do
		ahead += 1
	end
	local items = 0
	for _ in prog.items or {} do
		items += 1
	end
	if
		prog.count ~= prev.count
		or ahead ~= prev.ahead
		or levels ~= prev.levels
		or items ~= prev.items
		or prog.rebirths ~= prev.rebirths
	then
		lastBuyAt = pnow()
	end
	prev.items = items
	local mission = prog.mission and prog.mission.index or 0
	local fever = (player:GetAttribute("FeverUntil") or 0) > 0
	if fever and not prev.fever then
		stats.fevers += 1
		novel()
	end
	if prog.count > prev.count then
		for _ = 1, prog.count - prev.count do
			table.insert(buyTimes, math.floor(now()))
			table.insert(buyPresent, math.floor(pnow()))
		end
	end
	if prog.count > prev.count or ahead > prev.ahead or levels > prev.levels or mission > prev.mission then
		novel()
	end
	if prog.rebirths > prev.rebirths then
		novel()
	end
	prev.levels = levels
	stats.peakCount = math.max(stats.peakCount or 0, prog.count)
	stats.peakLevels = math.max(stats.peakLevels or 0, levels)
	prev.count, prev.ahead, prev.mission, prev.rebirths, prev.fever =
		prog.count, ahead, math.max(prev.mission, mission), prog.rebirths, fever
	if stats.beltAt < 0 and Levels.belt(c, prog) then
		stats.beltAt = now()
	end
	if stats.rebirthAt < 0 and prog.rebirths > 0 then
		stats.rebirthAt = now()
	end
end

-- Mission rewards land inside whatever action finished the card, so credit them by watching the card.
local seenMission = 0
local seenReward = 0
local function missionCredit()
	local prog = p()
	if not prog or not prog.mission then
		return
	end
	if prog.mission.index > seenMission and seenMission > 0 then
		stats.earnedMissions += seenReward
	end
	seenMission = prog.mission.index
	seenReward = prog.mission.reward or 0
end

local function tick(dt: number)
	w.tick(dt)
	readMessages()
	missionCredit()
	observe()
end

-- Walking: leaving for a pad or the pile takes distance/baseSpeed seconds with no taps (the player is
-- parked on neutral ground meanwhile, so the pile and pad edge triggers behave like real walking).
local SPEED = 16
local trip: any = nil -- {dest: "pile"|"pad"|"padA1"|"padA2", phase: "go"|"wait"|"back", at: number, rebirth: boolean?}
local function spotOf(dest: string): any
	local prog = p()
	if dest == "pile" then
		return w.pile()
	end
	if dest == "pad" then
		return w.padOf(player)
	end
	local k = tonumber(string.sub(dest, 5)) or 1
	local alternate = prog.count % 2 == 1
	return Vector3.new((if alternate then 13 else 4) - 9 * k, 0, if alternate then 18 else 14)
end
local function travelTime(dest: string): number
	local from: any = w.away()
	local to: any = spotOf(dest)
	return math.clamp((to - from).Magnitude / SPEED, 0.4, 4)
end
local function startTrip(dest: string, rebirth: boolean?)
	w.stand(player, w.away())
	trip = { dest = dest, phase = "go", at = now() + travelTime(dest), rebirth = rebirth or false }
end
local function stepTrip()
	if not trip then
		return
	end
	if trip.phase == "go" and now() >= trip.at then
		w.stand(player, spotOf(trip.dest))
		trip.phase = "wait"
		trip.at = now() + DT -- one server tick while standing there does the buying/collecting
	elseif trip.phase == "wait" and now() >= trip.at then
		if trip.rebirth then
			w.fire(player, "Rebirth")
			readMessages()
			missionCredit()
			observe()
		end
		w.stand(player, w.away())
		trip.phase = "back"
		trip.at = now() + travelTime(trip.dest)
	elseif trip.phase == "back" and now() >= trip.at then
		trip = nil
	end
end
-- Taps, sent like the real client: a packet every 0.25 s with at most maxPerPacket taps in it.
local tapAcc = 0
local maluchRate, maluchRateUntil = 0, 0
local tapBoostUntil = 0 -- "tap the belt" hint acted on: a few busy seconds
local function tapsPerSecond(): number
	if now() < tapBoostUntil then
		return math.max(3, B.taps)
	end
	if botName ~= "maluch" then
		return B.taps
	end
	if now() >= maluchRateUntil then
		maluchRate = range(0, 5)
		maluchRateUntil = now() + range(2, 5)
	end
	return maluchRate
end
local function sendTaps(dt: number)
	local prog = p()
	if not prog or prog.count == 0 then
		return
	end
	tapAcc += tapsPerSecond() * dt
	local n = math.min(5, math.floor(tapAcc))
	if n < 1 then
		return
	end
	tapAcc -= n
	local before, beforeMissionAt = prog.coins, stats.earnedMissions
	w.fire(player, "Tap", n)
	readMessages()
	missionCredit()
	stats.tapsSent += n
	local missionPart = stats.earnedMissions - beforeMissionAt
	stats.earnedClicks += math.max(0, p().coins - before - missionPart)
	observe()
end

local function fireLevel(id: string, amount: number)
	local prog = p()
	local before = prog.coins
	w.fire(player, "LevelUp", id, amount)
	readMessages()
	missionCredit()
	local spent = before - p().coins
	if spent > 0 then
		stats.spentLevels += spent
	end
	observe()
end

-- Holding the Upgrade button of one machine sign (src/client/Levels/Widgets.luau, hold = true): the first level comes
-- after 0.39 s, then a level every 0.5 s, each gap 0.8 times the last down to 0.16 s. The bot keeps its finger down
-- HOLD seconds or until the level no longer fits the wallet.
local HOLD = 2
local HINT_HOLD = 6 -- the hand points at the button and "holding buys on": a child follows it for longer
local function holdLevel(id: string, seconds: number?)
	tick(0.39)
	local held, gap = 0.39, 0.5
	while held <= (seconds or HOLD) and now() < END do
		local prog = p()
		local option = nil
		for _, o in levelOptions(prog) do
			if o.id == id then
				option = o
			end
		end
		if not option or option.price > prog.coins then
			break
		end
		fireLevel(id, 1)
		tick(gap)
		held += gap
		gap = math.max(0.16, gap * 0.8)
	end
end

-- The machine the panel marks "Najbardziej się opłaca": best income gain per coin among levels the wallet pays for.
local function bestLevel(prog: any, money: number): any
	local base = Levels.rate(c, prog)
	local best, bestScore = nil, -1
	for _, o in levelOptions(prog) do
		if o.price <= money then
			local probe = {
				count = prog.count,
				rebirths = prog.rebirths,
				coins = prog.coins,
				levels = table.clone(prog.levels or {}),
				ahead = prog.ahead,
			}
			probe.levels[o.id] = Levels.get(prog, o.id) + 1
			local score = (Levels.rate(c, probe) - base) / o.price
			if score > bestScore then
				best, bestScore = o, score
			end
		end
	end
	return best
end

-- The panel's "Ulepsz wszystko" (Levels/init.advance + Offers.best): budget is the whole wallet,
-- then levels are bought one at a time, always the best income gain per coin, until nothing fits.
local function upgradeAll()
	local budget = p().coins
	for _ = 1, 600 do
		if now() >= END then
			return
		end
		local prog = p()
		local money = math.min(prog.coins, budget)
		local best = bestLevel(prog, money)
		if not best then
			return
		end
		fireLevel(best.id, 1)
		budget -= best.price
		tick(0.15) -- the panel sends at most one request per cooldown
	end
end

local function buyFactoryOption(o: any)
	local prog = p()
	if o.index == prog.count + 1 then
		startTrip("pad")
	else
		startTrip("padA" .. (o.index - prog.count - 1))
	end
end

local function spendDecision()
	local prog = p()
	if not prog or trip then
		return
	end
	if prog.count == 0 then
		startTrip("pad") -- the first machine is free
		return
	end
	if prog.count == #c.purchases then
		if botName ~= "maluch" or chance(0.5) then
			startTrip("pad", true)
		end
		return
	end
	local money = prog.coins
	local mission = prog.mission
	-- Mission cards steer the followers: a "level" card makes even the factory buyer upgrade once.
	if mission and mission.kind == "level" and followsMission(prog) and B.spend ~= "upgradeAll" then
		local o = cheapest(affordable(prog, money))
		if o and o.kind == "level" then
			fireLevel(o.id, 1)
			return
		end
	end
	if B.spend == "cheapest" then
		local o = cheapest(affordable(prog, money))
		if o then
			if o.kind == "level" then
				holdLevel(o.id)
			else
				buyFactoryOption(o)
			end
		end
	elseif B.spend == "upgradeAll" then
		local levels = levelOptions(prog)
		local anyLevel = cheapest(levels) ~= nil
		if anyLevel and (cheapest(levels) :: any).price <= money then
			upgradeAll()
		elseif not anyLevel then
			local o = cheapest(factoryOptions(prog))
			if o and o.price <= money then
				buyFactoryOption(o)
			end
		end
	elseif B.spend == "factory" then
		local offers = factoryOptions(prog)
		if offers[1] and offers[1].price <= money then
			buyFactoryOption(offers[1])
		end
	elseif B.spend == "sensible" then
		local offers = factoryOptions(prog)
		if offers[1] and offers[1].price <= money then
			buyFactoryOption(offers[1])
		else
			local lv = cheapest(levelOptions(prog))
			if lv and lv.price <= money then
				holdLevel(lv.id)
			end
		end
	elseif B.spend == "random" then
		local list = affordable(prog, money)
		if #list > 0 then
			local o = list[1 + math.floor(rnd() * #list)]
			if o.kind == "level" then
				fireLevel(o.id, 1)
			elseif o.kind == "factory" then
				buyFactoryOption(o)
			end
		end
	end
end

-- Chasing a surprise: run to where it is now (shared Surprises/Path, like the client), tap it every 0.5 s.
local chasing = false
local chaseArriveAt = 0
local nextHitAt = 0
local function stepChase()
	local s = activeSurprise
	if not s or not s.chase then
		chasing = false
		return
	end
	if serverNow() >= s.data.finish then
		chasing = false
		return
	end
	if now() < s.chaseFrom then
		return
	end
	if not chasing then
		chasing = true
		local target: any = w.target(s.kind, s.data, serverNow())
		local dist = (target - player.root.Position).Magnitude
		chaseArriveAt = now() + math.clamp(dist / SPEED, 0.4, 5)
		w.stand(player, w.away())
		return
	end
	if now() < chaseArriveAt then
		return
	end
	player.root.Position = w.target(s.kind, s.data, serverNow())
	if now() >= nextHitAt and serverNow() >= s.data.start then
		nextHitAt = now() + 0.5
		s.ours = true -- single-player world: a burst can only come from this bot's own hits
		w.fire(player, "Catch", s.id)
		readMessages()
		missionCredit()
		observe()
	end
end

-- Feeding the Gobbler (src/server/Feed): sales stop at 80%, then the bot walks to the plaza and taps the
-- "Feed me!" button (packets every 0.25 s, at least 2 taps/s, at most what the server bucket takes) until it is full.
local feeding: any = nil -- {phase: "go"|"feed"|"back", at: number}
local feedAcc = 0
local nextFeedLook = 0
local function plazaTime(): number
	local from: any = player.plot:GetPivot().Position
	return math.clamp(Vector3.new(from.X, 0, from.Z).Magnitude / SPEED, 2, 10)
end
local function stepFeed(): boolean
	local phase = w.workspace:GetAttribute("FeedPhase")
	if not feeding then
		if phase ~= "feed" or trip or chasing or now() < nextFeedLook then
			return false
		end
		nextFeedLook = now() + range(5, 20)
		if botName == "maluch" and not chance(0.5) then
			return false
		end
		feeding = { phase = "go", at = now() + range(1, 4) + plazaTime() }
		w.stand(player, w.away())
		return true
	end
	if feeding.phase == "go" and now() >= feeding.at then
		player.root.Position = Vector3.new(0, 3, 10)
		feeding.phase = "feed"
	elseif feeding.phase == "feed" then
		if phase ~= "feed" then
			if phase == "catch" then
				local x, z = Feed.candyXZ(1)
				player.root.Position = Vector3.new(x, 3, z)
				w.fire(player, "FeedCatch", 1)
			end
			w.stand(player, w.away())
			feeding = { phase = "back", at = now() + plazaTime() }
			readMessages()
			missionCredit()
			observe()
			return true
		end
		feedAcc += math.clamp(tapsPerSecond(), 2, 5) * DT
		local n = math.min(5, math.floor(feedAcc))
		if n >= 1 then
			feedAcc -= n
			w.fire(player, "Feed", n)
		end
	elseif feeding.phase == "back" and now() >= feeding.at then
		feeding = nil
		return false
	end
	return true
end

local function stepServe()
	if not pendingOrder or not pendingOrder.want or chasing or trip then
		return
	end
	if serverNow() >= pendingOrder.expiresAt then
		pendingOrder = nil
		return
	end
	if now() >= pendingOrder.serveFrom then
		w.fire(player, "ServeGourmet", pendingOrder.id)
		readMessages()
		missionCredit()
		observe()
	end
end

-- The stuck hint (src/shared/Nudge): the same rules as the client card. A bot with `nudge` acts on it with that
-- chance, after a short look: "level" = holds the Upgrade button of the best machine (like the pointing hand asks),
-- "feed" = heads for the plaza, "tap" = taps busily for a while. The star shop the bots already visit every tick.
local lastHintAt = -math.huge
local hint: any = nil -- {kind, at, act: boolean}
local function starsWanted(prog: any): boolean
	local least = math.huge
	for id, item in Stars.items do
		if not prog.items[id] then
			least = math.min(least, item.price)
		end
	end
	return prog.stars >= least
end
local function stepNudge(prog: any)
	if not B.nudge or prog.count < 1 then
		return
	end
	local t = pnow()
	if hint then
		if t - hint.at > Nudge.config.hold or lastBuyAt > hint.at then
			hint = nil
		elseif hint.act and now() >= hint.actAt and not trip and not chasing and not feeding then
			hint.act = false
			stats.nudgeActs += 1
			if hint.kind == "level" then
				local o = bestLevel(prog, prog.coins)
				if o then
					holdLevel(o.id, HINT_HOLD)
				end
			elseif hint.kind == "feed" then
				nextFeedLook = 0
			elseif hint.kind == "tap" then
				tapBoostUntil = now() + 15
			end
		end
		return
	end
	local kind = Nudge.decide({
		idle = t - lastBuyAt,
		sinceLast = t - lastHintAt,
		level = bestLevel(prog, prog.coins) ~= nil,
		stars = starsWanted(prog),
		feeding = w.workspace:GetAttribute("FeedPhase") == "feed",
		tapHint = false,
	})
	if kind then
		lastHintAt = t
		stats.nudges += 1
		hint = { kind = kind, at = t, act = chance(B.nudge), actAt = now() + range(1, 5) }
	end
end

-- Main loop. roztargniony leaves the game running and walks away: present 20-60 s, absent 30-90 s.
local presentUntil = if B.absent then range(20, 60) else math.huge
local absentUntil = 0
local nextCollectAt, nextSpendAt, nextSampleAt = 2, 1, 0
local stuckRun = 0
local function sample()
	local prog = p()
	if not prog then
		return
	end
	local levels = 0
	for _, v in prog.levels or {} do
		levels += v - 1
	end
	table.insert(timeline, {
		t = math.floor(now()),
		coins = math.floor(prog.coins),
		pile = math.floor(prog.pile),
		income = math.floor((player:GetAttribute("Income") or 0) * 10) / 10,
		count = prog.count,
		levels = levels,
		afford = #affordable(prog, prog.coins),
		sinceNovel = math.floor(pnow() - lastNovel),
		belt = if Levels.belt(c, prog) then 1 else 0,
		rebirths = prog.rebirths,
		mission = prog.mission and prog.mission.index or 0,
	})
end

sample()
while now() < END do
	tick(DT)
	local t = now()
	if t >= nextSampleAt + 30 then
		nextSampleAt += 30
		sample()
	end
	local prog = p()
	if not prog then
		break
	end
	-- Stuck: nothing at all is affordable even after collecting the whole pile.
	if prog.count < #c.purchases and #affordable(prog, prog.coins + math.floor(prog.pile)) == 0 then
		stuckRun += DT
		if stuckRun > stats.maxStuck then
			stats.maxStuck = stuckRun
			stats.stuckAt = t - stuckRun
			stats.stuckCount = prog.count
		end
	else
		stuckRun = 0
	end
	local present = true
	if B.absent then
		if t >= absentUntil and t >= presentUntil then
			absentUntil = t + range(30, 90)
			presentUntil = absentUntil + range(20, 60)
			trip = nil
			chasing = false
			feeding = nil
			w.stand(player, w.away())
		end
		present = t >= absentUntil
	end
	if not present then
		absentTotal += DT
		continue
	end
	-- The star shop, cheapest thing first (the catalogue is in price order): decorations first, useful ones in between.
	local bought = 0
	for _, id in shopOrder do
		if prog.items[id] then
			bought += 1
		elseif prog.stars >= Stars.items[id].price then
			w.fire(player, "StarBuy", id)
			if starFirstAt < 0 then
				starFirstAt = now()
			end
			if bought == #shopOrder - 1 then
				starAllAt = now()
			end
			break
		else
			break
		end
	end
	if starsAt10 < 0 and now() >= 600 then
		starsAt10 = prog.starsEarned
	end
	if stepFeed() then
		continue
	end
	stepTrip()
	stepChase()
	stepServe()
	stepNudge(prog)
	if not chasing then -- a thumb can keep tapping while the other hand walks
		sendTaps(DT)
	end
	if not trip and not chasing then
		local belt = Levels.belt(c, prog)
		if t >= nextCollectAt and not belt then
			nextCollectAt = t + B.collectEvery * range(0.8, 1.3)
			if prog.mission and prog.mission.kind == "collect" and followsMission(prog) then
				startTrip("pile")
			elseif botName ~= "maluch" or chance(0.6) then
				startTrip("pile")
			end
		elseif t >= nextSpendAt then
			nextSpendAt = t + B.spendEvery * range(0.8, 1.3)
			spendDecision()
		end
	end
end
sample()

local prog = p()
local maxGap, over30 = 0, 0
for i = 2, #novelAt do
	local gap = novelAt[i] - novelAt[i - 1]
	maxGap = math.max(maxGap, gap)
	if gap > 30 then
		over30 += 1
	end
end
local tailGap = (END - absentTotal) - lastNovel
maxGap = math.max(maxGap, tailGap)
if tailGap > 30 then
	over30 += 1
end
local levels = 0
for _, v in (prog and prog.levels) or {} do
	levels += v - 1
end
stats.minutes = minutes
stats.maxGap = math.floor(maxGap)
stats.gapsOver30 = over30
stats.maxStuck = math.floor(stats.maxStuck)
stats.beltAt = math.floor(stats.beltAt)
stats.rebirthAt = math.floor(stats.rebirthAt)
stats.finalCount = prog and prog.count or 0
stats.finalLevels = levels
stats.earned = prog and prog.starsEarned or 0
stats.spent = stats.earned - (prog and prog.stars or 0)
stats.finalCoins = prog and math.floor(prog.coins) or 0
stats.finalPile = prog and math.floor(prog.pile) or 0
stats.finalRebirths = prog and prog.rebirths or 0
stats.income = prog and (player:GetAttribute("Income") or 0) or 0
stats.missionsDone = math.max(0, seenMission - 1)
stats.novelties = #novelAt - 1
stats.buyTimes = buyTimes
stats.buyPresent = buyPresent
stats.starFirstAt = math.floor(starFirstAt)
stats.starAllAt = math.floor(starAllAt)
stats.starsAt10 = starsAt10
stats.stuckAt = math.floor(stats.stuckAt or -1)
stats.presentSeconds = math.floor(END - absentTotal)
stats.timeline = timeline
print(serde.encode("json", stats))
