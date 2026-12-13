--!strict
local player = game:GetService("Players").LocalPlayer
local market = game:GetService("MarketplaceService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local catalog = require(shared:WaitForChild("ShopCatalog"))
local locale = require(shared:WaitForChild("Locales"))
local species = require(shared:WaitForChild("MonsterSpecies")).list
local short = require(shared:WaitForChild("Format"))
local Fx = require(script.Parent.Parent.Fx)
local Juice = require(script.Parent.Parent.Juice)
local Ui = require(script.Parent.Parent:WaitForChild("Ui"))
local Scope = require(script.Parent.Scope)
local extras = require(script.Parent.Extras)
local Network = require(script.Parent.Network)

return function(net: typeof(Network()))
	local scope = Scope.new()
	scope.add(Fx.destroy)
	scope.add(Juice.start())
	Fx.startAmbient()
	local function sound(key: string, value: any)
		if key == "music" then
			Fx.setMusic(if value then 1 else 0)
		elseif key == "effects" then
			Fx.setEffects(if value then 1 else 0)
		end
	end
	local quotes: { [string]: number } = {}
	local function prompt(id: string, pass: boolean)
		if not player:GetAttribute("Ready") then
			return
		end
		for _, item in catalog do
			if item.id ~= id or pass ~= item.pass or item.robloxId <= 0 or item.enabled == false then
				continue
			end
			if pass then
				market:PromptGamePassPurchase(player, item.robloxId)
			elseif not item.minutes or (quotes[id] or 0) > 0 then
				market:PromptProductPurchase(player, item.robloxId)
			end
			return
		end
	end
	local hud = Ui.mount(player:WaitForChild("PlayerGui") :: PlayerGui, {
		buyPass = function(id)
			prompt(id, true)
		end,
		buyProduct = function(id)
			prompt(id, false)
		end,
		click = Fx.click,
		shopOpened = function()
			net.send("ShopOpened")
		end,
		quote = function()
			net.send("Quote")
		end,
		claimHoliday = function()
			net.send("ClaimHoliday")
		end,
		claimGift = function()
			net.send("ClaimGift")
		end,
		rebirth = function()
			net.send("Rebirth")
		end,
		setSetting = function(key, value)
			sound(key, value)
			net.send("SetSetting", key, value)
		end,
	})
	scope.add(hud.destroy)
	local panels = extras(net, hud)
	scope.add(panels.destroy)
	local previous = player:GetAttribute("Rebirths")
	local function recipe()
		local count = player:GetAttribute("Rebirths")
		if previous and count and count > previous then
			for _, plot in workspace:GetChildren() do
				if plot:IsA("Model") and plot:GetAttribute("Owner") == player.UserId then
					Fx.rebirth(plot)
					break
				end
			end
		end
		previous = count
		hud.setRebirth(player:GetAttribute("Rebirths") or 0, player:GetAttribute("CanRebirth") == true)
	end
	local function watch(key: string, fn: () -> ())
		scope.listen(player:GetAttributeChangedSignal(key), fn)
		fn()
	end
	watch("Coins", function()
		hud.setCoins(player:GetAttribute("Coins") or 0)
	end)
	watch("Income", function()
		hud.setIncome(player:GetAttribute("Income") or 0)
	end)
	watch("Rebirths", recipe)
	watch("CanRebirth", recipe)
	net.on("Snapshot", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.holiday then
			hud.setHoliday(data.holiday)
		end
		local gift = data.gift
		if gift then
			hud.setGift(gift.day, gift.coins, gift.available)
		end
		quotes = data.quotes or {}
		hud.setShop(data.owned or {}, quotes)
		if data.settings then
			hud.setSettings(data.settings)
			for key, value in data.settings do
				sound(key, value)
			end
		end
		local entries = {}
		for key, found in data.album or {} do
			local index = tonumber(key)
			local entry = index and species[index]
			if found and entry and index then
				entries[index] = { en = entry.name, pl = entry.name, id = entry.id }
			end
		end
		hud.setAlbum(entries)
		panels.snapshot(data)
	end)
	local offlineShown = false
	net.on("Notice", function(kind, value)
		if kind == "offline" then
			-- ClientReady makes the server send the notice again; the player sees it once
			if offlineShown then
				return
			end
			offlineShown = true
		end
		if kind == "rain" then
			Fx.serverEvent()
		else
			Fx.notify()
		end
		if kind == "offline" then
			hud.showOffline(value)
		elseif kind == "gift" then
			hud.notify("coins", "+" .. short(value))
		elseif kind == "monster" then
			hud.notify(
				"discovered",
				if species[value] then locale.get(hud.language(), "m_" .. species[value].id) else ""
			)
		elseif kind == "rain" then
			hud.notify("rainStart", value or "")
		elseif kind == "save_error" then
			hud.notify("saveError")
		elseif kind == "like" then
			hud.notify("liked")
		end
	end)
	return { hud = hud, destroy = scope.destroy }
end
