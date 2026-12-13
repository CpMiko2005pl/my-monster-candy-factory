--!strict
local player = game:GetService("Players").LocalPlayer
local layout = require(script.Parent.Layout)
local Language = require(script.Parent.Parent.Language)
local hex = Color3.fromHex
local navy, cream, gold, mint, pink = hex("2A2350"), hex("FFF1DC"), hex("FFCA44"), hex("5FE3B4"), hex("FF6FB5")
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
	b.Parent = gui
	-- 0 = ready to serve, 1 = waiting for the server, 2 = served, 3 = missed
	local state = 0
	local function render()
		local text = if state == 1
			then "…\n" .. Language.t("f_" .. flavor) .. "\n"
			elseif state == 2 then "✓  " .. Language.t("delicious")
			elseif state == 3 then "×  " .. Language.t("missed")
			else "★  " .. Language.t("serve") .. "  ★\n" .. Language.t("f_" .. flavor) .. "\n"
		b.Text = text
		b.Font = Language.font(text)
	end
	render()
	local languageChanged = Language.changed:Connect(render)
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
			languageChanged:Disconnect()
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
			local x, y, showBody = layout(size.X, size.Y, point.X, top.Y, point.Y)
			b.Position = UDim2.fromOffset(x, y)
			body.Position = UDim2.fromOffset(point.X, point.Y)
			body.Visible = showBody
			bar.Size = UDim2.fromScale(math.clamp(left, 0, 1), 1)
			local wanted = if result == nil then (if pending then 1 else 0) elseif result then 2 else 3
			if wanted ~= state then
				state = wanted
				render()
			end
			if result ~= nil then
				stroke.Color = if result then mint else pink
				track.Visible = false
				body.Visible = false
			end
		end,
	}
end
