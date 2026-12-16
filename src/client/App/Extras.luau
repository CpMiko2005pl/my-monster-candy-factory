--!strict
local player = game:GetService("Players").LocalPlayer
local client = script.Parent.Parent
local Scope = require(script.Parent.Scope)
local Network = require(script.Parent.Network)
local Fx = require(client.Fx)

return function(net: typeof(Network()), hud: any)
	local scope = Scope.new()
	scope.add(require(client.Surprises)(net))
	local gui = player:WaitForChild("PlayerGui") :: PlayerGui
	local stars = require(client.Stars)(gui, net)
	scope.add(stars.destroy)
	local levels = require(client.Levels)(gui, net)
	scope.add(levels.destroy)
	local function language()
		return if hud.language() == "pl" then "pl" else "en"
	end
	local function translate(panel: any)
		if not panel.setLanguage then
			return -- the panel follows Language itself
		end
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
	scope.add(require(client.Rebirth).start(recipes))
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
			recipes.set(data.recipes, os.time(), data.refund)
			hasRecipes = true
			hud.setUpgrades(titles[language()].title, recipes.open)
		end
	end

	local questModule = client:FindFirstChild("QuestUi")
	local quests: any = nil
	-- The launcher shows only when there is a quest list and Reveal says the player is ready for it.
	local questData, questReveal = false, false
	local function applyQuests()
		if quests then
			quests.setLauncherVisible(questData and questReveal)
		end
	end
	if questModule and questModule:IsA("ModuleScript") then
		quests = require(questModule).mount(gui, {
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
			questData = true
			applyQuests()
		end)
		net.on("CodeResult", quests.setCodeResult)
	end
	-- Step-by-step HUD: the menu buttons live in Ui, the pet button and the quest launcher are switched here.
	local Reveal = require(client.Reveal)
	local function announce(gui_: string, name: string, fresh: boolean)
		local holder = gui:FindFirstChild(gui_)
		local b = if holder then holder:FindFirstChild(name, true) else nil
		if fresh and b and b:IsA("GuiButton") then
			Reveal.Flag.mark(b, false, true)
		end
	end
	scope.add(Reveal.start(net, hud, {
		pets = function(on: boolean, fresh: boolean)
			local entry = gui:FindFirstChild("PetButton")
			if entry and entry:IsA("ScreenGui") then
				entry.Enabled = on
			end
			announce("PetButton", "Pets", fresh)
		end,
		quests = function(on: boolean, fresh: boolean)
			questReveal = on
			applyQuests()
			announce("QuestLauncher", "Quests", fresh)
		end,
	}).destroy)
	-- One window at a time: whichever opens last closes the others.
	local closers: { [string]: () -> () } = {
		stars = stars.close,
		levels = levels.close,
		pets = pets.close,
		recipes = recipes.close,
		hud = hud.close,
	}
	if quests then
		closers.quests = quests.close
	end
	local function exclusive(owner: string)
		for name, close in closers do
			if name ~= owner then
				close()
			end
		end
	end
	local function watchGui(owner: string, name: string)
		local panel = gui:FindFirstChild(name)
		if panel and panel:IsA("ScreenGui") then
			scope.listen(panel:GetPropertyChangedSignal("Enabled"), function()
				if (panel :: ScreenGui).Enabled then
					exclusive(owner)
				end
			end)
		end
	end
	watchGui("stars", "StarShop")
	watchGui("levels", "LevelUI")
	watchGui("pets", "PetBackdrop")
	watchGui("recipes", "RecipeUI")
	watchGui("quests", "QuestUI")
	scope.listen(hud.windowOpened, function()
		exclusive("hud")
	end)
	local playground = require(client.Playground)
	translate(playground)
	scope.observe(workspace, "Playground", function()
		playground.start()
		return playground.destroy
	end)
	return { snapshot = snapshot, destroy = scope.destroy }
end
