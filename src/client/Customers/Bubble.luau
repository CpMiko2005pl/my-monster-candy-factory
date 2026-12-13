--!strict
local player = game:GetService("Players").LocalPlayer
local polish = game:GetService("LocalizationService").RobloxLocaleId:sub(1, 2) == "pl"
local hex = Color3.fromHex
local navy, cream, gold, mint, pink = hex("2A2350"), hex("FFF1DC"), hex("FFCA44"), hex("5FE3B4"), hex("FF6FB5")
local names = {
	strawberry = { "Strawberry", "Truskawka" },
	lime = { "Sour lime", "Limonka" },
	chili = { "Chili", "Chili" },
	fizzy = { "Soda", "Napój" },
	mint = { "Ice mint", "Mięta" },
	jelly = { "Jelly", "Galaretka" },
	thunder = { "Thunder", "Grom" },
	galaxy = { "Galaxy", "Galaktyka" },
}
local function round(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

return function(pos: Vector3, flavor: string, color: Color3, click: () -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "Gourmet"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	local body = Instance.new("TextButton")
	body.Name = "Monster"
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Size = UDim2.fromOffset(68, 68)
	body.Text = ""
	body.BackgroundTransparency = 1
	body.Parent = gui
	local b = Instance.new("TextButton")
	b.Name = "Serve"
	b.Size = UDim2.fromOffset(154, 64)
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.BackgroundColor3 = navy
	b.TextColor3 = cream
	b.TextSize = 17
	b.Font = Enum.Font.FredokaOne
	local label = names[flavor][if polish then 2 else 1]
	b.Text = (if polish then "★  PODAJ  ★" else "★  SERVE  ★") .. "\n" .. label .. "\n"
	b.Parent = gui
	round(b, 16)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = gold
	stroke.Thickness = 3
	stroke.Parent = b
	local track = Instance.new("Frame")
	track.BorderSizePixel = 0
	track.BackgroundColor3 = hex("51477F")
	track.Position = UDim2.fromOffset(13, 50)
	track.Size = UDim2.fromOffset(128, 7)
	track.Parent = b
	round(track, 5)
	local bar = track:Clone()
	bar.Position = UDim2.fromScale(0, 0)
	bar.BackgroundColor3 = color
	bar.Parent = track
	b.Activated:Connect(click)
	body.Activated:Connect(click)
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	return {
		destroy = function()
			gui:Destroy()
		end,
		update = function(left: number, pending: boolean, result: boolean?)
			local camera = workspace.CurrentCamera
			if not camera then
				gui.Enabled = false
				return
			end
			local point, visible = camera:WorldToScreenPoint(pos + Vector3.yAxis * 2)
			local size = gui.AbsoluteSize
			gui.Enabled = visible and point.Z < 85
			if not gui.Enabled then
				return
			end
			local top = camera:WorldToScreenPoint(pos + Vector3.yAxis * 5)
			local y = math.clamp(top.Y, 70, math.max(70, size.Y - 115))
			b.Position = UDim2.fromOffset(math.clamp(point.X, 82, math.max(82, size.X - 82)), y)
			body.Position = UDim2.fromOffset(point.X, point.Y)
			body.Visible = point.Y < size.Y - 110 or math.abs(point.X - size.X / 2) < size.X * 0.25
			bar.Size = UDim2.fromScale(math.clamp(left, 0, 1), 1)
			if result ~= nil then
				b.Text = if result
					then (if polish then "✓  Pyszne!" else "✓  Delicious!")
					else (if polish then "×  Nie podano" else "×  Missed")
				stroke.Color = if result then mint else pink
				track.Visible = false
				body.Visible = false
			elseif pending then
				b.Text = "…\n" .. label .. "\n"
			end
		end,
	}
end
