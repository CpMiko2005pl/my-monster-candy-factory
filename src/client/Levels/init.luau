--!strict
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").Shared
local S = require(shared.Settings)
local c = require(shared.Purchases)
local L = require(shared.Levels)
local client = script.Parent
local Scope = require(client.App.Scope)
local Fx = require(client.Fx)
local Juice = require(client.Juice)
local Quality = require(client.Quality)
local Language = require(client.Language)
local A = require(client.Ui.Art)
local Offers = require(script.Offers)
local W = require(script.Widgets)
local Panel = require(script.Panel)
local Pads = require(script.Pads)
local Signs = require(script.Signs)
local UiLayout = require(client.Ui.Layout)
local interval = S.cooldowns.LevelUp * 1.35

local function progress(m: Model)
	local p = {
		count = m:GetAttribute("Count") or 0,
		coins = player:GetAttribute("Coins") or 0,
		rebirths = player:GetAttribute("Rebirths") or 0,
		levels = {},
		ahead = {},
	}
	for i, item in c.purchases do
		local level = m:GetAttribute("Lv_" .. item.id)
		if level then
			p.levels[item.id] = level
			if i > p.count then
				p.ahead[item.id] = true
			end
		end
	end
	return p
end
local function near(plot: Model)
	local root = player.Character and player.Character.PrimaryPart
	return root ~= nil and (root.Position - plot:GetPivot().Position).Magnitude <= S.requestRadius
end
return function(gui: PlayerGui, net: any)
	local scope = Scope.new()
	local actions: any = {}
	local controller: any = nil
	local mode = 1
	local screen: ScreenGui
	local function close()
		screen.Enabled = false
		if controller then
			controller.stop()
		end
	end
	actions.close = close
	actions.mode = function(n: number)
		mode = n
		if controller then
			controller.refresh()
		end
	end
	actions.cycle = function()
		actions.mode(if mode == 1 then 10 elseif mode == 10 then -1 else 1)
	end
	actions.buy = function(id: string)
		if controller then
			controller.buy(id)
		end
	end
	actions.buyOne = function(id: string)
		if controller then
			controller.buyOne(id)
		end
	end
	actions.all = function()
		if controller then
			controller.all()
		end
	end
	local panel, draw = Panel(gui, actions)
	screen = panel
	scope.add(function()
		panel:Destroy()
	end)
	local entry = Instance.new("ScreenGui")
	entry.Name = "LevelLauncher"
	entry.DisplayOrder = 18
	entry.AutoLocalize = false
	entry.ResetOnSpawn = false
	entry.Parent = gui
	scope.add(function()
		entry:Destroy()
	end)
	local open, caption = W.button(entry, "Upgrade", A.gold, 19, function()
		if controller then
			screen.Enabled = true
			controller.refresh()
		end
	end)
	open.Size = UDim2.fromOffset(106, 50)
	open.Visible = false
	local hudLayout = require(client.Ui.Layout)
	local Layout = require(script.Layout)
	local viewport = Instance.new("ScreenGui")
	viewport.Name = "LevelTag"
	viewport.AutoLocalize = false
	viewport.DisplayOrder = 2
	viewport.ScreenInsets = Enum.ScreenInsets.None
	viewport.ResetOnSpawn = false
	viewport.Parent = gui
	scope.add(function()
		viewport:Destroy()
	end)
	local reserved = {}
	local insetNow, seen, live = Vector2.zero, -1, {}
	local function layout()
		local hud = hudLayout.compute(entry.AbsoluteSize.X, entry.AbsoluteSize.Y)
		local rect = hud.upgrade
		open.Position = UDim2.fromOffset(rect.x, rect.y)
		open.Size = UDim2.fromOffset(rect.w, rect.h)
		local inset = entry.AbsolutePosition - viewport.AbsolutePosition
		reserved = Layout.reserve(hud, inset.X, inset.Y)
		insetNow, seen = inset, -1
	end
	layout()
	scope.listen(entry:GetPropertyChangedSignal("AbsoluteSize"), layout)
	scope.listen(entry:GetPropertyChangedSignal("AbsolutePosition"), layout)
	scope.listen(viewport:GetPropertyChangedSignal("AbsolutePosition"), layout)

	local function attach(plot: Model, m: Model)
		local group = Scope.new()
		local pads = Pads(gui, m, c, group)
		local signs, step = Signs(viewport, m, c, group, actions)
		local dirty = true
		local last = -math.huge
		local budget: number? = nil
		local pending: any = nil
		local current: any = {}
		local currentOne: any = {} -- the same rows for exactly one level: the signs by the machines always buy one
		local reachable = near(plot)
		local beltSeen = L.belt(c, progress(m))
		local function refresh()
			dirty = true
		end
		local function stop()
			budget = nil
			pending = nil
			refresh()
		end
		local function send(row: any, amount: number)
			if
				not row
				or not row.ready
				or os.clock() - last < interval
				or not near(plot)
				or plot:GetAttribute("Owner") ~= player.UserId
			then
				return false
			end
			last = os.clock()
			net.send("LevelUp", row.id, amount)
			Fx.levelUp(amount)
			return true
		end
		local handle = {
			refresh = refresh,
			stop = stop,
			buy = function(id: string)
				if not budget then
					send(current[id], mode)
				end
			end,
			buyOne = function(id: string)
				if not budget then
					send(currentOne[id], 1)
				end
			end,
			all = function()
				if budget then
					stop()
				else
					budget = player:GetAttribute("Coins") or 0
					refresh()
				end
			end,
		}
		controller = handle
		local function update()
			dirty = false
			local p = progress(m)
			local beltNow = L.belt(c, p)
			if beltNow and not beltSeen then
				Fx.belt()
			end
			beltSeen = beltNow
			local rows, best =
				Offers.list(c, p, mode, m:GetAttribute("PriceMult") or 1, player:GetAttribute("Income") or 0)
			local byId = {}
			for _, row in rows do
				byId[row.id] = row
				local prev = current[row.id]
				if prev and row.level > prev.level then
					local item = m:FindFirstChild(row.id)
					local anchor = item
						and (
							item:FindFirstChild("Vat")
							or item:FindFirstChild("Barrel")
							or item:FindFirstChildWhichIsA("BasePart")
						)
					if anchor and anchor:IsA("BasePart") then
						Juice.number(anchor.Position, "+" .. (row.level - prev.level), A.mint)
					end
					if L.marks(c, row.level) > L.marks(c, prev.level) then
						Juice.banner(
							"★ " .. Language.t("p_" .. row.id) .. "  " .. Language.t("lvShort") .. " " .. row.level,
							A.gold
						)
						Juice.cheer(plot)
						Fx.mark()
					end
				end
			end
			current = byId
			if mode == 1 then
				currentOne = byId
			else
				currentOne = {}
				for _, row in
					(Offers.list(c, p, 1, m:GetAttribute("PriceMult") or 1, player:GetAttribute("Income") or 0))
				do
					currentOne[row.id] = row
				end
			end
			if #rows == 0 and screen.Enabled then
				close()
			end
			open.Visible = #rows > 0 and not screen.Enabled
			W.set(caption, "↑ " .. Language.t("lvTitle"))
			open.BackgroundColor3 = if best then A.gold else W.grey
			signs(currentOne)
			if screen.Enabled then
				draw(rows, best, p.coins, mode, budget ~= nil, reachable)
			end
		end
		local function advance(now: number)
			if not budget then
				return
			end
			if not reachable or not screen.Enabled then
				stop()
				return
			end
			if pending then
				local level = m:GetAttribute("Lv_" .. pending.id)
				if not level or now - last > 2 then
					stop()
					return
				end
				if level <= pending.level then
					return
				end
				budget -= pending.price
				pending = nil
			end
			if now - last < interval then
				return
			end
			local p = progress(m)
			p.coins = math.min(p.coins, budget)
			local _, best = Offers.list(c, p, 1, m:GetAttribute("PriceMult") or 1, 0)
			if not best then
				stop()
			elseif send(best, 1) then
				pending = best
			end
		end
		group.listen(m.AttributeChanged, function(key: string)
			if key == "Count" or key == "PriceMult" or key:sub(1, 3) == "Lv_" then
				refresh()
			end
		end)
		for _, key in { "Coins", "Rebirths", "Income" } do
			group.listen(player:GetAttributeChangedSignal(key), refresh)
		end
		group.listen(Language.changed, refresh)
		group.listen(m.ChildAdded, refresh)
		group.listen(m.ChildRemoved, refresh)
		local elapsed = 0
		local used = {}
		local forTabs = {}
		group.listen(run.PreRender, function(dt)
			elapsed += dt
			if elapsed < (if Quality.level == 1 then 1 / 20 else 1 / 40) and not dirty then
				return
			end
			elapsed = 0
			local here = near(plot)
			if reachable ~= here then
				reachable = here
				refresh()
			end
			advance(os.clock())
			if dirty then
				update()
			end
			local camera = workspace.CurrentCamera
			if camera then
				table.clear(used)
				for _, zone in reserved do
					table.insert(used, zone)
				end
				if seen ~= UiLayout.version then
					seen, live = UiLayout.version, Layout.transient(insetNow.X, insetNow.Y)
				end
				for _, zone in live do
					table.insert(used, zone)
				end
				local hidden = screen.Enabled or not reachable
				pads(camera, used, player:GetAttribute("Coins") or 0, hidden)
				table.clear(forTabs)
				for _, zone in used do
					if not Layout.soft[zone] then
						table.insert(forTabs, zone)
					end
				end
				step(camera, forTabs, hidden)
			end
		end)
		group.add(function()
			if controller == handle then
				close()
				controller = nil
				open.Visible = false
			end
		end)
		return group.destroy
	end
	if c.levels then
		for i = 1, S.plots do
			scope.observe(workspace, "Plot" .. i, function(plot)
				local group = Scope.new()
				group.observe(plot, "Factory", function(m)
					local binding = Scope.new()
					local release = nil
					local function update()
						if plot:GetAttribute("Owner") == player.UserId then
							if not release then
								release = attach(plot :: Model, m :: Model)
							end
						elseif release then
							release()
							release = nil
						end
					end
					binding.listen(plot:GetAttributeChangedSignal("Owner"), update)
					binding.add(function()
						if release then
							release()
						end
					end)
					update()
					return binding.destroy
				end)
				return group.destroy
			end)
		end
	end
	return { close = close, destroy = scope.destroy }
end
