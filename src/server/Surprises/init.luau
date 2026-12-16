--!strict
local shared = game:GetService("ReplicatedStorage").Shared.Surprises
local C = require(shared.Config)
local Stars = require(script.Parent.Stars)
local StarConfig = require(shared.Parent.Stars.Config)
local position = require(shared.Path)
local nextTime = require(script.Calendar)
local Net = require(script.Parent.Net)
local Service = {}
local states: { [Player]: any } = {}
local serial = 0
local function clock(): number
	return workspace:GetServerTimeNow()
end
local partyAt = clock() + C.period
local party: any = nil

local function event(kind: string, start: number, duration: number, origin: CFrame, hits: number)
	serial += 1
	return {
		id = serial,
		kind = kind,
		start = start,
		finish = start + duration,
		origin = origin,
		side = if math.random(2) == 1 then -1 else 1,
		hits = hits,
	}
end

local function send(player: Player, v: any, phase: string, coins: number?)
	Net.send(player, "Surprise", v.kind, v.id, {
		phase = phase,
		start = v.start,
		finish = v.finish,
		origin = v.origin,
		side = v.side,
		hits = v.hits,
		coins = coins,
	})
end

function Service.join(player: Player, e: any)
	states[player] =
		{ entry = e, due = clock() + C.first, budget = 0, partyBudget = 0, rebirths = e.session.data.rebirths }
end

-- Count only the increase inside Production.step, never collections, tips or purchases.
function Service.before()
	for _, s in states do
		local p = s.entry.session.data
		if p.rebirths ~= s.rebirths then
			s.budget = 0
			s.partyBudget = 0
			s.rebirths = p.rebirths
		end
		s.pile = p.pile
	end
end
function Service.after()
	for _, s in states do
		local earned = math.max(0, s.entry.session.data.pile - s.pile)
		s.budget += earned * (C.share - C.partyShare)
		s.partyBudget += earned * C.partyShare
	end
end

local function finish(player: Player, s: any, v: any)
	s.active = nil
	local coins = 0
	local e = s.entry
	local p = e.session.data
	if
		s.hit
		and v.hits == 0
		and e.session.state ~= "closed"
		and e.session.expires > os.time()
		and e.plot:GetAttribute("Owner") == player.UserId
		and p.rebirths == s.rebirths
	then
		local key = if v.kind == "Pinata" then "partyBudget" else "budget"
		if v.kind == "Gourmet" then
			Stars.add(player, StarConfig.rewards.gourmet, "gourmet")
		end
		local extra = if p.items.turbo and v.kind ~= "Pinata" then StarConfig.turboSeconds else 0
		coins = math.floor(math.min(s[key], e.rate * (C.seconds[v.kind] + extra), C.maxCoins - p.coins))
		s[key] -= coins
		p.coins += coins
		require(script.Parent.Missions).record(player, e, "catch")
		player:SetAttribute("Coins", p.coins)
	end
	send(player, v, if v.hits == 0 then "burst" else "end", coins)
end

-- Pays one helper of the Glutton from the same party budget as the pinata, capped by the caller.
function Service.payParty(player: Player, cap: number): number
	local s = states[player]
	if not s or not (cap > 0 and cap < math.huge) then
		return 0
	end
	local e = s.entry
	local p = e.session.data
	if
		e.session.state == "closed"
		or e.session.expires <= os.time()
		or e.plot:GetAttribute("Owner") ~= player.UserId
	then
		return 0
	end
	local coins = math.floor(math.min(s.partyBudget, cap, C.maxCoins - p.coins))
	if coins <= 0 then
		return 0
	end
	s.partyBudget -= coins
	p.coins += coins
	player:SetAttribute("Coins", p.coins)
	return coins
end

function Service.leave(player: Player)
	local s = states[player]
	if s and s.active and s.active == party and s.hit then
		local copy = table.clone(party)
		copy.hits = 0
		finish(player, s, copy)
	end
	states[player] = nil
end

function Service.tick(_simulationTime: number)
	local now = clock()
	if party and now >= party.finish then
		party.hits = 0
		party = nil
	end
	if now >= partyAt + C.partyDuration then
		partyAt += math.ceil((now - partyAt - C.partyDuration + 0.001) / C.period) * C.period
	end
	if not party and now >= partyAt - C.minGap then
		local count = 0
		for _, s in states do
			if s.due <= partyAt then
				count += 1
			end
		end
		local angle = math.random(0, 5) * math.pi / 3
		party = event(
			"Pinata",
			partyAt,
			C.partyDuration,
			CFrame.Angles(0, angle, 0) * CFrame.new(0, 3, -30),
			C.partyHits + C.extraHits * math.max(0, count - 1)
		)
	end
	for player, s in states do
		local v = s.active
		if v and (now >= v.finish or v.hits == 0) then
			finish(player, s, v)
		end
		if now < s.due or s.active then
			continue
		end
		local due = s.due
		if party and due <= partyAt and (partyAt - due < C.minGap or now >= partyAt) then
			v = party
			s.due = nextTime(partyAt, partyAt + C.period)
		else
			local kind = C.kinds[math.random(#C.kinds)]
			if kind == s.last then
				kind = C.kinds[(table.find(C.kinds, kind) or 1) % #C.kinds + 1]
			end
			s.last = kind
			local pivot = s.entry.plot:GetPivot()
			local x = if kind == "Meteor" then math.random(-16, 16) else 0
			v = event(
				kind,
				now,
				C.duration,
				pivot * CFrame.new(x, 0, math.random(23, 26)),
				if kind == "Meteor" then C.meteorHits else 1
			)
			s.due = nextTime(math.max(due, now - C.duration), if partyAt <= now then partyAt + C.period else partyAt)
		end
		s.active = v
		s.hit = false
		send(player, v, "start")
	end
end

function Service.catch(player: Player, id: number)
	local s = states[player]
	local v = s and s.active
	local now = clock()
	if not v or v.id ~= id or now >= v.finish or now < v.start or v.hits <= 0 then
		return
	end
	if v.kind == "Meteor" and now < v.start + C.fall then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if
		not root
		or not root:IsA("BasePart")
		or not h
		or not (h.Health > 0)
		or s.entry.plot:GetAttribute("Owner") ~= player.UserId
	then
		return
	end
	local target = position(v.kind, v, now)
	if not ((root.Position - target).Magnitude <= (if v == party then C.partyRadius else C.radius)) then
		return
	end
	s.hit = true
	v.hits -= 1
	for viewer, state in states do
		if state.active == v then
			if v.hits == 0 then
				finish(viewer, state, v)
			else
				send(viewer, v, "hit")
			end
		end
	end
end
return Service
