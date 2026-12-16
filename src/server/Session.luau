--!strict
local Offline = if script
	then require(game:GetService("ReplicatedStorage").Shared.Features.Offline)
	else require("../shared/Features/Offline")
local Session = {}
export type Store = (string, (any) -> any) -> any
export type Session = {
	key: string,
	token: string,
	update: Store,
	now: () -> number,
	pause: (number) -> (),
	attempts: number,
	rejoinAttempts: number,
	rejoinDelay: number,
	releaseRetryCap: number,
	lease: number,
	data: any,
	state: string,
	committingReceipt: boolean?,
	expires: number,
}

function Session.memory(): Store
	local records: { [string]: any } = {}
	return function(key, transform)
		local nextRecord = transform(records[key])
		if nextRecord then
			records[key] = nextRecord
		end
		return nextRecord
	end
end

function Session.new(
	update: Store,
	id: number,
	token: string,
	settings: {
		lease: number,
		attempts: number,
		rejoinAttempts: number?,
		rejoinDelay: number?,
		releaseRetryCap: number?,
	},
	now: () -> number,
	pause: (number) -> ()
): Session
	return {
		update = update,
		key = tostring(id),
		token = token,
		now = now,
		pause = pause,
		lease = settings.lease,
		attempts = settings.attempts,
		rejoinAttempts = settings.rejoinAttempts or 0,
		rejoinDelay = settings.rejoinDelay or 0,
		releaseRetryCap = settings.releaseRetryCap or settings.lease,
		state = "new",
		data = nil,
		expires = 0,
	}
end

local function transact(s: Session, transform: (any) -> any, durable: boolean?): (any, string)
	local limit = if durable then s.lease + 1 else s.attempts
	for i = 1, limit do
		if durable and s.now() >= s.expires then
			break
		end
		local ok, result = pcall(s.update, s.key, transform)
		if ok then
			return result, if result then "ok" else "rejected"
		end
		if i < limit then
			local delay = 2 ^ (i - 1)
			if durable then
				local remaining = s.expires - s.now()
				if remaining <= 1 then
					break
				end
				delay = math.min(delay, s.releaseRetryCap, remaining - 1)
			end
			s.pause(delay)
		end
	end
	return nil, "error"
end

local function copyProfile(data: any)
	local copy = table.clone(data)
	for _, key in { "items", "tradeLog" } do
		if type(data[key]) == "table" then
			copy[key] = table.clone(data[key])
		end
	end
	return copy
end

function Session.save(s: Session, release: boolean, durable: boolean?, peer: Session?): boolean
	if s.state ~= "active" or (peer and (peer == s or peer.state == "saving")) then
		return false
	end
	s.state = "saving"
	if s.data.offline then
		s.data.offline = Offline.checkpoint(s.data.offline, s.now())
	end
	local snapshot = copyProfile(s.data)
	-- The other wallet must not be spent or released while this write yields.
	local held = if peer and peer.state == "active" then peer else nil
	if held then
		held.state = "saving"
	end
	local result, status = transact(s, function(old)
		if not old or old.owner ~= s.token or old.expires <= s.now() then
			return nil
		end
		if release then
			return { data = snapshot }
		end
		return { data = snapshot, owner = s.token, expires = s.now() + s.lease }
	end, release or s.committingReceipt or durable)
	if held then
		held.state = "active"
	end
	if result and not release then
		s.expires = result.expires
	end
	s.state = if release or status == "rejected" or s.now() >= s.expires then "closed" else "active"
	return result ~= nil
end

function Session.load(s: Session, create: () -> any, valid: (any) -> boolean, present: () -> boolean): boolean
	if s.state ~= "new" then
		return false
	end
	s.state = "loading"
	local locked = false
	local function acquire(old: any)
		locked = false
		if old ~= nil then
			if type(old) ~= "table" or not valid(old.data) then
				return nil
			end
			if old.owner and old.owner ~= s.token and old.expires > s.now() then
				locked = true
				return nil
			end
		end
		return { data = if old then old.data else create(), owner = s.token, expires = s.now() + s.lease }
	end
	local result, status = transact(s, acquire)
	for _ = 1, s.rejoinAttempts do
		if status ~= "rejected" or not locked or not present() then
			break
		end
		s.pause(s.rejoinDelay)
		if not present() then
			break
		end
		result, status = transact(s, acquire)
	end
	if not result or result.expires <= s.now() then
		s.state = "closed"
		return false
	end
	s.data = copyProfile(result.data)
	s.expires = result.expires
	s.state = "active"
	if not present() then
		Session.save(s, true)
		return false
	end
	return true
end
return Session
