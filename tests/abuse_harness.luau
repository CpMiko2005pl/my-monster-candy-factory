--!strict
-- Runs the real server (Runtime, Net, Orders, Guard, Session...) on a fake Roblox, so the abuse tests
-- attack the same code the game runs. Only Factory (parts) and Commerce (Robux) are stand-ins.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local Harness = {}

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

local extraModules: { [string]: boolean } = {}
local function node(path: string): any
	return setmetatable({ path = path }, {
		__index = function(_, key: string): any
			-- World and Holiday only decorate; the server must run without them.
			if key == "FindFirstChild" then
				return function(_, name)
					if extraModules[name] == true then
						local child = node(path .. "/" .. name)
						rawset(child, "IsA", function(_, class)
							return class == "ModuleScript"
						end)
						return child
					end
					return if path == "server" and (name == "Clicks" or name == "Feed")
						then {
							path = "server/" .. name,
							IsA = function(_, class)
								return class == "ModuleScript"
							end,
						}
						else nil
				end
			end
			if key == "WaitForChild" then
				return function(self, name)
					return self[name]
				end
			end
			if key == "Parent" then
				return node((string.gsub(path, "/[^/]+$", "")))
			end
			return node(path .. "/" .. key)
		end,
	})
end

-- `extra` names more server modules to start (e.g. Neighbors, Trade); the default keeps every old test as it was.
function Harness.new(extra: { [string]: boolean }?)
	extraModules = extra or {}
	-- clock drives time()/os.clock(), unix drives os.time()
	local plots: { any } = {}
	local world = {
		clock = 100,
		unix = 86400 * 20000 + 1000,
		sent = {} :: { any },
		quotes = 0,
		plots = plots,
		players = {} :: { any },
		onUpdate = nil :: ((any) -> ())?,
	}
	local heartbeat = signal()
	local added, removing = signal(), signal()
	local remotes: { [string]: any } = {}

	local players = { PlayerAdded = added, PlayerRemoving = removing }
	function players.GetPlayers(_: any)
		local present = {}
		if world.listPlayers then
			for _, player in world.players do
				if player.Parent ~= nil then
					table.insert(present, player)
				end
			end
		end
		return present
	end

	local shared = node("shared")
	local services: { [string]: any } = {
		Players = players,
		RunService = {
			Heartbeat = heartbeat,
			IsStudio = function()
				return true
			end,
		},
		HttpService = {
			GenerateGUID = function()
				return tostring(math.random(1, 2 ^ 30))
			end,
		},
		ReplicatedStorage = {
			Shared = shared,
			Net = {},
			WaitForChild = function(self: any, name: string)
				return self[name]
			end,
		},
		BadgeService = {},
		TextChatService = { ChatVersion = roblox.Enum.ChatVersion.LegacyChatService },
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
		return world.unix + world.clock
	end

	local Factory: any = {}
	function Factory.plot(i: number)
		local origin = CFrame.Angles(0, 2 * math.pi * (i - 1) / 6, 0) * CFrame.new(0, 0, -94)
		local plot = attributes({ Name = "Plot" .. i })
		function plot.IsA(_: any, class: string)
			return class == "Model"
		end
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

	local Commerce: any = {
		start = function() end,
		join = function() end,
		leave = function() end,
		character = function() end,
		redeem = function() end,
		quote = function()
			world.quotes += 1
		end,
	}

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
			print("warn:", ...)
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
			wait = function()
				coroutine.yield()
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
					object.FireAllClients = function(_: any, ...: any)
						for _, player in world.players do
							if player.Parent ~= nil then
								table.insert(world.sent, { to = player, name = object.Name, args = { ... } })
							end
						end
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
		["server/Commerce"] = Commerce,
		-- global leaderboards need DataStores
		["server/Social/Rankings"] = { start = function() end, track = function() end, remove = function() end },
		["shared/Purchases"] = serde.decode("json", fs.readFile("src/shared/Purchases.json")),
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

	local session = load(node("server/Session"))
	local memory = session.memory
	session.memory = function()
		local update = memory()
		return function(key, transform)
			if world.onUpdate then
				world.onUpdate(players:GetPlayerByUserId(tonumber(key)))
			end
			return update(key, transform)
		end
	end
	local Runtime = load(node("server/Runtime"))
	Runtime.start()
	world.runtime = Runtime
	world.workspace = workspace
	world.config = cache["shared/Purchases"]
	world.settings = load(node("shared/Settings"))
	world.features = load(node("shared/FeatureConfig"))
	world.target = load(node("shared/Surprises/Path"))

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
			Chatted = signal(),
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

	-- Buys the next `n` items by paying through the pad like a player would.
	function world.buy(player: any, n: number)
		for _ = 1, n do
			local p = world.progress(player)
			p.coins = 2 ^ 50
			world.stand(player, world.away())
			world.tick(1)
			world.stand(player, world.padOf(player))
			local before = p.count
			world.tick(1)
			assert(world.progress(player).count == before + 1, "harness could not buy item " .. (before + 1))
		end
		world.stand(player, world.away())
		world.tick(1)
	end

	function world.messages(player: any, name: string): { any }
		local found = {}
		for _, message in world.sent do
			if message.to == player and message.name == name then
				table.insert(found, message.args)
			end
		end
		return found
	end

	return world
end

return Harness
