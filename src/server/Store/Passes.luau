--!strict
local Passes = {}
type Item = { robloxId: number, id: string, pass: boolean }
type Benefits = { double: number, vip: number, speed: number }
type Cache = { owned: { [string]: boolean }, busy: boolean, recent: { [string]: boolean } }

function Passes.new(
	catalog: { Item },
	owns: (number, number) -> boolean,
	pause: (number) -> (),
	attempts: number,
	benefits: Benefits
)
	local ids: { [number]: string } = {}
	for _, item in catalog do
		if item.pass and item.robloxId > 0 then
			assert(not ids[item.robloxId], "Duplicate pass ID")
			ids[item.robloxId] = item.id
		end
	end
	local users: { [number]: Cache } = {}
	local function get(user: number): Cache
		local c = users[user] or { owned = {}, busy = false, recent = {} }
		users[user] = c
		return c
	end
	local function effects(user: number)
		local owned: { [string]: boolean } = if users[user] then users[user].owned else {}
		local skins: { [string]: boolean } = {}
		for _, name in { "ice", "haunted", "galaxy" } do
			if owned[name] then
				skins[name] = true
			end
		end
		return {
			income = (if owned.double then benefits.double else 1) * (if owned.vip then benefits.vip else 1),
			speed = if owned.boots then benefits.speed else nil,
			auto = owned.auto == true,
			vip = owned.vip == true,
			skins = skins,
		}
	end

	local function refresh(user: number)
		local c = get(user)
		if c.busy then
			return effects(user)
		end
		c.busy = true
		table.clear(c.recent)
		for id, name in ids do
			for i = 1, attempts do
				if users[user] ~= c then
					return effects(user)
				end
				local ok, result = pcall(owns, user, id)
				if ok and type(result) == "boolean" then
					c.owned[name] = c.recent[name] or result
					break
				end
				if i < attempts then
					pause(2 ^ (i - 1))
				end
			end
		end
		c.busy = false
		return effects(user)
	end

	local function finished(user: number, id: number, purchased: boolean): boolean
		local name = ids[id]
		if purchased ~= true or not name then
			return false
		end
		local c = get(user)
		-- Invalidate any earlier ownership query still in flight.
		c.recent[name] = true
		c.owned[name] = true
		return true
	end
	return {
		effects = effects,
		refresh = refresh,
		finished = finished,
		remove = function(user: number)
			users[user] = nil
		end,
	}
end
return Passes
