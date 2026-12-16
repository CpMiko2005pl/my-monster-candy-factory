--!strict
-- Adapted from tests/abuse_harness.luau. Each instance loads isolated game modules.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local Harness = {}

-- The soak tests saves and money, not the balance: prices are cut so random players still finish runs
-- and rebirth within the soak, as they did before machine levels raised the price list.
local function cheap(c: any): any
	for _, item in c.purchases do
		item.price = math.ceil(item.price / 1500)
		item.level = math.max(1, math.ceil(item.level / 1500))
	end
	return c
end

local function signal()
	local handlers: { (...any) -> () } = {}
	return {
		Connect = function(_: any, fn: (...any) -> ())
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
		Wait = function() end,
		fire = function(...: any)
			for _, fn in table.clone(handlers) do
				fn(...)
			end
		end,
	}
end

local function attributes(object: any)
	local values: { [string]: any } = {}
	object.SetAttribute = function(_: any, key: string, value: any)
		values[key] = value
	end
	object.GetAttribute = function(_: any, key: string): any
		return values[key]
	end
	return object
end

local function node(path: string): any
	return setmetatable({ path = path }, {
		__index = function(_, key: string): any
			-- World and Holiday only decorate; the server must run without them.
			if key == "WaitForChild" then
				return function(self, k)
					return self[k]
				end
			end
			if key == "FindFirstChild" then
				return function() end
			end
			if key == "Parent" then
				return node((string.gsub(path, "/[^/]+$", "")))
			end
			return node(path .. "/" .. key)
		end,
	})
end

function Harness.new(db: any, slot: number)
	local plots: { any } = {}
	local world = {
		clock = 100,
		unix = 86400 * 20000 + 1000,
		sent = {} :: { any },

		plots = plots,
		players = {} :: { any },
	}
	local heartbeat = signal()
	local added, removing = signal(), signal()
	local remotes: { [string]: any } = {}

	local players = { PlayerAdded = added, PlayerRemoving = removing }
	function players.GetPlayers(_: any)
		return table.clone(world.players)
	end

	local shared = node("shared")
	local services: { [string]: any } = {
		Players = players,
		RunService = {
			Heartbeat = heartbeat,
			IsStudio = function()
				return false
			end,
		},
		HttpService = {
			GenerateGUID = function()
				db.serial += 1
				return tostring(db.serial)
			end,
		},
		ReplicatedStorage = {
			Shared = shared,
			WaitForChild = function(self, k)
				return self[k]
			end,
		},
		BadgeService = {},
	}
	function players.GetPlayerByUserId(_: any, id: number): any
		for _, player in world.players do
			if player.UserId == id then
				return player
			end
		end
		return nil
	end
	local workspace = attributes({})
	function workspace.FindFirstChild(_: any, name: string): any
		for _, plot in world.plots do
			if plot.Name == name then
				return plot
			end
		end
		return nil
	end
	function workspace.GetServerTimeNow(_: any)
		return world.unix
	end

	local Factory: any = {}
	function Factory.plot(i: number)
		local origin = CFrame.Angles(0, 2 * math.pi * (i - 1) / 6, 0) * CFrame.new(0, 0, -94)
		local plot = attributes({ Name = "Plot" .. i })
		function plot.GetPivot(_: any)
			return origin
		end
		table.insert(plots, plot)
		return plot
	end
	function Factory.restore(plot: any, p: any)
		local origin = plot:GetPivot()
		local model = attributes({
			Pad = { Position = origin * Vector3.new(4, 0.56, 14) },
			Pile = { Position = origin * Vector3.new(21, 0.56, 10) },
		})
		function model.Destroy(_: any) end
		function model.GetPivot(_: any)
			return origin
		end
		model:SetAttribute("Theme", plot:GetAttribute("Theme"))
		Factory.offer(model, p.count, 0)
		return model
	end
	function Factory.style(_: any, _: number) end
	function Factory.build(_: any, _: number) end
	function Factory.offer(model: any, count: number, price: number)
		local alternate = count % 2 == 1
		local x = if count >= 24 then -10 elseif alternate then 13 else 4
		model.Pad.Position = model:GetPivot() * Vector3.new(x, 0.56, if alternate then 18 else 14)
		model:SetAttribute("Count", count)
		model:SetAttribute("Price", price)
	end
	function Factory.pile(model: any, amount: number)
		model:SetAttribute("Amount", amount)
	end

	local market: any = { PromptGamePassPurchaseFinished = signal() }
	function market:BindReceiptHandler(_, fn)
		world.process = function(info)
			return fn(info) == roblox.Enum.ReceiptDecision.Processed
		end
	end
	services.MarketplaceService = market
	services.DataStoreService = {
		GetDataStore = function(_, name)
			return {
				UpdateAsync = function(_, key, fn)
					return db.update(world, name, key, fn)
				end,
				GetAsync = function(_, key)
					return db.get(world, name, key)
				end,
			}
		end,
	}

	world.slot = slot
	world.clock = db.clock
	world.unix = db.unix
	local env: any = {
		Vector3 = Vector3,
		CFrame = CFrame,
		Enum = roblox.Enum,
		Color3 = roblox.Color3,
		UDim2 = roblox.UDim2,
		UDim = roblox.UDim,
		Vector2 = roblox.Vector2,
		workspace = workspace,
		warn = function(...)
			error(tostring(...))
		end,
		time = function()
			return world.clock
		end,
		os = {
			time = function()
				return world.unix
			end,
			clock = function()
				return world.clock
			end,
		},
		task = {
			spawn = function(fn: any, ...: any)
				coroutine.wrap(fn)(...)
			end,
			delay = function() end,
			wait = function(delay)
				if delay and delay <= 6 then
					db.pause(world, delay)
				else
					coroutine.yield()
				end
			end,
		},
		game = {
			GetService = function(_: any, name: string)
				return assert(services[name], "service not faked: " .. name)
			end,
			BindToClose = function() end,
		},
		Instance = {
			new = function(class: string): any
				local object: any = attributes({ ClassName = class })
				function object.GetAttributeChangedSignal(_: any)
					return signal()
				end
				function object.AddTag(_: any) end
				function object.Destroy(_: any)
					object.Parent = nil
				end
				if class == "RemoteEvent" then
					object.OnServerEvent = signal()
					object.FireClient = function(_: any, player: any, ...: any)
						table.insert(world.sent, { to = player, name = object.Name, args = { ... } })
					end
					return setmetatable({}, {
						__index = object,
						__newindex = function(_, key: string, value: any)
							object[key] = value
							if key == "Name" then
								remotes[value] = object
							end
						end,
					})
				end
				if class == "Part" then
					return setmetatable({}, {
						__index = object,
						__newindex = function(_, key: string, value: any)
							object[key] = value
							if key == "CFrame" then
								object.Position = value.Position
							end
						end,
					})
				end
				return object
			end,
		},
	}

	local cache: { [string]: any } = {
		["server/Factory"] = Factory,
		-- global leaderboards need DataStores
		["server/Social/Rankings"] = { start = function() end, track = function() end, remove = function() end },
		["shared/Purchases"] = cheap(serde.decode("json", fs.readFile("src/shared/Purchases.json"))),
	}
	local function load(ref: any): any
		local path = ref.path
		if cache[path] == nil and fs.isFile("src/" .. path .. ".json") then
			cache[path] = serde.decode("json", fs.readFile("src/" .. path .. ".json"))
		end
		if cache[path] == nil then
			local file = "src/" .. path .. ".luau"
			if not fs.isFile(file) then
				file = "src/" .. path .. "/init.luau"
			end
			-- lune copies the environment table, so it has to be flat (no __index fallback)
			local scoped = table.clone(env)
			scoped.script, scoped.require = node(path), load
			local chunk = luau.load(fs.readFile(file), { debugName = file, environment = scoped, injectGlobals = true })
			cache[path] = chunk()
		end
		return cache[path]
	end

	local catalog = load(node("shared/ShopCatalog"))
	world.products = {}
	for i, item in catalog do
		if not item.pass then
			item.robloxId = i
			item.enabled = nil -- the soak needs the packs as a coin source; tests/store_receipts covers them being off
			world.products[item.id] = item
		end
	end
	load(node("server/Codes/List")).WELCOME.enabled = true
	services.RunService.IsStudio = function()
		return true
	end
	load(node("server/Services"))
	services.RunService.IsStudio = function()
		return false
	end
	local Runtime = load(node("server/Runtime"))
	local commerce = load(node("server/Commerce"))
	local start = commerce.start
	commerce.start = function(entries, ...)
		-- Stable order for shared production sums and server RNG consumption.
		setmetatable(entries, {
			__iter = function(t)
				local i = 0
				return function()
					i += 1
					local p = world.players[i]
					if p then
						return p, t[p]
					end
				end
			end,
		})
		world.entries = entries
		return start(entries, ...)
	end
	world.modules = cache
	world.writes = {}
	Runtime.start()
	world.runtime = Runtime
	world.config = cache["shared/Purchases"]
	world.settings = load(node("shared/Settings"))
	world.features = load(node("shared/FeatureConfig"))

	-- One server tick after `seconds` of game time.
	function world.tick(seconds: number?)
		world.clock += seconds or 0.1
		heartbeat.fire(0.2)
	end

	function world.join(userId: number)
		local root: any = { Position = Vector3.zero }
		function root.IsA(_: any, class: string)
			return class == "BasePart"
		end
		local humanoid = { Health = 100 }
		local character: any = {}
		function character.FindFirstChild(_: any, name: string)
			return if name == "HumanoidRootPart" then root else nil
		end
		function character.FindFirstChildOfClass(_: any, class: string)
			return if class == "Humanoid" then humanoid else nil
		end
		function character.WaitForChild(_: any)
			return root
		end
		function character.IsDescendantOf(_: any)
			return true
		end
		function character.PivotTo(_: any, cf: any)
			root.Position = cf.Position
		end
		local player: any = attributes({
			UserId = userId,
			Name = "P" .. userId,
			DisplayName = "P" .. userId,
			LocaleId = "en-us",
			Parent = players,
			Character = character,
			CharacterAdded = signal(),
			root = root,
			humanoid = humanoid,
		})
		function player.GetAttributeChangedSignal(_: any)
			return signal()
		end
		function player.IsFriendsWithAsync(_: any)
			return false
		end
		table.insert(world.players, player)
		function player.Kick(self: any, reason: string)
			self.kicked = reason
		end
		added.fire(player)
		for _, plot in plots do
			if plot:GetAttribute("Owner") == userId then
				player.plot = plot
			end
		end
		return player
	end

	function world.leave(player: any)
		removing.fire(player)
		player.Parent = nil
		table.remove(world.players, assert(table.find(world.players, player)))
	end

	-- What a hacked client does: FireServer with anything at all.
	function world.fire(player: any, name: string, ...: any)
		local remote = remotes[name]
		if remote then
			remote.OnServerEvent.fire(player, ...)
		end
	end

	function world.progress(player: any): any
		return world.runtime.progress(player)
	end

	-- Stands the character 3 studs above a point given in the plot's own space.
	function world.stand(player: any, at: any, plot: any?)
		player.root.Position = (plot or player.plot):GetPivot() * (at + Vector3.new(0, 3, 0))
	end

	function world.padOf(player: any): any
		local count = world.progress(player).count
		local alternate = count % 2 == 1
		return Vector3.new(if count >= 24 then -10 elseif alternate then 13 else 4, 0, if alternate then 18 else 14)
	end

	function world.pile(): any
		return Vector3.new(21, 0, 10)
	end

	function world.away(): any
		return Vector3.new(0, 0, 0)
	end

	return world
end

return Harness
