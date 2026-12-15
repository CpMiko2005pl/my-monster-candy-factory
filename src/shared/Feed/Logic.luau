--!strict
-- Pure feeding rules: phases, the per-player tap bucket, helpers of one cycle and plaza catching.
-- No Roblox services here, so Lune tests run the real rules.
local Config = if script then require(script.Parent.Config) else require("./Config")
local F = if script then require(script.Parent.Parent.FeatureConfig) else require("../FeatureConfig")

local Logic = {}

export type State = {
	buckets: { [any]: { tokens: number, at: number } },
	helpers: { [any]: number },
	order: { any },
	catchUntil: number,
	catchHelpers: { [any]: boolean },
	catchOrder: { any },
	paid: { [any]: boolean },
}

function Logic.new(): State
	return { buckets = {}, helpers = {}, order = {}, catchUntil = 0, catchHelpers = {}, catchOrder = {}, paid = {} }
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

function Logic.salesCap(): number
	return F.fillSeconds * Config.salesShare
end

function Logic.phase(s: State, fill: number, now: number): string
	if finite(now) and now < s.catchUntil then
		return "catch"
	end
	if finite(fill) and fill >= Config.salesShare then
		return "feed"
	end
	return "fill"
end

-- Whole taps a packet may add right now. The bucket refills at maxTapsPerSecond and holds bucketSize.
function Logic.accept(s: State, who: any, count: any, now: number): number
	if who == nil or not finite(count) or not finite(now) or count < 1 or count % 1 ~= 0 then
		return 0
	end
	local bucket = s.buckets[who]
	if not bucket then
		bucket = { tokens = Config.bucketSize, at = now }
		s.buckets[who] = bucket
	end
	bucket.tokens = math.min(Config.bucketSize, bucket.tokens + math.max(0, now - bucket.at) * Config.maxTapsPerSecond)
	bucket.at = now
	local taken = math.min(math.floor(count), Config.maxPerPacket, math.floor(bucket.tokens))
	bucket.tokens -= taken
	return taken
end

function Logic.record(s: State, who: any, taps: number)
	if who == nil or taps <= 0 then
		return
	end
	if not s.helpers[who] then
		table.insert(s.order, who)
	end
	s.helpers[who] = (s.helpers[who] or 0) + taps
end

function Logic.helpers(s: State): { any }
	return table.clone(s.order)
end

-- Taps still needed to fill the belly from this fill level (0..1). One player alone needs 40.
function Logic.tapsNeeded(fill: number): number
	if not finite(fill) then
		return 0
	end
	return math.max(0, math.ceil((1 - math.clamp(fill, 0, 1)) * F.fillSeconds / Config.perTapSeconds))
end

function Logic.startCatch(s: State, now: number)
	s.catchHelpers = {}
	s.catchOrder = table.clone(s.order)
	for _, who in s.order do
		s.catchHelpers[who] = true
	end
	s.helpers = {}
	s.order = {}
	s.paid = {}
	s.catchUntil = if finite(now) then now + Config.catchSeconds else 0
end

function Logic.isHelper(s: State, who: any): boolean
	return who ~= nil and s.catchHelpers[who] == true
end

-- One paid catch per helper and cycle, so the reward never depends on how much anyone fed or caught.
function Logic.claim(s: State, who: any, candyId: any, now: number): boolean
	if
		not Logic.isHelper(s, who)
		or s.paid[who]
		or not finite(now)
		or now >= s.catchUntil
		or not finite(candyId)
		or candyId % 1 ~= 0
		or candyId < 1
		or candyId > Config.candies
	then
		return false
	end
	s.paid[who] = true
	return true
end

-- Deterministic candy spots on the walkable ring of the plaza, the same on server and every client.
function Logic.candyXZ(candyId: number): (number, number)
	local angle = candyId * 2.399963229728653
	local radius = 23 + (candyId % 4) * 3
	return math.cos(angle) * radius, math.sin(angle) * radius
end

function Logic.rewardCap(rate: any): number
	if not finite(rate) or rate <= 0 then
		return 0
	end
	return math.floor(rate * Config.rewardSeconds)
end

function Logic.remove(s: State, who: any)
	s.buckets[who] = nil
	-- A helper who leaves during catching simply never claims; the lists reset with the next cycle.
end

return Logic
