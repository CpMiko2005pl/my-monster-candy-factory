--!strict
local player = game:GetService("Players").LocalPlayer
local client = script.Parent.Parent
local Scope = require(script.Parent.Scope)
local Network = require(script.Parent.Network)
local Fx = require(client.Fx)

return function(net: typeof(Network()), hud: any)
	local scope = Scope.new()
	local gui = player:WaitForChild("PlayerGui") :: PlayerGui
	local function language()
		return if hud.language() == "pl" then "pl" else "en"
	end
	local function translate(panel: any)
		local function update()
			panel.setLanguage(language())
		end
		scope.listen(hud.languageChanged, update)
		update()
	end
	local pets = require(client.Pets).start({
		monsters = require(client.Monsters),
		click = Fx.click,
		language = language,
		languageChanged = hud.languageChanged,
		choose = function(id: string)
			net.send("ChoosePet", id)
		end,
		unlocked = function(sentence: string)
			Fx.notify()
			hud.notify(sentence)
		end,
	})
	scope.add(pets.destroy)

	local recipes = require(client.RecipeUi).mount(gui, {
		click = Fx.click,
		buy = function(id: string)
			net.send("BuyRecipe", id)
		end,
		refund = function()
			net.send("RefundRecipes")
		end,
	})
	scope.add(recipes.destroy)
	translate(recipes)
	local titles = require(client.RecipeUi.Text)
	local hasRecipes = false
	scope.listen(hud.languageChanged, function()
		if hasRecipes then
			hud.setUpgrades(titles[language()].title, recipes.open)
		end
	end)
	local function snapshot(data: any)
		pets.setAlbum(data.album or {})
		if data.recipes then
			recipes.set(data.recipes, os.time())
			hasRecipes = true
			hud.setUpgrades(titles[language()].title, recipes.open)
		end
	end

	local questModule = client:FindFirstChild("QuestUi")
	if questModule and questModule:IsA("ModuleScript") then
		local quests = require(questModule).mount(gui, {
			click = Fx.click,
			claim = function(index: number)
				net.send("ClaimQuest", index)
			end,
			redeem = function(code: string)
				net.send("RedeemCode", code)
			end,
		})
		quests.setLauncherVisible(false)
		scope.add(quests.destroy)
		translate(quests)
		net.on("Quests", function(view)
			quests.setQuests(view)
			quests.setLauncherVisible(true)
		end)
		net.on("CodeResult", quests.setCodeResult)
	end
	local playground = require(client.Playground)
	translate(playground)
	scope.observe(workspace, "Playground", function()
		playground.start()
		return playground.destroy
	end)
	return { snapshot = snapshot, destroy = scope.destroy }
end
