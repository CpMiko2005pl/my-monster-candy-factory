--!strict
local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local S = require(shared:WaitForChild("Settings"))
local C = require(shared:WaitForChild("Purchases"))
local format = require(shared:WaitForChild("Format"))
local candies = require(script:WaitForChild("Candies"))
local pl = string.sub(game:GetService("LocalizationService").RobloxLocaleId, 1, 2) == "pl"
local names = {
	"Maszyna truskawkowa",
	"Okienko",
	"Lukrownica",
	"Kwaśna limonka",
	"Ściany w paski",
	"Posypka",
	"Maszyna chili",
	"Drugie okienko",
	"Dach i neon",
	"Napój gazowany",
	"Czekoladowy wodospad",
	"Lodowa mięta",
	"Piętro",
	"Galaretka",
	"Pomocnicy",
	"Pakowarka",
	"Grom",
	"Słodki ogród",
	"Turbo taśmy",
	"Galaktyka",
	"Tęczowy lukier",
	"Zamkowa wieża",
	"Królewskie okienko",
	"Złoty komin",
}
local cream = Color3.fromHex("FFF1DC")
local mint = Color3.fromHex("5FE3B4")
local gold = Color3.fromHex("FFCA44")
local function label(parent: Instance, color: Color3)
	local t = Instance.new("TextLabel")
	t.BackgroundColor3 = Color3.fromHex("2A2350")
	t.TextColor3 = color
	t.TextSize = 17
	t.Font = Enum.Font.GothamBold
	t.Size = UDim2.fromScale(1, 1)
	t.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = t
	t.Parent = parent
	return t
end

local gui = Instance.new("ScreenGui")
gui.Name = "FactoryHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local hud = label(gui, cream)
hud.AnchorPoint = Vector2.new(0.5, 0)
hud.Position = UDim2.new(0.5, 0, 0, 8)
hud.Size = UDim2.fromOffset(244, 44)
local function display()
	hud.Text = (if pl then "Monety  " else "Coins  ")
		.. format(player:GetAttribute("Coins") or 0)
		.. "    +"
		.. format(player:GetAttribute("Income") or 0)
		.. "/s"
end
display()
for _, key in { "Coins", "Income" } do
	player:GetAttributeChangedSignal(key):Connect(display)
end

local function tag(width: number, color: Color3)
	local t = label(gui, color)
	t.Visible = false
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Size = UDim2.fromOffset(width, 48)
	return t
end
local function project(t: TextLabel, p: BasePart, enabled: boolean)
	local camera = workspace.CurrentCamera
	if not enabled or not camera or (camera.CFrame.Position - p.Position).Magnitude > 80 then
		t.Visible = false
		return
	end
	local point, visible = camera:WorldToScreenPoint(p.Position + Vector3.new(0, 3, 0))
	t.Visible = visible
	if visible then
		local half = t.AbsoluteSize.X / 2
		t.Position = UDim2.fromOffset(
			math.clamp(point.X, half, math.max(half, gui.AbsoluteSize.X - half)),
			math.max(106, point.Y)
		)
	end
end
local function attach(plot: Model, m: Model)
	local pad = m:WaitForChild("Pad", 5)
	local pile = m:WaitForChild("Pile", 5)
	if not pad or not pile or not m.Parent then
		return
	end
	local move = candies(m)
	local machines = 0
	local buy = tag(218, mint)
	local cash = tag(110, gold)
	local function offer()
		local count = m:GetAttribute("Count") or 0
		machines = 0
		for i = 1, count do
			if C.purchases[i].kind == "machine" then
				machines += 1
			end
		end
		local item = C.purchases[count + 1]
		if item then
			local price = m:GetAttribute("Price") or 0
			buy.Text = (if pl then names[count + 1] else item.name)
				.. "\n"
				.. (if price == 0 then (if pl then "GRATIS" else "FREE") else format(price))
		else
			buy.Text = if pl then "Nowa receptura\nOd początku" else "Rebirth\nStart over"
		end
	end
	local function amount()
		local n = m:GetAttribute("Amount") or 0
		cash.Text = (if pl then "Zbierz\n" else "Collect\n") .. format(n)
	end
	m:GetAttributeChangedSignal("Count"):Connect(offer)
	m:GetAttributeChangedSignal("Price"):Connect(offer)
	m:GetAttributeChangedSignal("Amount"):Connect(amount)
	offer()
	amount()
	local connection = game:GetService("RunService").PreRender:Connect(function(dt)
		local owned = plot:GetAttribute("Owner") == player.UserId
		project(buy, pad :: BasePart, owned)
		project(cash, pile :: BasePart, owned and machines > 0)
		if
			buy.Visible
			and cash.Visible
			and math.abs(buy.Position.X.Offset - cash.Position.X.Offset) < 170
			and math.abs(buy.Position.Y.Offset - cash.Position.Y.Offset) < 54
		then
			cash.Position = UDim2.fromOffset(cash.Position.X.Offset, buy.Position.Y.Offset + 54)
		end
		if machines > 0 then
			move(dt, machines)
		end
	end)
	m.Destroying:Connect(function()
		connection:Disconnect()
		buy:Destroy()
		cash:Destroy()
	end)
end
for i = 1, S.plots do
	local plot = workspace:WaitForChild("Plot" .. i) :: Model
	local function added(m: Instance)
		if m.Name == "Factory" and m:IsA("Model") then
			task.spawn(attach, plot, m)
		end
	end
	plot.ChildAdded:Connect(added)
	local existing = plot:FindFirstChild("Factory")
	if existing then
		added(existing)
	end
end
