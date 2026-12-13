--!strict
-- Rate limited outbox for AnalyticsService. Events that share a key are summed while they wait.
local Queue = {}

export type Item = {
	player: any,
	method: string,
	args: { any },
	count: number, -- number of args, some of them may be nil
	key: string?,
	sum: number?, -- index of the arg that adds up when merged
	latest: number?, -- index of the arg that takes the newest value
	due: number?,
	tries: number?,
}
export type Options = {
	clock: () -> number,
	players: () -> number,
	send: (Item) -> boolean,
}

-- Roblox allows 120 + 20 * CCU requests a minute for the whole experience,
-- so 18 per player on each server always stays below it.
Queue.perPlayerMinute = 18
Queue.burst = 30
Queue.window = 60
Queue.limit = 300
Queue.tries = 3

function Queue.new(options: Options)
	local urgent: { Item } = {}
	local batched: { Item } = {}
	local keyed: { [any]: { [string]: Item } } = {}
	local tokens = Queue.burst
	local last = options.clock()
	local dropped = 0

	local function forget(item: Item)
		local row = keyed[item.player]
		if item.key and row and row[item.key] == item then
			row[item.key] = nil
			if next(row) == nil then
				keyed[item.player] = nil
			end
		end
	end

	-- Urgent items (no key) go out on the next flush, keyed ones wait for Queue.window.
	local function push(item: Item)
		local key = item.key
		local row = keyed[item.player]
		local old = if key and row then row[key] else nil
		if old then
			local sum, latest = item.sum, item.latest
			if sum then
				old.args[sum] += item.args[sum]
			end
			if latest then
				old.args[latest] = item.args[latest]
			end
			return
		end
		if #urgent + #batched >= Queue.limit then
			dropped += 1
			if key or #batched == 0 then
				return
			end
			forget(table.remove(batched, 1) :: Item)
		end
		if key then
			item.due = options.clock() + Queue.window
			local target = row or {}
			target[key] = item
			keyed[item.player] = target
			table.insert(batched, item)
		else
			table.insert(urgent, item)
		end
	end

	local function refill()
		local now = options.clock()
		local rate = Queue.perPlayerMinute * math.max(options.players(), 1) / 60
		tokens = math.min(Queue.burst, tokens + math.max(now - last, 0) * rate)
		last = now
	end

	-- Returns false when the service failed, so the caller stops until the next flush.
	local function deliver(list: { Item }, index: number): boolean
		local item = list[index]
		tokens -= 1
		if options.send(item) then
			table.remove(list, index)
			forget(item)
			return true
		end
		item.tries = (item.tries or 0) + 1
		if item.tries >= Queue.tries then
			table.remove(list, index)
			forget(item)
			dropped += 1
		end
		return false
	end

	local function flush()
		refill()
		while urgent[1] and tokens >= 1 do
			if not deliver(urgent, 1) then
				return
			end
		end
		local now = options.clock()
		-- batched is ordered by due time
		while batched[1] and tokens >= 1 and (batched[1].due :: number) <= now do
			if not deliver(batched, 1) then
				return
			end
		end
	end

	-- Last chance to report a departing player. May borrow up to one burst from the future.
	local function drain(player: any)
		refill()
		for _, list in { urgent, batched } do
			local i = 1
			while list[i] do
				local item = list[i]
				if item.player ~= player then
					i += 1
					continue
				end
				table.remove(list, i)
				forget(item)
				if tokens > -Queue.burst then
					tokens -= 1
					if not options.send(item) then
						dropped += 1
					end
				else
					dropped += 1
				end
			end
		end
	end

	return {
		push = push,
		flush = flush,
		drain = drain,
		pending = function(): number
			return #urgent + #batched
		end,
		dropped = function(): number
			return dropped
		end,
	}
end

return Queue
