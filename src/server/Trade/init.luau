--!strict
-- Wires trading into the game: the Trade remote behind Guard, the /wymiana and /trade chat
-- commands, and the Stars wallet as the only things that can move. Runtime calls
-- Trade.start(progress, save) once, after Net.start has created ReplicatedStorage.Net.
-- None of this may break the game when Gwiazdki's modules are absent: every Stars call
-- goes through pcall and a failed read counts as an empty wallet.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Trade"):WaitForChild("Config"))
local Logic = require(shared:WaitForChild("Trade"):WaitForChild("Logic"))
local Guard = require(script.Parent.Guard)
local Service = require(script.Service)

local Trade = {}

local starsModule: any = nil
local function starsApi(): any
	if starsModule ~= nil then
		return starsModule
	end
	local mod = script.Parent:FindFirstChild("Stars")
	if mod ~= nil and mod:IsA("ModuleScript") then
		local ok, loaded = pcall(require, mod)
		if ok and type(loaded) == "table" then
			starsModule = loaded
		end
	end
	return starsModule
end

local starsConfig: any = nil
local function catalog(): any
	if starsConfig ~= nil then
		return starsConfig
	end
	local folder = shared:FindFirstChild("Stars")
	local mod = folder and folder:FindFirstChild("Config")
	if mod ~= nil and mod:IsA("ModuleScript") then
		local ok, loaded = pcall(require, mod)
		if ok and type(loaded) == "table" and type(loaded.items) == "table" then
			starsConfig = loaded
		end
	end
	return starsConfig
end

local function itemEntry(id: string): any
	local config = catalog()
	if config == nil then
		return nil
	end
	local entry = config.items[id]
	if type(entry) == "table" then
		return entry
	end
	-- tolerate a list-shaped catalog ({ { id = ..., tradeable = ... }, ... }) as well
	for _, candidate in config.items do
		if type(candidate) == "table" and candidate.id == id then
			return candidate
		end
	end
	return nil
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if root ~= nil and root:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0 then
		return root
	end
	return nil
end

function Trade.start(progress: (Player) -> any?, save: ((Player, Player) -> boolean)?, ledger: any?)
	local net = storage:WaitForChild("Net", 30)
	if not net then
		warn("Trade: Net folder missing")
		return
	end
	local guard = Guard.new({ Trade = Config.remoteCooldown }, os.clock)
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Trade"

	local function send(player: any, kind: string, data: any)
		pcall(function()
			remote:FireClient(player, kind, data)
		end)
	end

	local service = Service.new({
		now = os.clock,
		allowed = function(player: any)
			return progress(player) ~= nil and rootOf(player) ~= nil
		end,
		distance = function(a: any, b: any)
			local ra, rb = rootOf(a), rootOf(b)
			if ra == nil or rb == nil then
				return math.huge
			end
			return (ra.Position - rb.Position).Magnitude
		end,
		findPlayer = function(userId: number)
			return Players:GetPlayerByUserId(userId)
		end,
		name = function(player: any)
			return player.DisplayName or player.Name
		end,
		userId = function(player: any)
			return player.UserId
		end,
		stars = function(player: any)
			local api = starsApi()
			if api == nil then
				return 0
			end
			local ok, value = pcall(api.get, player)
			return if ok and Logic.isAmount(value, 0, 2 ^ 53 - 1) then value else 0
		end,
		addStars = function(player: any, n: number)
			local api = starsApi()
			if api == nil then
				return false
			end
			-- "trade" is not an earning reason, so trading never moves the feeders ranking
			local ok, done = pcall(api.add, player, n, "trade")
			return ok and done == true
		end,
		takeStars = function(player: any, n: number)
			local api = starsApi()
			if api == nil then
				return false
			end
			local ok, done = pcall(api.take, player, n)
			return ok and done == true
		end,
		items = function(player: any)
			local api = starsApi()
			if api == nil then
				return {}
			end
			local ok, value = pcall(api.items, player)
			if not ok or type(value) ~= "table" then
				return {}
			end
			local clean: { [string]: number } = {}
			for id, count in value do
				if Logic.isId(id) and Logic.isAmount(count, 1, 2 ^ 53 - 1) then
					clean[id] = count
				end
			end
			return clean
		end,
		giveItem = function(player: any, id: string, n: number)
			local api = starsApi()
			if api == nil then
				return false
			end
			local ok, done = pcall(api.give, player, id, n)
			return ok and done == true
		end,
		removeItem = function(player: any, id: string, n: number)
			local api = starsApi()
			if api == nil then
				return false
			end
			local ok, done = pcall(api.remove, player, id, n)
			return ok and done == true
		end,
		knownItem = function(id: string)
			return itemEntry(id) ~= nil
		end,
		tradeableItem = function(id: string)
			local entry = itemEntry(id)
			return entry ~= nil and entry.tradeable == true
		end,
		itemInfo = function(id: string)
			local entry = itemEntry(id)
			if entry == nil then
				return nil
			end
			-- item names live in Shared.Stars.Text (keyed by item id); the client reads them there
			return {
				nameKey = if type(entry.nameKey) == "string" then entry.nameKey else nil,
				icon = if type(entry.icon) == "string" then entry.icon else nil,
			}
		end,
		requestsEnabled = function(player: any)
			local p = progress(player)
			if p == nil then
				return false
			end
			return not (type(p.settings) == "table" and p.settings.tradeRequests == false)
		end,
		setRequestsEnabled = function(player: any, enabled: boolean)
			local p = progress(player)
			if p == nil or type(p.settings) ~= "table" then
				return false
			end
			p.settings.tradeRequests = enabled
			return true
		end,
		mark = function(player: any)
			local p = progress(player)
			if p == nil then
				return "none"
			end
			return tostring(p.rebirths) .. "/" .. tostring(p.world or "")
		end,
		profile = progress,
		journalHas = function(player: any, id: string)
			local p = progress(player)
			if p == nil or type(p.tradeLog) ~= "table" then
				return false
			end
			for _, seen in p.tradeLog do
				if seen == id then
					return true
				end
			end
			return false
		end,
		journalAdd = function(player: any, id: string)
			local p = progress(player)
			if p == nil then
				return
			end
			if type(p.tradeLog) ~= "table" then
				p.tradeLog = {}
			end
			table.insert(p.tradeLog, id)
			while #p.tradeLog > Config.journalCap do
				table.remove(p.tradeLog, 1)
			end
		end,
		-- The durable ledger (Ledger.luau, wired by Runtime): a swap is committed there
		-- before either wallet moves, and each side drops its entry after its own save.
		commitTrade = if ledger
			then function(tx: any)
				local ok, done = pcall(ledger.commit, tx)
				return ok and done == true
			end
			else nil,
		forgetTrade = if ledger
			then function(player: any, id: string)
				pcall(ledger.done, player.UserId, { id })
			end
			else nil,
		save = function(player: any, partner: any)
			if save == nil then
				return true -- no durable save wired: the regular autosave persists both wallets
			end
			local ok, done = pcall(save, player, partner)
			return ok and done == true
		end,
		newId = function()
			return HttpService:GenerateGUID(false)
		end,
		send = send,
	})

	remote.OnServerEvent:Connect(function(player: Player, action: any, ...: any)
		if type(action) ~= "string" or #action > 12 or not guard.allow(player.UserId, "Trade") then
			return
		end
		service.handle(player, action, ...)
	end)
	remote.Parent = net

	-- /wymiana nick and /trade nick: exact player name or display name on this server.
	local function askByName(player: Player, wanted: string)
		if not guard.allow(player.UserId, "Trade") then
			return
		end
		wanted = string.gsub(wanted, "^%s+", "")
		wanted = string.gsub(wanted, "%s+$", "")
		local lower = string.lower(wanted)
		for _, candidate in Players:GetPlayers() do
			if
				candidate ~= player
				and (string.lower(candidate.Name) == lower or string.lower(candidate.DisplayName) == lower)
			then
				service.request(player, candidate.UserId, false)
				return
			end
		end
	end
	local function onCommand(textSource: any, unfilteredText: string)
		local userId = textSource and textSource.UserId
		if type(userId) ~= "number" or type(unfilteredText) ~= "string" then
			return
		end
		local player = Players:GetPlayerByUserId(userId)
		local wanted = string.match(unfilteredText, "^/%S+%s+(.+)$")
		if player ~= nil and wanted ~= nil then
			askByName(player, wanted)
		end
	end
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		pcall(function()
			local command = Instance.new("TextChatCommand")
			command.Name = "TradeCommand"
			command.PrimaryAlias = "/trade"
			command.SecondaryAlias = "/wymiana"
			command.AutocompleteVisible = false
			command.Triggered:Connect(onCommand)
			command.Parent = TextChatService
		end)
	else
		-- This place still runs the legacy chat: the same two commands arrive as plain
		-- chat lines. Only an exact "/wymiana nick" or "/trade nick" counts, nothing else.
		local function onChatted(player: Player)
			player.Chatted:Connect(function(message: string)
				if type(message) ~= "string" or #message > 64 then
					return
				end
				local wanted = string.match(string.lower(message), "^/wymiana%s+(.+)$")
					or string.match(string.lower(message), "^/trade%s+(.+)$")
				if wanted ~= nil then
					-- names keep their case in the match below, so re-cut from the original
					local original = string.match(message, "^/%S+%s+(.+)$")
					if original ~= nil then
						askByName(player, original)
					end
				end
			end)
		end
		Players.PlayerAdded:Connect(onChatted)
		for _, player in Players:GetPlayers() do
			onChatted(player)
		end
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.25 then
			elapsed = 0
			service.tick()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
		service.leave(player)
	end)
end

return Trade
