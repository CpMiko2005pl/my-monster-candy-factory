--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local shared = game:GetService("ReplicatedStorage").Shared
local E = require(shared.Economy)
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
local Orders = require(script.Parent.Orders)
local Production = require(script.Parent.Production)
local F = require(shared.FeatureConfig)
local Net = require(script.Parent.Net)
local Factory = require(script.Parent.Factory)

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
	Factory.pile(m, math.floor(p.pile))
	Net.snapshot(player, e)
end

local rainEnd = 0
local function step()
	local now = time()
	production.step(now)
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
	if e.day ~= math.floor(os.time() / F.daySeconds) then
		Net.snapshot(player, e)
	end
	if e.auto and time() >= e.nextAuto and e.session.state == "active" and collect(player, p) then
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
	local pad, pile = inside(root.Position, m.Pad), inside(root.Position, m.Pile)
	local buying, collecting = pad and not e.onPad, pile and not e.onPile
	e.onPad, e.onPile = pad, pile
	if collecting and time() >= e.nextCollect then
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
	local item = C.purchases[p.count + 1]
	if item then
		local cost = E.price(C, p, e.effects.priceMult)
		if not E.buy(C, p, item.id, e.effects.priceMult) then
			return
		end
		analytics.purchase(player, p.count, item.id, cost, p.coins)
		Factory.build(m, p.count)
	else
		return
	end
	refresh(player, e)
end

local function leave(player: Player)
	local e = entries[player]
	if not e or e.leaving then
		return
	end
	step()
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
			char:PivotTo(e.plot:GetPivot() * CFrame.new(4, 6, 26))
		end
	end
	e.spawnConnection = player.CharacterAdded:Connect(spawnAtPlot)
	if player.Character then
		task.spawn(spawnAtPlot, player.Character)
	end
	if
		not Session.load(session, E.new, function(p)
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
	Profile.prepare(session.data, player.LocaleId)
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
	if offline > 0 then
		analytics.earn(player, "offline", offline, session.data.coins)
		Net.send(player, "Notice", "offline", offline)
	end
	e.model = Factory.restore(e.plot, session.data)
	refresh(player, e)
	player:SetAttribute("Ready", true)
end

local function dispatch(player: Player, name: string, a: any, b: any)
	local e = entries[player]
	if e and e.model and not e.leaving and e.session.state == "saving" and name == "SetSetting" then
		Net.snapshot(player, e)
		return
	end
	local p: any = Runtime.progress(player)
	if not e or not p or e.plot:GetAttribute("Owner") ~= player.UserId then
		return
	end
	if name == "Like" then
		if Social.like(player, a) then
			Net.send(player, "Notice", "like")
		end
		return
	end
	local m = e.model :: Model
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if
		not root
		or not root:IsA("BasePart")
		or not h
		or h.Health <= 0
		or not ((root.Position - e.plot:GetPivot().Position).Magnitude <= S.requestRadius)
	then
		return
	end
	if name == "Rebirth" and inside(root.Position, m.Pad) then
		step()
		local before = p.coins
		if E.rebirth(C, p) then
			analytics.rebirth(player, p.rebirths, before)
			Upgrades.rebirth(e)
			if e.order.flavor ~= "" then
				Net.send(player, "GourmetResult", e.order.id, false, 0)
			end
			e.order = Orders.new()
			m:Destroy()
			e.model = Factory.restore(e.plot, p)
			refresh(player, e)
		end
	elseif name == "BuyRecipe" or name == "RefundRecipes" then
		step()
		if Upgrades.change(e, name, a, os.time()) then
			if char then
				Commerce.character(char, e)
			end
			refresh(player, e)
		end
	elseif name == "ChoosePet" then
		if Pets.choose(p, a) then
			Pets.sync(player, p)
		end
	elseif name == "ClaimGift" or name == "ClaimHoliday" then
		local coins = if name == "ClaimGift" then Profile.claim(p, os.time()) else Profile.holiday(p, os.time())
		if coins > 0 then
			analytics.earn(player, "gift", coins, p.coins)
			Net.send(player, "Notice", "gift", coins)
			refresh(player, e)
		end
	elseif name == "ServeGourmet" and (root.Position - e.plot:GetPivot().Position).Magnitude <= S.serveRadius then
		step()
		if Orders.serve(player, e, a) then
			refresh(player, e)
		end
	elseif name == "SetSetting" then
		p.settings = table.clone(p.settings)
		p.settings[a] = b
		Net.snapshot(player, e)
	elseif name == "ShopOpened" then
		analytics.shopOpen(player)
	elseif name == "Quote" then
		Commerce.quote(player, e)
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
	services.start()
	Social.start(Runtime.progress)
	Commerce.start(entries, production, step, refresh, function()
		return closing
	end)
	Net.start(dispatch)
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
