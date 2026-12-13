--!strict
local Config = if script then require(script.Parent.Config) else require("./Config")
local List = if script then require(script.Parent.List) else require("./List")
local Quests = if script
	then require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Quests"):WaitForChild("Daily")
	)
	else require("../../shared/Quests/Daily")
local Redeem = {}
export type State = { used: { [string]: boolean }, fails: number, since: number, lockedUntil: number }
export type Result = { ok: boolean, reason: string, coins: number, minutes: number }

local function whole(n: any): boolean
	return type(n) == "number" and n == n and n % 1 == 0 and n > -math.huge and n < math.huge
end

function Redeem.new(): State
	return { used = {}, fails = 0, since = -1, lockedUntil = -1 }
end

function Redeem.valid(s: any): boolean
	if
		type(s) ~= "table"
		or type(s.used) ~= "table"
		or not whole(s.fails)
		or s.fails < 0
		or s.fails > Config.maxFails
		or not whole(s.since)
		or s.since < -1
		or not whole(s.lockedUntil)
		or s.lockedUntil < -1
	then
		return false
	end
	-- no size limit: keys only come from List, and a long history must never make a save unreadable
	for key, value in s.used do
		if type(key) ~= "string" or #key > Config.maxLength or value ~= true then
			return false
		end
	end
	return true
end

-- Old saves have no `codes` field: they load as new.
function Redeem.load(raw: any): State
	if Redeem.valid(raw) then
		return raw
	end
	return Redeem.new()
end

-- Trims, upper-cases and checks the typed text. Returns nil when it can not be a code.
function Redeem.normalize(text: any): string?
	if type(text) ~= "string" or #text > Config.maxLength + 8 then
		return nil
	end
	local trimmed = string.upper(string.match(text, "^%s*(.-)%s*$") or "")
	if #trimmed < 1 or #trimmed > Config.maxLength or string.find(trimmed, "[^A-Z0-9_%-]") then
		return nil
	end
	return trimmed
end

local function fail(s: State, reason: string, now: number): (State, Result)
	local fails, since = s.fails, s.since
	if since < 0 or now < since or now - since >= Config.window then
		fails, since = 0, math.floor(now)
	end
	fails += 1
	local lockedUntil = s.lockedUntil
	if fails >= Config.maxFails then
		fails, since, lockedUntil = 0, -1, math.floor(now) + Config.lock
	end
	return { used = s.used, fails = fails, since = since, lockedUntil = lockedUntil }, {
		ok = false,
		reason = reason,
		coins = 0,
		minutes = 0,
	}
end

-- `text` is whatever the client sent, `now` is os.time() on the server, `rate` is the income per second now; `codes` is for tests.
function Redeem.redeem(s: State, text: any, now: number, rate: number, codes: { [string]: List.Code }?): (State, Result)
	if type(now) ~= "number" or now ~= now or now < 0 or now == math.huge then
		return s, { ok = false, reason = "unknown", coins = 0, minutes = 0 }
	end
	if now < s.lockedUntil and s.lockedUntil - now <= Config.lock then
		return s, { ok = false, reason = "locked", coins = 0, minutes = 0 }
	end
	local key = Redeem.normalize(text)
	if not key then
		return fail(s, "invalid_format", now)
	end
	local code = (codes or List)[key]
	-- a switched-off code looks exactly like one that never existed
	if not code or not code.enabled then
		return fail(s, "unknown", now)
	end
	if now >= code.endsAt then
		return fail(s, "expired", now)
	end
	if s.used[key] then
		return fail(s, "used", now)
	end
	local used = table.clone(s.used)
	used[key] = true
	return { used = used, fails = 0, since = -1, lockedUntil = s.lockedUntil }, {
		ok = true,
		reason = "ok",
		coins = Quests.coins(code.minutes, rate),
		minutes = code.minutes,
	}
end
return Redeem
