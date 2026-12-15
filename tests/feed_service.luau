--!strict
-- Abuse and fairness of feeding through the real server service with a fake belly.
local Service = require("../src/server/Feed/Service")
local Logic = require("../src/shared/Feed/Logic")
local Config = require("../src/shared/Feed/Config")

local now = 100
local fillSeconds = 480 -- sales reached the cap, phase "feed"
local paidOut: { [string]: number } = {}
local near: { [string]: boolean } = { ala = true, ola = true, eve = true }
local function player(name: string)
	return { name = name }
end
local ala, ola, eve = player("ala"), player("ola"), player("eve")

local service = Service.new({
	now = function()
		return now
	end,
	allowed = function(p: any)
		return near[p.name] == true
	end,
	fill = function()
		return fillSeconds / 600
	end,
	feed = function(amount: number)
		fillSeconds += amount
		if fillSeconds >= 600 then
			fillSeconds = 0
			return true
		end
		return false
	end,
	candyDistance = function(_: any, id: number)
		if type(id) ~= "number" or id ~= id or id % 1 ~= 0 or id < 1 or id > Config.candies then
			return math.huge
		end
		local x, z = Logic.candyXZ(id)
		return math.sqrt(x * x + z * z) * 0 -- the fake players stand on the candy
	end,
	rate = function(_: any)
		return 10
	end,
	payParty = function(p: any, cap: number)
		paidOut[p.name] = (paidOut[p.name] or 0) + cap
		return cap
	end,
	name = function(p: any)
		return p.name
	end,
})

-- Wrong phase: a belly still filling from sales takes no taps.
fillSeconds = 479
assert(service.tap(ala, 5) == 0 and fillSeconds == 479)
fillSeconds = 480

-- Junk packets and far players add nothing.
for _, bad in { 0 / 0, math.huge, -math.huge, -1, 0, 1.5, "5", false } :: { any } do
	assert(service.tap(ala, bad) == 0)
end
assert(service.tap(ala, nil :: any) == 0 and service.tap(nil :: any, 5) == 0)
near.ala = false
assert(service.tap(ala, 5) == 0)
near.ala = true
assert(fillSeconds == 480)

-- A 1000/s bot feeds no faster than the bucket allows: 5 now, then 5 per second.
local got = 0
for _ = 1, 1000 do
	got += service.tap(ala, 5)
end
assert(got == 5, "bot burst accepted " .. got)
now += 1
assert(service.tap(ala, 5) == 5)

-- Two players finish the belly together; the full moment names every helper once.
local fullNames: string? = nil
local guard = 0
while not fullNames and guard < 100 do
	guard += 1
	now += 1
	local _, a = service.tap(ala, 5)
	local _, o = service.tap(ola, 1) -- Ola helps only a little, on purpose
	fullNames = a or o
end
assert(fullNames ~= nil, "belly never filled")
assert(string.find(fullNames :: string, "ala") and string.find(fullNames :: string, "ola"))
assert(fillSeconds == 0)
local snap = service.snapshot()
assert(snap.phase == "catch" and string.find(snap.helpers, "ola") ~= nil and snap.catchUntil > now)

-- Catching: a stranger gets nothing, far and repeated claims get nothing.
assert(service.catch(eve, 1) == 0)
for _, bad in { 0, -1, 1.5, 99, 0 / 0, "1" } :: { any } do
	assert(service.catch(ala, bad) == 0)
end
near.ola = false
assert(service.catch(ola, 1) == 0)
near.ola = true

-- Both helpers are paid the same cap, although Ala fed far more than Ola.
assert(service.catch(ala, 2) == 300)
assert(service.catch(ala, 3) == 0, "second candy paid again")
assert(service.catch(ola, 2) == 300, "small helper paid less")
assert(paidOut.ala == 300 and paidOut.ola == 300 and paidOut.eve == nil)

-- After the window the phase returns to sales filling and old claims are dead.
now += Config.catchSeconds + 1
assert(service.snapshot().phase == "fill")
fillSeconds = 480
assert(service.snapshot().phase == "feed")

-- One player alone fills the last 20% in 40 accepted taps (about 8-20 s of tapping).
local soloNames: string? = nil
local taps = 0
guard = 0
while not soloNames and guard < 100 do
	guard += 1
	now += 1
	local accepted, names = service.tap(ala, 5)
	taps += accepted
	soloNames = names
end
assert(soloNames == "ala" and taps == 40, "solo taps=" .. taps)
print("feed_service ok")
