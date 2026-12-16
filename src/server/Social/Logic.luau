--!strict
local C = if script
	then require(game:GetService("ReplicatedStorage").Shared.SocialConfig)
	else require("../../shared/SocialConfig")
local Logic = {}

function Logic.friend(check: (number) -> boolean, id: number): boolean
	local ok, yes = pcall(check, id)
	return ok and yes == true
end

function Logic.multiplier(id: number, present: { number }, friends: { [number]: boolean }): number
	local seen: { [number]: boolean } = {}
	local n = 0
	for _, other in present do
		if other ~= id and friends[other] and not seen[other] then
			seen[other] = true
			n += 1
		end
	end
	return 1 + math.min(n, C.friendCap) * C.friendBonus
end

function Logic.valid(s: any): boolean
	if s == nil then
		return true
	end
	if type(s) ~= "table" or type(s.voters) ~= "table" or type(s.feast) ~= "boolean" then
		return false
	end
	for _, key in { "total", "day", "peak" } do
		local v = s[key]
		if type(v) ~= "number" or v % 1 ~= 0 or v < 0 then
			return false
		end
	end
	for id, v in s.voters do
		if type(id) ~= "string" or v ~= true then
			return false
		end
	end
	return true
end

function Logic.new()
	return { total = 0, day = 0, voters = {} :: { [string]: boolean }, peak = 0, feast = false }
end

type Data = typeof(Logic.new())
function Logic.heart(s: Data, voter: number, owner: number, actual: any, distance: number, now: number): Data?
	if owner ~= actual or voter == owner or not (distance >= 0 and distance <= C.heartDistance) then
		return nil
	end
	local day = math.floor(now / C.day)
	local key = tostring(voter)
	if day < s.day or (s.day == day and s.voters[key]) then
		return nil
	end
	local result = table.clone(s)
	result.voters = if s.day == day then table.clone(s.voters) else {}
	result.voters[key] = true
	result.day = day
	result.total += 1
	return result
end

-- A visit heart (Neighbors): the caller enforces its own per-pair cooldown, so the saved
-- counter simply grows by one. The daily voters of the sign heart stay untouched.
function Logic.bump(s: Data): Data
	local result = table.clone(s)
	result.total += 1
	return result
end

function Logic.earned(count: number, maxCount: number, rebirths: number, feast: boolean, page: boolean, album: boolean)
	local flags: { [string]: boolean } = {
		purchase = count > 0 or rebirths > 0,
		factory = count == maxCount or rebirths > 0,
		feast = feast,
		page = page or album,
		album = album,
	}
	for key, badge in C.badges do
		local threshold = (badge :: any).rebirths
		if threshold then
			flags[key] = rebirths >= threshold
		end
	end
	return flags
end

function Logic.retry(action: () -> any, pause: (number) -> ()): any
	for i = 1, C.attempts do
		local ok, value = pcall(action)
		if ok then
			return value
		end
		if i < C.attempts then
			pause(2 ^ (i - 1))
		end
	end
	return nil
end

function Logic.award(
	flags: { [string]: boolean },
	badges: { [string]: { robloxId: number } },
	done: { [string]: boolean },
	grant: (number) -> boolean
)
	for key, earned in flags do
		local id = badges[key].robloxId
		if earned and id > 0 and not done[key] then
			local ok, success = pcall(grant, id)
			if ok and success then
				done[key] = true
			end
		end
	end
end

-- Keep only the best pending score per player and metric.
type Job = { key: string, stat: string, value: number }
function Logic.queue()
	local jobs: { Job } = {}
	local function offer(stat: string, key: string, value: number)
		if value < 0 or value % 1 ~= 0 then
			return
		end
		for _, job in jobs do
			if job.key == key and job.stat == stat then
				job.value = math.max(value, job.value)
				return
			end
		end
		if #jobs < C.queueLimit then
			table.insert(jobs, { stat = stat, key = key, value = value })
		end
	end
	local function flush(
		update: (string, string, (number?) -> number?) -> any,
		pause: (number) -> (),
		saved: (string, string, number) -> ()
	)
		for _ = 1, math.min(#jobs, C.writes) do
			local j = table.remove(jobs, 1) :: Job
			local ok = Logic.retry(function()
				update(j.stat, j.key, function(old)
					if old and old >= j.value then
						return nil
					end
					return j.value
				end)
				return true
			end, pause)
			if ok then
				saved(j.stat, j.key, j.value)
			else
				offer(j.stat, j.key, j.value)
			end
		end
	end
	return { offer = offer, flush = flush }
end
return Logic
