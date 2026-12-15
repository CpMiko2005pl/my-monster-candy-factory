--!strict
-- Pure combo and money rules shared by the server (authority) and the client (instant feedback).
-- Time is a plain number of seconds given by the caller, so Lune tests can drive it by hand.
local Config = if script then require(script.Parent.Config) else require("./Config")

export type State = {
	combo: number,
	at: number, -- time of the last settle
	lastTap: number,
	feverUntil: number,
	cooldownUntil: number,
	fevers: number,
	joined: number,
	tokens: number, -- taps the server still accepts right now
	bank: number, -- seconds of income that clicks may still pay
	carry: number, -- fraction of a coin not yet paid
}

local Logic = {}

function Logic.new(now: number): State
	return {
		combo = 0,
		at = now,
		lastTap = -1e9,
		feverUntil = 0,
		cooldownUntil = 0,
		fevers = 0,
		joined = now,
		tokens = Config.burst,
		bank = Config.bank * 0.5,
		carry = 0,
	}
end

function Logic.isFever(s: State, now: number): boolean
	return now < s.feverUntil
end

-- Drains the bar and ends a Frenzy when its time is over. Safe to call as often as you like.
function Logic.settle(s: State, now: number)
	if now <= s.at then
		return
	end
	if now < s.feverUntil then
		s.combo = Config.comboMax * (s.feverUntil - now) / Config.feverSeconds
	else
		if s.at < s.feverUntil then
			s.combo = 0
			s.at = s.feverUntil
		end
		local from = math.max(s.at, s.lastTap + Config.grace)
		if now > from and s.combo > 0 then
			s.combo = math.max(0, s.combo - Config.decay * (now - from))
		end
	end
	s.at = now
end

-- Seconds until charging is possible again, 0 when it is.
function Logic.waiting(s: State, now: number): number
	return math.max(0, s.cooldownUntil - now)
end

local function gainOf(s: State, now: number): number
	local g = Config.gain
	if s.fevers == 0 and now - s.joined >= Config.pityAfter then
		g *= Config.pityGain
	end
	return g
end

-- Registers `n` accepted taps. Returns true when this call started a Frenzy.
function Logic.tap(s: State, now: number, n: number): boolean
	Logic.settle(s, now)
	if now < s.feverUntil or now < s.cooldownUntil then
		s.lastTap = now
		return false
	end
	s.lastTap = now
	s.combo += gainOf(s, now) * n
	if s.fevers == 0 and now - s.joined >= Config.guaranteeAfter then
		s.combo = Config.comboMax
	end
	if s.combo >= Config.comboMax then
		s.combo = Config.comboMax
		s.feverUntil = now + Config.feverSeconds
		s.cooldownUntil = s.feverUntil + Config.cooldown
		s.fevers += 1
		return true
	end
	return false
end

-- Index into Config.scale for the current bar (1 when empty).
function Logic.step(combo: number): number
	local n = #Config.scale
	return math.clamp(1 + math.floor(combo / Config.comboMax * (n - 1) + 0.5), 1, n)
end

-- Playback speed of the tap sound at a given scale step.
function Logic.pitch(step: number): number
	return 2 ^ (Config.scale[math.clamp(step, 1, #Config.scale)] / 12)
end

-- Seconds of income one tap is worth, raised so that it is never less than the coin floor.
local function tapSeconds(rate: number, fever: boolean): number
	local seconds = if fever then Config.feverTapSeconds else Config.tapSeconds
	local floor = if fever then Config.feverMinTapCoins else Config.minTapCoins
	return if rate > 0 then math.max(seconds, floor / rate) else seconds
end

-- Seconds of income the clicks may pay per second, raised to the coin floor.
local function capSeconds(rate: number, fever: boolean): number
	local seconds = if fever then Config.feverCap else Config.cap
	local floor = if fever then Config.feverMinCapCoins else Config.minCapCoins
	return if rate > 0 then math.max(seconds, floor / rate) else seconds
end

-- Coins one tap is worth right now (not yet limited by the bank).
function Logic.value(rate: number, fever: boolean): number
	rate = math.max(rate, 0)
	return rate * tapSeconds(rate, fever)
end

-- Server side, on every packet: the tap bucket and the money bank fill up with the time since the previous packet.
-- `rate` is the normal income per second, needed for the coin floors (without it only the income shares count).
function Logic.refill(s: State, now: number, dt: number, rate: number?)
	dt = math.max(dt, 0)
	s.tokens = math.min(Config.burst, s.tokens + dt * Config.tapsPerSecond)
	local r = math.max(rate or 0, 0)
	-- The bank always holds at least one Frenzy tap, however small the income.
	local size = if r > 0 then math.max(Config.bank, Config.feverMinTapCoins / r) else Config.bank
	s.bank = math.min(size, s.bank + dt * capSeconds(r, now < s.feverUntil))
end

-- Server side: how many of `n` requested taps count.
function Logic.accept(s: State, n: number): number
	local k = math.min(n, Config.maxPerPacket, math.floor(s.tokens))
	s.tokens -= math.max(k, 0)
	return math.max(k, 0)
end

-- Server side: whole coins paid for `k` taps, taken out of the bank of income-seconds.
function Logic.pay(s: State, now: number, k: number, rate: number): number
	local each = tapSeconds(math.max(rate, 0), now < s.feverUntil)
	local seconds = math.min(k * each, s.bank)
	s.bank -= seconds
	s.carry += seconds * math.max(rate, 0)
	local whole = math.floor(s.carry)
	s.carry -= whole
	return whole
end

return Logic
