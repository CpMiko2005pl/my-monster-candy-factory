--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local shared = game:GetService("ReplicatedStorage").Shared
local E = require(shared.Economy)
local PurchaseOrder = require(shared.PurchaseOrder)
local C = require(shared.Purchases)
local S = require(shared.Settings)
local Session = require(script.Parent.Session)
local Pets = require(script.Parent.Pets)
local playground: any
local Social = require(script.Parent.Social)
local services = require(script.Parent.Services)
local analytics = services.analytics
local Commerce = require(script.Parent.Commerce)
local Profile = require(script.Parent.Profile)
local Upgrades = require(script.Parent.Upgrades)
local Goals = require(script.Parent.Goals)
local Orders = require(script.Parent.Orders)
local Production = require(script.Parent.Production)
local F = require(shared.FeatureConfig)
local Daily = require(shared.Quests.Daily)
local Surprises = require(script.Parent.Surprises)
local Net = require(script.Parent.Net)
local Factory = require(script.Parent.Factory)
local Levels = require(script.Parent.Levels)

local update: Session.Store = Session.memory()
if not RunService:IsStudio() then
	local store = game:GetService("DataStoreService"):GetDataStore(S.storeName)
	update = function(key, transform)
		return store:UpdateAsync(key, function(old)
			local result = transform(old)
			if result then
				return result, { tonumber(key) }
			end
			return nil
		end)
	end
end

-- Committed trades waiting for a profile that has not applied them yet live in their
-- own DataStore (docs/WYMIANA.md, "Trwałość"); Studio keeps them in memory like profiles.
-- Reads go through GetAsync, so settling at join spends no write next to the profile load.
local tradeRecords: { [string]: any } = {}
local tradeUpdate: Session.Store = function(key, transform)
	local result = transform(tradeRecords[key])
	if result then
		tradeRecords[key] = result
	end
	return result
end
local tradeGet: (string) -> any = function(key)
	return tradeRecords[key]
end
if not RunService:IsStudio() then
	local tradeStore = game:GetService("DataStoreService"):GetDataStore(require(shared.Trade.Config).ledgerStore)
	tradeUpdate = function(key, transform)
		return tradeStore:UpdateAsync(key, function(old)
			local result = transform(old)
			if result then
				return result, { tonumber(key) }
			end
			return nil
		end)
	end
	tradeGet = function(key)
		return tradeStore:GetAsync(key)
	end
end
local tradeLedger: any = require(script.Parent.Trade.Ledger).new(tradeUpdate, os.time, function(delay: number)
	task.wait(delay)
end, tradeGet)

type Entry = {
	session: Session.Session,
	plot: Model,
	model: Model?,
	leaving: boolean,
	rate: number,
	order: any,
	effects: any,
	auto: boolean?,
	vip: boolean?,
	income: number?,
	speed: number?,
	day: number,
	nextSave: number,
	nextBuy: number,
	nextCollect: number,
	nextAuto: number,
	onPad: boolean,
	onPile: boolean,
	friends: number?,
	friendConnection: RBXScriptConnection?,
	spawnConnection: RBXScriptConnection?,
	offline: number,
	offlineResent: boolean,
}
local entries: { [Player]: Entry } = {}
local plots: { Model } = {}
local closing = false
local Runtime = {}

local production = Production.new(C, entries, time(), function(by)
	workspace:SetAttribute("RainBy", by)
	for player, e in entries do
		if e.model and not e.leaving then
			if by == "" then
				Social.sync(player, e.plot, e.session.data, e.rate, true)
			end
			Net.send(player, "Notice", "rain", by)
		end
	end
end, services.live)
local function refresh(player: Player, e: Entry)
	local p = e.session.data
	e.rate = production.rate(e, time())
	Pets.sync(player, p)
	Social.sync(player, e.plot, p, e.rate)
	player:SetAttribute("CanRebirth", p.count == #C.purchases)
	player:SetAttribute("Coins", p.coins)
	player:SetAttribute("Income", e.rate)
	player:SetAttribute("Rebirths", p.rebirths)
	local m = e.model :: Model
	if m:GetAttribute("Theme") ~= e.plot:GetAttribute("Theme") or m:GetAttribute("VIP") ~= e.vip then
		m:Destroy()
		m = Factory.restore(e.plot, p)
		e.model = m
	end
	Factory.offer(m, p.count, E.price(C, p, e.effects.priceMult))
	Levels.pads(m, p, e.effects.priceMult)
	Factory.pile(m, math.floor(p.pile))
	Levels.sync(m, p, e.effects.priceMult)
	Net.snapshot(player, e)
end

local rainEnd = 0
local function step()
	local now = time()
	Surprises.before()
	production.step(now)
	Surprises.after()
	local hunger, untilTime = production.state()
	workspace:SetAttribute("Hunger", hunger)
	if untilTime ~= rainEnd then
		rainEnd = untilTime
		workspace:SetAttribute("RainUntil", workspace:GetServerTimeNow() + rainEnd - now)
	end
	if now >= rainEnd and rainEnd > 0 then
		workspace:SetAttribute("RainBy", "")
	end
	for player, e in entries do
		if e.model and not e.leaving then
			local rate = production.rate(e, now)
			if rate ~= e.rate then
				e.rate = rate
				Social.sync(player, e.plot, e.session.data, rate)
				player:SetAttribute("Income", rate)
			end
		end
	end
end

local function inside(pos: Vector3, target: BasePart): boolean
	local d = pos - target.Position
	return d.Y >= 0 and d.Y <= S.maxHeight and d.X * d.X + d.Z * d.Z <= S.padRadius ^ 2
end

local function collect(player: Player, p: any): boolean
	local amount = E.collect(p)
	if amount > 0 then
		Goals.record(player, entries[player], "collect", amount)
		analytics.earn(player, "collect", amount, p.coins)
	end
	return amount > 0
end
local function tickFactory(player: Player, e: Entry)
	local m = e.model
	if not m or e.leaving then
		return
	end
	if e.session.state == "closed" or os.time() >= e.session.expires then
		analytics.leave(player)
		player:Kick("Session expired. Please reconnect.")
		return
	end
	local p = e.session.data
	Orders.tick(player, e, time())
	Goals.tick(player, e, e.day ~= math.floor(os.time() / F.daySeconds))
	if e.day ~= math.floor(os.time() / F.daySeconds) then
		Net.snapshot(player, e)
	end
	if (e.auto or Levels.belt(p)) and time() >= e.nextAuto and e.session.state == "active" and collect(player, p) then
		e.nextAuto = time() + S.autoInterval
		player:SetAttribute("Coins", p.coins)
	end
	Commerce.redeem(player, e, production, step)
	local amount = math.floor(p.pile)
	if amount ~= m:GetAttribute("Amount") then
		Factory.pile(m, amount)
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if
		not root
		or not root:IsA("BasePart")
		or not humanoid
		or humanoid.Health <= 0
		or e.plot:GetAttribute("Owner") ~= player.UserId
	then
		return
	end
	if e.session.state ~= "active" then
		return
	end
	local index = Levels.padAt(m, p, function(target)
		return inside(root.Position, target)
	end)
	local pad, pile = index ~= nil, inside(root.Position, m.Pile)
	-- The pile keeps paying out while the player stands on it, one portion per cooldown.
	local buying = pad and not e.onPad
	e.onPad, e.onPile = pad, pile
	if pile and time() >= e.nextCollect then
		e.nextCollect = time() + S.cooldown
		if collect(player, p) then
			refresh(player, e)
		end
		return
	end
	if not buying or time() < e.nextBuy then
		return
	end
	e.nextBuy = time() + S.cooldown
	local item = index and C.purchases[index]
	if item then
		local cost = E.priceAt(C, p, index, e.effects.priceMult)
		if not E.buy(C, p, item.id, e.effects.priceMult) then
			return
		end
		analytics.purchase(player, p.count, item.id, cost, p.coins)
		Factory.build(m, index)
	else
		return
	end
	refresh(player, e)
	Goals.record(player, e, "buy")
end

local function leave(player: Player)
	local e = entries[player]
	if not e or e.leaving then
		return
	end
	step()
	Surprises.leave(player)
	e.leaving = true
	if e.friendConnection then
		e.friendConnection:Disconnect()
	end
	Commerce.leave(player)
	Net.remove(player.UserId)
	player:SetAttribute("Ready", false)
	if e.spawnConnection then
		e.spawnConnection:Disconnect()
	end
	if e.model then
		e.model:Destroy()
	end
	e.plot:SetAttribute("Owner", nil)
	e.plot:SetAttribute("Theme", "default")
	e.plot:SetAttribute("VIP", false)
	e.plot:SetAttribute("Likes", 0)
	Factory.style(e.plot, 0)
	while e.session.state == "loading" or e.session.state == "saving" do
		task.wait()
	end
	if e.session.state == "active" and not Session.save(e.session, true) then
		analytics.saveError(player, "final")
		warn("Final save failed")
	end
	analytics.leave(player)
	entries[player] = nil
end

local function join(player: Player)
	if closing or entries[player] or player.Parent ~= Players then
		return
	end
	local plot = nil
	for _, candidate in plots do
		if not candidate:GetAttribute("Owner") then
			plot = candidate
			break
		end
	end
	if not plot then
		player:Kick("All factories are occupied.")
		return
	end
	player:SetAttribute("Ready", false)
	plot:SetAttribute("Owner", player.UserId)
	local session = Session.new(update, player.UserId, HttpService:GenerateGUID(false), S, os.time, function(delay)
		task.wait(delay)
	end)
	local e: Entry = {
		plot = plot,
		session = session,
		model = nil,
		leaving = false,
		rate = 0,
		order = Orders.new(),
		effects = nil,
		day = -1,
		nextSave = time() + S.autosave,
		nextBuy = 0,
		nextCollect = 0,
		nextAuto = 0,
		onPad = false,
		onPile = false,
		spawnConnection = nil,
		offline = 0,
		offlineResent = false,
	}
	entries[player] = e
	local function spawnAtPlot(char: Model)
		local root = char:WaitForChild("HumanoidRootPart", 10)
		while root and not char:IsDescendantOf(workspace) and player.Character == char and not e.leaving do
			RunService.Heartbeat:Wait()
		end
		RunService.Heartbeat:Wait()
		if root and not e.leaving and player.Character == char then
			Commerce.character(char, e)
			char:PivotTo(e.plot:GetPivot() * CFrame.new(-2, 6, 31))
		end
	end
	e.spawnConnection = player.CharacterAdded:Connect(spawnAtPlot)
	if player.Character then
		task.spawn(spawnAtPlot, player.Character)
	end
	if
		not Session.load(session, E.new, function(p)
			-- Saves from an older purchase order keep exactly the items they owned (docs/GRYWALNOSC.md point 8).
			PurchaseOrder.migrate(C, p)
			return Profile.valid(C, p) and Social.valid(p.social)
		end, function()
			return not e.leaving and player.Parent == Players
		end)
	then
		if not e.leaving then
			analytics.saveError(player, "load")
			leave(player)
			player:Kick("Could not load your factory. Please reconnect.")
		end
		return
	end
	Upgrades.load(e)
	Commerce.join(player, e)
	if e.leaving then
		return
	end
	PurchaseOrder.migrate(C, session.data) -- a new save gets the current order stamp
	Profile.prepare(session.data, player.LocaleId)
	-- Finish every committed trade this profile has not applied yet before the player
	-- can act. An unreadable ledger or an unsaved settle ends the join, like a failed load.
	local tradeIds, ledgerOk = tradeLedger.settle(player.UserId, session.data)
	if not ledgerOk or (#tradeIds > 0 and not Session.save(session, false, true)) then
		if not e.leaving then
			analytics.saveError(player, "load")
			leave(player)
			player:Kick("Could not load your factory. Please reconnect.")
		end
		return
	end
	if #tradeIds > 0 then
		tradeLedger.done(player.UserId, tradeIds)
	end
	step()
	if playground then
		playground.restore(player, session.data.trackBest)
	end
	analytics.join(player, session.data)
	e.friends = Social.multiplier(player)
	e.friendConnection = player:GetAttributeChangedSignal("FriendMultiplier"):Connect(function()
		if e.leaving or not e.model then
			return
		end
		step()
		e.friends = Social.multiplier(player)
		refresh(player, e)
	end)
	local offline = Profile.enter(session, production.rate(e, time(), true), e.effects)
	e.offline = offline
	if offline > 0 then
		analytics.earn(player, "offline", offline, session.data.coins)
		Net.send(player, "Notice", "offline", offline)
	end
	Goals.enter(player, e)
	e.model = Factory.restore(e.plot, session.data)
	require(script.Parent.Stars).sync(player, session.data)
	refresh(player, e)
	Surprises.join(player, e)
	require(script.Parent.Missions).record(player, e, "enter")
	player:SetAttribute("Ready", true)
end

-- The client asks once after it has connected every receiver: state sent before that may have been lost.
-- Nothing is paid or rolled again, the same data is simply sent a second time.
function Runtime.resend(player: Player)
	local e = entries[player]
	if not e or not e.model or e.leaving then
		return
	end
	Net.snapshot(player, e)
	Net.send(player, "Quests", Daily.view(e.session.data.quests, os.time()))
	if e.offline > 0 and not e.offlineResent then
		e.offlineResent = true
		Net.send(player, "Notice", "offline", e.offline)
	end
end

function Runtime.start()
	local world = script.Parent:FindFirstChild("World")
	if world and world:IsA("ModuleScript") then
		require(world).build()
		playground = require(script.Parent.Playground)
		playground.start(function(player: Player, seconds: number)
			local p: any = Runtime.progress(player)
			if p then
				p.trackBest = seconds
			end
		end)
		local holiday = script.Parent:FindFirstChild("Holiday")
		if holiday and holiday:IsA("ModuleScript") then
			require(holiday).build()
		end
	end
	workspace:SetAttribute("Hunger", 0)
	workspace:SetAttribute("RainUntil", 0)
	workspace:SetAttribute("RainBy", "")
	workspace:SetAttribute("FeedPhase", "fill")
	workspace:SetAttribute("FeedHelpers", "")
	workspace:SetAttribute("FeedCatchUntil", 0)
	services.start()
	require(script.Parent.Stars).start(Runtime.progress)
	Social.start(Runtime.progress)
	Commerce.start(entries, production, step, refresh, function()
		return closing
	end)
	local actions = require(script.Parent.Net.Actions)(entries, Runtime.progress, inside, step, refresh)
	Net.start(function(player: Player, name: string, ...: any)
		if name == "Catch" then
			if Runtime.progress(player) then
				Surprises.catch(player, ...)
			end
		elseif name == "ClientReady" then
			Runtime.resend(player)
		else
			actions(player, name, ...)
		end
	end)
	require(script.Parent.Stars.Shop).start(entries, Runtime.progress)
	local clicks = script.Parent:FindFirstChild("Clicks")
	if clicks and clicks:IsA("ModuleScript") then
		require(clicks).start(Runtime.progress)
	end
	local gifts = script.Parent:FindFirstChild("Gifts")
	if gifts and gifts:IsA("ModuleScript") then
		require(gifts).start(Runtime.progress)
	end
	local brag = script.Parent:FindFirstChild("Brag")
	if brag and brag:IsA("ModuleScript") then
		require(brag).start(Runtime.progress)
	end
	local feed = script.Parent:FindFirstChild("Feed")
	if feed and feed:IsA("ModuleScript") then
		require(feed).start(Runtime.progress, production, production.announceRain)
	end
	local toys = script.Parent:FindFirstChild("Toys") -- paying toys (garden, lever), see docs/ZABAWKI.md
	if toys and toys:IsA("ModuleScript") then
		require(toys).start(Runtime.progress)
	end
	local neighbors = script.Parent:FindFirstChild("Neighbors") -- visits and hearts, see docs/SASIEDZI.md
	if neighbors and neighbors:IsA("ModuleScript") then
		require(neighbors).start(Runtime.progress)
	end
	local trade = script.Parent:FindFirstChild("Trade") -- player trading, see docs/WYMIANA.md
	if trade and trade:IsA("ModuleScript") then
		require(trade).start(Runtime.progress, function(player: Player, partner: Player): boolean
			-- A finished swap is saved at once for both players, durably, before anyone is told.
			local e = entries[player]
			local peer = entries[partner]
			return e ~= nil and peer ~= nil and Session.save(e.session, false, true, peer.session)
		end, tradeLedger)
	end
	for i = 1, S.plots do
		local plot = Factory.plot(i)
		plot:SetAttribute("Theme", "default")
		plot:SetAttribute("Likes", 0)
		table.insert(plots, plot)
	end
	Players.PlayerRemoving:Connect(leave)
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	game:BindToClose(function()
		closing = true
		for player in table.clone(entries) do
			task.spawn(leave, player)
		end
		while next(entries) do
			task.wait()
		end
	end)
	local nextFlush = 0
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < S.step then
			return
		end
		elapsed = 0
		if time() >= nextFlush then
			nextFlush = time() + 1
			analytics.flush()
		end
		step()
		Surprises.tick(time())
		for player, e in entries do
			tickFactory(player, e)
			if e.model and not e.leaving and time() >= e.nextSave and e.session.state == "active" then
				e.nextSave = time() + S.autosave
				task.spawn(function()
					if not Session.save(e.session, false) then
						analytics.saveError(player, "autosave")
						Net.send(player, "Notice", "save_error")
						warn("Autosave failed")
					end
				end)
			end
		end
	end)
end

function Runtime.progress(player: Player): E.Progress?
	local e = entries[player]
	if
		closing
		or not e
		or not e.model
		or e.leaving
		or e.session.state ~= "active"
		or e.session.expires <= os.time()
	then
		return nil
	end
	return e.session.data
end
return Runtime
