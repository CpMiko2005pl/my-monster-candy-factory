--!strict
local function copy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in t do
		c[k] = copy(v)
	end
	return c
end

local function same(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function new(stats: any)
	local stores = {}
	local db: any = { serial = 0, clock = 100, unix = 1797292800 + 86400 - 5400, fail = 0, delay = false }
	function db.pause(w: any, seconds: number)
		stats.waitSeconds += seconds
		if db.interrupt then
			local fn = db.interrupt
			db.interrupt = nil
			fn(w)
		end
	end
	function db.update(w: any, name: string, key: string, fn: any)
		local writes = w.writes
		while writes[1] and writes[1] <= w.clock - 60 do
			table.remove(writes, 1)
		end
		table.insert(writes, w.clock)
		stats.peak = math.max(stats.peak, #writes)
		stats.budget = math.max(stats.budget, #writes / (60 + 40 * #w.players))
		stats.calls += 1
		if db.fail > 0 then
			db.fail -= 1
			stats.errors += 1
			error("simulated outage")
		end
		if db.delay then
			db.delay = false
			stats.delays += 1
			if db.suspend then
				db.thread = coroutine.running()
				coroutine.yield()
			else
				db.pause(w, 1)
			end
		end
		local records = stores[name] or {}
		stores[name] = records
		local result = fn(copy(records[key]))
		if result ~= nil then
			records[key] = copy(result)
			stats.writes += 1
			w.commits = w.commits or {}
			while w.commits[1] and w.commits[1] <= w.clock - 60 do
				table.remove(w.commits, 1)
			end
			table.insert(w.commits, w.clock)
			stats.commitPeak = math.max(stats.commitPeak or 0, #w.commits)
			stats.commitBudget = math.max(stats.commitBudget or 0, #w.commits / (60 + 40 * #w.players))
		end
		return result
	end
	-- A plain GetAsync: one call, the same outages as update, never a write.
	function db.get(_w: any, name: string, key: string)
		stats.calls += 1
		if db.fail > 0 then
			db.fail -= 1
			stats.errors += 1
			error("simulated outage")
		end
		return copy((stores[name] or {})[key])
	end
	function db.read(w: any, id: number)
		return (stores[w.settings.storeName] or {})[tostring(id)]
	end
	function db.archived(w: any, key: string)
		return (stores[w.settings.receiptStore] or {})[key]
	end
	return db
end
return { new = new, same = same, copy = copy }
