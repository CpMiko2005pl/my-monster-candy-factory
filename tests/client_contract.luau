--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function child(self: any, key: string)
	return assert(self[key], key)
end
local shared = {
	WaitForChild = child,
	ShopCatalog = {
		{ id = "small", robloxId = 42, minutes = 15, pass = false },
		{ id = "disabled", robloxId = 0, pass = true },
	},
	MonsterSpecies = require("../src/shared/MonsterSpecies"),
	Locales = require("../src/shared/Locales"),
	Format = require("../src/shared/Format"),
}
local events: any = {}
local data: any = { Coins = 321, Income = 7, Ready = true, Rebirths = 1, CanRebirth = false }
local player: any = {
	WaitForChild = child,
	PlayerGui = {},
	GetAttribute = function(_, key)
		return data[key]
	end,
	GetAttributeChangedSignal = function(_, key)
		return {
			Connect = function(_, fn)
				events[key] = fn
				return {
					Disconnect = function()
						events[key] = nil
					end,
				}
			end,
		}
	end,
}
local last: any = {}
local function recorder(key: string)
	return function(...)
		last[key] = table.pack(...)
	end
end
local hud: any = {
	language = function()
		return "pl"
	end,
}
for _, method in
	{
		"setCoins",
		"setIncome",
		"setGift",
		"setHoliday",
		"setAlbum",
		"setSettings",
		"setShop",
		"setRebirth",
		"notify",
		"showOffline",
		"destroy",
	}
do
	hud[method] = recorder(method)
end
local actions: any
local client = {
	WaitForChild = child,
	Ui = {
		mount = function(_, callbacks)
			actions = callbacks
			return hud
		end,
	},
	Fx = {
		startAmbient = recorder("ambient"),
		setMusic = recorder("music"),
		setEffects = recorder("effects"),
		click = recorder("click"),
		notify = recorder("sound"),
		serverEvent = recorder("rain"),
		destroy = recorder("stop"),
	},
	Juice = {
		start = function()
			return recorder("juice")
		end,
	},
}
local app = {
	Parent = client,
	Scope = require("../src/client/App/Scope"),
	Network = {},
	Extras = function()
		return { snapshot = recorder("extras"), destroy = recorder("remove") }
	end,
}
local services = {
	Players = { LocalPlayer = player },
	ReplicatedStorage = { WaitForChild = child, Shared = shared },
	MarketplaceService = { PromptProductPurchase = recorder("purchase"), PromptGamePassPurchase = recorder("pass") },
}
local env = {
	game = {
		GetService = function(_, key)
			return child(services, key)
		end,
	},
	script = { Parent = app },
	require = function(source)
		return source
	end,
}
local mount = luau.load(fs.readFile("src/client/App/Interface.luau"), { environment = env, injectGlobals = true })()
local view = mount({
	on = function(name, fn)
		events[name] = fn
	end,
	send = recorder("send"),
})
assert(last.setCoins[1] == 321 and last.setIncome[1] == 7)
data.Coins = 500
events.Coins()
assert(last.setCoins[1] == 500)
events.Snapshot({})
actions.buyProduct("small")
actions.buyPass("disabled")
assert(not last.purchase and not last.pass)
events.Snapshot({
	album = { ["1"] = true, [24] = true, [4] = false },
	gift = { day = 3, coins = 50, available = true },
	quotes = { small = 1125000 },
	settings = { language = "pl", effects = false, music = true },
	owned = { boots = true },
})
assert(last.setAlbum[1][1].id == "gumball" and last.setAlbum[1][24].id == "lunar" and not last.setAlbum[1][4])
assert(last.music[1] == 1 and last.effects[1] == 0 and last.setGift[2] == 50)
actions.buyProduct("small")
assert(last.purchase[3] == 42)
actions.claimGift()
assert(last.send.n == 1 and last.send[1] == "ClaimGift")
actions.setSetting("effects", true)
assert(last.send.n == 3 and last.send[1] == "SetSetting" and last.effects[1] == 1)
events.Notice("gift", 1125000)
assert(last.notify[2] == "+1.1M")
events.Notice("offline", 99)
assert(last.showOffline[1] == 99)
events.Notice("save_error")
assert(last.notify[1] == "saveError")
view.destroy()
assert(last.remove and last.stop and last.destroy and not events.Coins)
