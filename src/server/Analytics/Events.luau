--!strict
-- What the game reports. Only fixed words, catalog ids and numbers leave the server:
-- no names, user ids, chat or error texts.
local Queue = if script then require(script.Parent.Queue) else require("./Queue")

local Events = {}

export type Options = {
	service: any, -- AnalyticsService
	enums: any, -- Enum
	clock: () -> number,
	players: () -> number,
}

local STEPS = {
	"join",
	"free_machine",
	"first_collect",
	"purchase_2",
	"purchase_5",
	"purchase_12",
	"first_rebirth",
}
local PURCHASE_STEPS: { [number]: number } = { [1] = 2, [2] = 4, [5] = 5, [12] = 6 }
local SOURCES: { [string]: { string } } = {
	collect = { "Gameplay", "collect" },
	tip = { "Gameplay", "gourmet_tip" },
	gift = { "TimedReward", "daily_gift" },
	offline = { "TimedReward", "offline_income" },
	pack = { "IAP", "coin_pack" },
}
local ORDER: { [string]: boolean } = { offered = true, served = true, missed = true }
local SAVES: { [string]: boolean } = { load = true, autosave = true, final = true, purchase = true }
local CURRENCY = "Coins"

type State = { joined: number, count: number, rebirths: number, reached: number, funnel: boolean }

local function positive(n: any): boolean
	return type(n) == "number" and n > 0 and n < math.huge
end

local function balanceOf(n: any): number
	return if type(n) == "number" and n >= 0 and n < math.huge then math.floor(n) else 0
end

local function bucket(seconds: number): string
	local minutes = seconds / 60
	local from = 0
	for _, to in { 1, 2, 3, 5, 7, 10, 20, 40 } do
		if minutes < to then
			return `min_{from}-{to}`
		end
		from = to
	end
	return "min_40+"
end

local function capped(n: number): string
	return if n >= 5 then "rebirth_5+" else `rebirth_{n}`
end

function Events.new(options: Options)
	local service, enums = options.service, options.enums
	local states: { [any]: State } = {}
	local warned = false

	local queue = Queue.new({
		clock = options.clock,
		players = options.players,
		send = function(item)
			local ok, err = pcall(function()
				service[item.method](service, item.player, table.unpack(item.args, 1, item.count))
			end)
			if not ok and not warned then
				warned = true
				warn("Analytics unavailable: " .. tostring(err))
			end
			return ok
		end,
	})

	local function fields(a: string, b: string?, c: string?): { [string]: string }
		local keys = enums.AnalyticsCustomFieldKeys
		local result = { [keys.CustomField01.Name] = a }
		if b then
			result[keys.CustomField02.Name] = b
		end
		if c then
			result[keys.CustomField03.Name] = c
		end
		return result
	end

	local function counter(player: any, name: string, field: string)
		queue.push({
			player = player,
			method = "LogCustomEvent",
			args = { name, 1, fields(field) },
			count = 3,
			key = `{name}/{field}`,
			sum = 2,
		})
	end

	local function economy(
		player: any,
		flow: string,
		amount: number,
		balance: any,
		kind: string,
		sku: string,
		merge: boolean
	)
		if not positive(amount) then
			return
		end
		queue.push({
			player = player,
			method = "LogEconomyEvent",
			args = {
				enums.AnalyticsEconomyFlowType[flow],
				CURRENCY,
				math.floor(amount),
				balanceOf(balance),
				kind,
				sku,
			},
			count = 6,
			key = if merge then `{flow}/{sku}` else nil,
			sum = 3,
			latest = 4,
		})
	end

	local function step(player: any, number: number)
		local s = states[player]
		if not s or not s.funnel or number <= s.reached then
			return
		end
		s.reached = number
		queue.push({
			player = player,
			method = "LogOnboardingFunnelStepEvent",
			args = { number, STEPS[number], fields(bucket(options.clock() - s.joined)) },
			count = 3,
		})
	end

	-- Call once after the save has loaded.
	local function join(player: any, progress: { count: number, rebirths: number })
		local reached = 0
		for count, number in PURCHASE_STEPS do
			if progress.count >= count then
				reached = math.max(reached, number)
			end
		end
		states[player] = {
			joined = options.clock(),
			count = progress.count,
			rebirths = progress.rebirths,
			reached = reached,
			funnel = progress.rebirths == 0,
		}
		step(player, 1)
	end

	return {
		join = join,
		-- count = purchases owned after this one.
		purchase = function(player: any, count: number, id: string, price: number, balance: number)
			local s = states[player]
			if s then
				s.count = count
			end
			local number = PURCHASE_STEPS[count]
			if number then
				step(player, number)
			end
			if type(id) == "string" and #id <= 50 and string.match(id, "^[%l%d_]+$") then
				economy(player, "Sink", price, balance, "Shop", id, false)
			end
		end,
		-- source = collect, tip, gift, offline or pack.
		earn = function(player: any, source: string, amount: number, balance: number)
			local kind = SOURCES[source]
			if not kind then
				return
			end
			if source == "collect" then
				step(player, 3)
			end
			economy(player, "Source", amount, balance, kind[1], kind[2], true)
		end,
		-- coinsLost = balance just before the reset.
		rebirth = function(player: any, rebirths: number, coinsLost: number)
			local s = states[player]
			if s then
				s.rebirths, s.count = rebirths, 0
			end
			if rebirths == 1 then
				step(player, 7)
			end
			counter(player, "rebirth", capped(rebirths))
			economy(player, "Sink", coinsLost, 0, "Gameplay", "rebirth_reset", false)
		end,
		shopOpen = function(player: any)
			local s = states[player]
			counter(player, "shop_open", bucket(if s then options.clock() - s.joined else 0))
		end,
		-- what = offered, served or missed.
		order = function(player: any, what: string)
			if ORDER[what] then
				counter(player, "gourmet", what)
			end
		end,
		-- what = load, autosave, final or purchase.
		saveError = function(player: any, what: string)
			if SAVES[what] then
				counter(player, "save_error", what)
			end
		end,
		-- Call inside PlayerRemoving, or right before kicking.
		leave = function(player: any)
			local s = states[player]
			if s then
				states[player] = nil
				local seconds = options.clock() - s.joined
				queue.push({
					player = player,
					method = "LogCustomEvent",
					args = {
						"session_end",
						math.floor(seconds),
						fields(`buys_{string.format("%02d", s.count)}`, capped(s.rebirths), bucket(seconds)),
					},
					count = 3,
				})
			end
			queue.drain(player)
		end,
		-- Call about once a second.
		flush = queue.flush,
		pending = queue.pending,
		dropped = queue.dropped,
	}
end

return Events
