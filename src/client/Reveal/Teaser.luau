--!strict
-- "Next flavor" in the goal box: a small monster reacting to the nearest machine that is not bought yet.
-- The second line alternates between the price of the goal and "Chili in 2 buys". See docs/ODSLONA.md.
local client = script.Parent.Parent
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local purchases = require(shared:WaitForChild("Purchases")).purchases
local A = require(client.Ui.Art)
local Language = require(client.Language)
local Flavors = require(client.Monsters.Flavors)
local Logic = require(script.Parent.Logic)
local Text = require(script.Parent.Text)
local locale = require(shared:WaitForChild("Locales"))

local SWAP = 2.6 -- seconds per line; one change every 2.6 s stays far from the flash limit
local Teaser = {}

export type Handle = {
	set: (count: number?) -> (),
	redraw: () -> (),
	destroy: () -> (),
}

local function module(): any
	local found = client:FindFirstChild("Monsters")
	return if found and found:IsA("ModuleScript") then require(found) else nil
end

-- name and price are the two labels of the goal box; they move aside while the chip is shown.
function Teaser.new(goal: Frame, name: TextLabel, price: TextLabel): Handle
	local namePosition, nameSize = name.Position, name.Size
	local pricePosition, priceSize = price.Position, price.Size
	local chip = A.box(goal, "FlavorChip", 3, 2, 32, 32, A.cream, 16)
	A.stroke(chip, A.cream, 2)
	chip.ClipsDescendants = true
	chip.Visible = false
	local view = Instance.new("ViewportFrame")
	view.Name = "Taster"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(205, 195, 220)
	view.LightDirection = Vector3.new(-1, -1, 1)
	view.LightColor = Color3.fromRGB(255, 244, 222)
	view.Parent = chip
	local badge = A.box(goal, "FlavorCount", 23, 22, 15, 14, A.pink, 7)
	A.stroke(badge, A.ink, 1)
	badge.ZIndex = 3
	badge.Visible = false
	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
	count.Size = UDim2.fromScale(1, 1)
	count.Font = Enum.Font.BuilderSansBold
	count.TextColor3 = A.white
	count.TextScaled = true
	count.ZIndex = 4
	count.Parent = badge
	local line = Instance.new("TextLabel")
	line.Name = "NextFlavor"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(38, 17)
	line.Size = UDim2.fromOffset(134, 18)
	line.Font = Enum.Font.BuilderSansBold
	line.TextColor3 = A.gold
	line.TextScaled = true
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.Visible = false
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 16
	limit.Parent = line
	line.Parent = goal

	local flavor = ""
	local remaining = 0
	local active = false
	local generation = 0
	local actor: any = nil
	local showLine = false

	local function layout()
		name.Position = if active then UDim2.fromOffset(38, 1) else namePosition
		name.Size = if active then UDim2.fromOffset(134, 17) else nameSize
		price.Position = if active then UDim2.fromOffset(38, 17) else pricePosition
		price.Size = if active then UDim2.fromOffset(134, 18) else priceSize
		chip.Visible = active
		badge.Visible = active
		price.Visible = not (active and showLine)
		line.Visible = active and showLine
	end

	local function words()
		local code = Language.get()
		local label = locale.get(code, "f_" .. flavor)
		line.Text = if remaining <= 1
			then label .. ": " .. Text.get(code, "nextFlavor")
			else Text.more(code, label, remaining)
		count.Text = if remaining <= 1 then "!" else tostring(remaining)
	end

	local function drop()
		generation += 1
		if actor then
			actor.destroy()
			actor = nil
		end
		view:ClearAllChildren()
	end

	local function build(id: string)
		drop()
		local provider = module()
		if not provider then
			return
		end
		local mine = generation
		local species = provider.species
		local pick = species[(table.find(
			{ "strawberry", "lime", "chili", "fizzy", "mint", "jelly", "thunder", "galaxy" },
			id
		) or 1) * 3 % #species + 1]
		local made = provider.create(pick.id, view, CFrame.identity)
		actor = made
		local center, extent = made.model:GetBoundingBox()
		local camera = Instance.new("Camera")
		camera.FieldOfView = 32
		local distance = math.max(extent.X, extent.Y, extent.Z) * 2.35
		camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(0.14, 0.08, -1) * distance, center.Position)
		camera.Parent = view
		view.CurrentCamera = camera
		task.spawn(function()
			while generation == mine and actor == made do
				local seconds = made.eat(id)
				task.wait(math.max(seconds, 1) + 0.4)
			end
		end)
	end

	local swapping = 0
	local function swap(id: number)
		task.delay(SWAP, function()
			if swapping ~= id or not active then
				return
			end
			showLine = not showLine
			layout()
			swap(id)
		end)
	end

	local handle = {} :: Handle
	function handle.set(at: number?)
		local machine = if at then Logic.nextMachine(purchases, at) else nil
		if not machine then
			if active then
				active = false
				swapping += 1
				showLine = false
				drop()
				flavor = ""
				layout()
			end
			return
		end
		remaining = machine.remaining
		if machine.flavor ~= flavor then
			flavor = machine.flavor
			local f = Flavors.byId[flavor]
			chip.BackgroundColor3 = if f then Color3.fromHex(f.candy):Lerp(A.white, 0.25) else A.cream
			build(flavor)
		end
		words()
		if not active then
			active = true
			showLine = false
			swapping += 1
			swap(swapping)
		end
		layout()
	end
	function handle.redraw()
		if active then
			words()
		end
	end
	function handle.destroy()
		swapping += 1
		active = false
		drop()
		chip:Destroy()
		badge:Destroy()
		line:Destroy()
		name.Position, name.Size, price.Position, price.Size = namePosition, nameSize, pricePosition, priceSize
		price.Visible = true
	end
	return handle
end

return Teaser
