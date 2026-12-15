--!strict
-- The HUD shows what a new player needs and adds the rest when it makes sense, each time with a bounce and "New!".
-- Old saves start with everything. Rules in Logic.luau, see docs/ODSLONA.md.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local purchases = require(shared:WaitForChild("Purchases")).purchases
local Logic = require(script.Logic)
local Flag = require(script.Flag)
local Closeup = require(script.Closeup)

local POLL = 0.25
local WAIT = 8 -- seconds after loading until the first decision, even when a part of the state is still missing
local WINDOWS = { "LevelUI", "PetBackdrop", "RecipeUI", "QuestUI" }
local Reveal = {}

export type Hud = {
	setMenu: ({ [string]: boolean }, { [string]: boolean }) -> (),
	isOpen: () -> boolean,
}
-- Launchers that live in other modules: fresh is true when the button just appeared and should announce itself.
export type Targets = { [string]: (on: boolean, fresh: boolean) -> () }
export type Handle = {
	visible: (string) -> boolean,
	eaten: (flavor: string, model: Model) -> (),
	destroy: () -> (),
}

local current: Handle? = nil

local function ownCount(me: Player): number?
	for _, plot in workspace:GetChildren() do
		if plot:GetAttribute("Owner") == me.UserId then
			local factory = plot:FindFirstChild("Factory")
			local count = if factory then factory:GetAttribute("Count") else nil
			if type(count) == "number" then
				return count
			end
		end
	end
	return nil
end

function Reveal.start(net: any, hud: Hud, targets: Targets): Handle
	local me = Players.LocalPlayer
	local state = Logic.new()
	local shown: { [string]: boolean } = { settings = true }
	local alive = true
	local readyAt: number? = nil
	local decided, legacy = false, false
	local haveSnapshot, haveCount = false, false
	local lastCount = 0
	local armed: { [string]: boolean } = {}
	local done: { [string]: boolean } = {}

	net.on("Snapshot", function(data: any)
		if type(data) ~= "table" then
			return
		end
		local found = 0
		for _, value in data.album or {} do
			if value then
				found += 1
			end
		end
		state.albumFound = found
		state.owned = next(data.owned or {}) ~= nil
		haveSnapshot = true
	end)

	local function push()
		local want = Logic.unlocked(state, legacy)
		local fresh: { [string]: boolean } = {}
		local changed = false
		for key, on in want do
			if on and not shown[key] then
				shown[key] = true
				if decided and not legacy then
					fresh[key] = true
				end
				changed = true
				local target = targets[key]
				if target then
					target(true, fresh[key] == true)
				end
			end
		end
		if changed then
			hud.setMenu(shown, fresh)
		end
	end

	local function read()
		local count = ownCount(me)
		if count then
			haveCount = true
			if decided and count == lastCount + 1 and purchases[count] and purchases[count].kind == "machine" then
				local flavor = Logic.flavorOf(purchases[count].id)
				if not done[flavor] then
					armed[flavor] = true
				end
			end
			lastCount = count
			state.purchases = count
		end
		state.rebirths = me:GetAttribute("Rebirths") or 0
		state.canRebirth = me:GetAttribute("CanRebirth") == true
		state.petMask = me:GetAttribute("Pets") or 0
	end

	task.spawn(function()
		-- until the first decision nothing but Settings is shown
		for key, target in targets do
			if key ~= "settings" then
				target(false, false)
			end
		end
		hud.setMenu(shown, {})
		while alive do
			task.wait(POLL)
			if not me:GetAttribute("Ready") then
				continue
			end
			readyAt = readyAt or os.clock()
			read()
			state.seconds = os.clock() - (readyAt :: number)
			if not decided then
				if (haveCount and haveSnapshot) or state.seconds > WAIT then
					decided = true
					legacy = Logic.veteran(state)
					push()
				end
			else
				push()
			end
		end
	end)

	local function blocked(): boolean
		if hud.isOpen() then
			return true
		end
		local gui = me:FindFirstChildOfClass("PlayerGui")
		for _, name in WINDOWS do
			local panel = if gui then gui:FindFirstChild(name) else nil
			if panel and panel:IsA("ScreenGui") and panel.Enabled then
				return true
			end
		end
		return false
	end

	local handle = {} :: Handle
	function handle.visible(key: string): boolean
		return shown[key] == true
	end
	-- Called by the monster that serves the player's own factory, at the moment it starts eating.
	function handle.eaten(flavor: string, model: Model)
		if not armed[flavor] or done[flavor] then
			return
		end
		if Closeup.play(model, blocked) then
			armed[flavor] = nil
			done[flavor] = true
		end
	end
	function handle.destroy()
		alive = false
		if current == handle then
			current = nil
		end
	end
	current = handle
	return handle
end

-- For the monsters that serve the player's own factory; does nothing before start().
function Reveal.eaten(flavor: string, model: Model)
	if current then
		current.eaten(flavor, model)
	end
end

Reveal.Flag = Flag
Reveal.Logic = Logic
return Reveal
