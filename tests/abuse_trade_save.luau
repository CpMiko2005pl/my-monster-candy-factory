--!strict
local Service = require("../src/server/Trade/Service")
local Stars = require("../src/server/Stars")
local Config = require("../src/shared/Trade/Config")
local function run(mode: string)
	local clock = 0
	local function player(id: number): any
		return {
			id = id,
			stars = 20,
			starsEarned = 10,
			items = { mint = 2 },
			mark = "0/home",
			SetAttribute = function() end,
		}
	end
	local a, b = player(1), player(2)
	local function progress(p: any)
		return if p.gone then nil else p
	end
	Stars.start(progress)
	local service: any
	local saves = 0
	local done = 0
	local closed = 0
	local function yes()
		return true
	end
	local function noop() end
	local function item(id: string)
		return id == "mint"
	end
	service = Service.new({
		now = function()
			return clock
		end,
		allowed = yes,
		profile = progress,
		distance = function()
			return if mode == "nan" then 0 / 0 else 1
		end,
		findPlayer = function()
			return b
		end,
		name = tostring,
		userId = function(p)
			return p.id
		end,
		stars = Stars.get,
		addStars = function(p, n)
			return Stars.add(p, n, "trade")
		end,
		takeStars = Stars.take,
		items = Stars.items,
		giveItem = Stars.give,
		removeItem = Stars.remove,
		knownItem = item,
		tradeableItem = item,
		itemInfo = noop,
		requestsEnabled = yes,
		mark = function(p)
			return p.mark
		end,
		journalHas = function()
			return false
		end,
		journalAdd = noop,
		save = function(p)
			saves += 1
			if saves == 1 then
				if mode == "leaveFail" then
					b.gone = true
					service.leave(b)
					return false
				end
				if mode == "firstFail" then
					return false
				end
				if mode == "leave" then
					service.leave(b)
				end
				if mode == "tick" then
					service.tick()
				end
				if mode == "cancel" then
					assert(not service.cancel(b))
				end
			end
			if mode == "firstFail" and p == b then
				assert(b.stars == 20, "unconfirmed credit persisted")
			end
			return true
		end,
		newId = function()
			return tostring(saves)
		end,
		send = function(_, kind)
			if kind == "closed" then
				closed += 1
			elseif kind == "done" then
				done += 1
			end
		end,
	} :: any)
	if mode == "nan" then
		assert(not service.request(a, 2, true))
		return
	end
	assert(service.request(a, 2, true) and service.respond(b, true))
	assert(service.setOffer(a, 5, { mint = 1 }) and service.setReady(a, true) and service.setReady(b, true))
	if mode == "world" then
		b.mark = "0/ice"
	end
	clock += Config.countdownSeconds
	service.tick()
	assert(not service.busy(a) and not service.busy(b))
	assert(a.starsEarned == 10 and b.starsEarned == 10)
	if mode == "leaveFail" or mode == "firstFail" or mode == "world" then
		assert(a.stars == 20 and b.stars == 20 and a.items.mint == 2 and b.items.mint == 2 and done == 0)
	else
		assert(
			a.stars == 15
				and b.stars == 25
				and a.items.mint == 1
				and b.items.mint == 3
				and saves == 2
				and done == 2
				and closed == 0
		)
	end
end
local errors = {}
for _, mode in { "leaveFail", "nan", "world", "firstFail", "cancel", "tick", "leave" } do
	local ok, err = pcall(run, mode)
	if not ok then
		table.insert(errors, mode .. " " .. tostring(err))
	end
end
assert(#errors == 0, table.concat(errors, "\n"))
