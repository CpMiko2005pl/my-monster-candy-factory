--!strict
local client = script.Parent.Parent
local Fx = require(client.Fx)
local Tween = game:GetService("TweenService")
local Run = game:GetService("RunService")
local A = require(client.Ui.Art)
local Language = require(client.Language)
local shared = game:GetService("ReplicatedStorage").Shared
local short = require(shared.Format)
local C = require(shared.Stars.Config)
local mouth = Vector3.new(0, 20, -10)

local function label(parent: Instance, value: string, w: number, h: number)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.one / 2
	l.Size = UDim2.fromOffset(w, h)
	l.TextScaled = true
	l.Text = value
	l.AutoLocalize = false
	l.Font = Language.font(value)
	l.TextColor3 = A.gold
	l.TextStrokeColor3 = A.ink
	l.TextStrokeTransparency = 0
	l.Parent = parent
	return l
end

return function(hud: ScreenGui, toggle: TextButton, t: (string) -> string)
	local panel = A.box(hud, "SugarStars", 0, 0, 0, 0, A.ink, 18)
	panel.Visible = false
	panel.AnchorPoint = Vector2.one / 2
	panel.Position = UDim2.fromScale(0.5, 0.58)
	A.stroke(panel, A.gold, 3)
	local title = label(panel, "", 0, 0)
	title.Size = UDim2.new(1, -20, 0.52, 0)
	title.Position = UDim2.fromScale(0.5, 0.31)
	local hint = label(panel, "", 0, 0)
	hint.TextColor3 = A.cream
	hint.Size = UDim2.new(1, -20, 0.33, 0)
	hint.Position = UDim2.fromScale(0.5, 0.74)
	local function welcome()
		local w = math.min(490, hud.AbsoluteSize.X * 0.62)
		panel.Size = UDim2.fromOffset(w, if hud.AbsoluteSize.Y < 460 then 66 else 90)
		title.Text = t("sugar")
		hint.Text = t("spend")
		title.Font = Language.font(title.Text)
		hint.Font = Language.font(hint.Text)
		panel.Visible = true
		task.delay(5, function()
			panel.Visible = false
		end)
	end

	local function fly(amount: number, feed: boolean)
		local count = math.min(amount, C.rewards.feed)
		local size = hud.AbsoluteSize
		local origin = size * 0.5
		local camera = workspace.CurrentCamera
		if feed and camera then
			local p = camera:WorldToViewportPoint(mouth)
			if p.Z > 0 then
				local xy = Vector2.new(p.X, p.Y) - hud.AbsolutePosition
				origin = Vector2.new(
					math.clamp(xy.X, 24, math.max(24, size.X - 24)),
					math.clamp(xy.Y, 24, math.max(24, size.Y - 24))
				)
			end
		end
		local gain = label(hud, "+" .. short(amount) .. " ⭐", 114, 40)
		gain.Position = UDim2.fromOffset(origin.X, origin.Y + 32)
		local stars: { TextLabel } = {}
		for i = 1, count do
			local star = label(hud, "⭐", 36, 36)
			star.Visible = false
			stars[i] = star
		end
		local elapsed = 0
		local connection: RBXScriptConnection
		connection = Run.PreRender:Connect(function(dt)
			elapsed += dt
			if not hud.Parent then
				connection:Disconnect()
				return
			end
			local target = toggle.AbsolutePosition + toggle.AbsoluteSize / 2 - hud.AbsolutePosition
			for i, star in stars do
				local k = (elapsed - (i - 1) * 0.19) / 0.88
				if k >= 1 then
					star:Destroy()
					stars[i] = nil
					Fx.tap(1 + i * 0.14, 0.9)
					local scale = toggle:FindFirstChild("RevealPop") or Instance.new("UIScale")
					scale.Name = "RevealPop"
					scale.Parent = toggle
					if scale:IsA("UIScale") then
						scale.Scale = 1.13
						Tween:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
					end
				elseif k >= 0 then
					local arc = math.sin(k * math.pi)
					local pos = origin:Lerp(target, k)
						+ Vector2.new((i - (count + 1) / 2) * 22, -math.min(94, origin.Y * 0.65)) * arc
					star.Position = UDim2.fromOffset(pos.X, pos.Y)
					star.Rotation = arc * (i % 2 * 2 - 1) * 28
					star.Visible = true
				end
			end
			if elapsed > math.max(1.25, 0.88 + (count - 1) * 0.19) then
				connection:Disconnect()
				gain:Destroy()
			end
		end)
	end
	return {
		fly = fly,
		welcome = welcome,
		hide = function()
			panel.Visible = false
		end,
	}
end
