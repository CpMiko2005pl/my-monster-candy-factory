--!strict
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").Shared
local C = require(shared.Surprises.Config)
local position = require(shared.Surprises.Path)
local format = require(shared.Format)
local client = script.Parent
local Quality = require(client.Quality)
local Fx = require(client.Fx)
local Juice = require(client.Juice)
local Language = require(client.Language)
local Art = require(script.Art)
local text = require(script.Text)
local gold = Color3.fromHex("FFCF45")
local mint = Color3.fromHex("5FE3B4")
local V = Vector3.new

local function marker()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SurpriseGuide"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundColor3 = Color3.fromHex("2A2350")
	label.BackgroundTransparency = 0.08
	label.TextColor3 = Color3.fromHex("FFF1DC")
	label.Visible = false
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = mint
	stroke.Thickness = 2
	stroke.Parent = label
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui, label
end

local function guide(gui: ScreenGui, label: TextLabel, camera: Camera, target: Vector3, title: string)
	local view = gui.AbsoluteSize
	local small = view.Y < 500
	local p, on = camera:WorldToScreenPoint(target)
	local x, y = p.X - gui.AbsolutePosition.X, p.Y - gui.AbsolutePosition.Y - 19
	local width = if small then 172 else 202
	if not on then
		local right = camera.CFrame:PointToObjectSpace(target).X > 0
		x = if right then view.X else 0
		y = view.Y * 0.41
		title = if right then title .. "  >" else "<  " .. title
	end
	if label.Text ~= title then
		label.Text = title
		label.Font = Language.font(title)
	end
	label.TextSize = if small then 13 else 17
	label.Size = UDim2.fromOffset(width, if small then 25 else 33)
	-- Keep the phone guide above both the shop row and the jumping character.
	if small then
		x = math.clamp(x, view.X * 0.46, view.X * 0.68)
		y = 30
	end
	local margin = width / 2 + 8
	label.Position = UDim2.fromOffset(
		math.clamp(x, margin, math.max(margin, view.X - margin)),
		math.clamp(y, 30, math.max(30, view.Y * 0.69))
	)
	label.Visible = true
end

return function(net: any)
	local gui, label = marker()
	local active: any = nil
	local effects = true
	local pool: { Model } = {}
	local spray: any = nil
	local function clear()
		if active then
			active.model:Destroy()
		end
		active = nil
		label.Visible = false
	end
	net.on("Snapshot", function(data: any)
		if data.settings then
			effects = data.settings.effects ~= false
		end
	end)
	net.on("Surprise", function(kind: string, id: number, d: any)
		local now = workspace:GetServerTimeNow()
		if d.phase == "start" then
			clear()
			local model, height = Art.build(kind)
			model:PivotTo(CFrame.new(position(kind, d, now)))
			active = { kind = kind, id = id, d = d, model = model, height = height, last = 0, nextHit = 0, impact = 0 }
			Fx.surprise(kind, "start")
			Juice.banner(text(kind))
			return
		end
		local a = active
		if not a or a.id ~= id then
			return
		end
		local pos = position(kind, d, now)
		if d.phase == "hit" then
			a.d.hits = d.hits
			a.impact = now
			Fx.surprise(kind, "hit")
			Juice.number(pos + V(0, 2, 0), tostring(d.hits), mint)
		elseif d.phase == "burst" then
			label.Visible = false
			Fx.surprise(kind, "burst")
			if d.coins > 0 then
				Fx.collect(pos, 2)
				Juice.number(pos, "+" .. format(d.coins), gold)
			end
			if kind == "Pinata" then
				local count = if effects then Quality.guests(14) else 3
				for i = 1, count do
					if not pool[i] then
						pool[i] = Art.sweet(i)
					end
					pool[i]:PivotTo(CFrame.new(pos))
					pool[i].Parent = workspace
				end
				spray = { start = now, origin = pos, count = count }
				Juice.shake(0.35)
			end
			if kind == "Gourmet" then
				a.escape = now
				a.from = pos
			else
				clear()
			end
		else
			clear()
		end
	end)
	local connection = run.Heartbeat:Connect(function()
		if not active and not spray then
			return
		end
		local now = workspace:GetServerTimeNow()
		if spray then
			local u = (now - spray.start) / 1.35
			for i = 1, spray.count do
				local angle = i * 2.4
				local dist = (6 + i % 5) * u
				local p = spray.origin
					+ V(math.cos(angle) * dist, (26 + i % 4 * 5) * u * (1 - u) - 2.5 * u, math.sin(angle) * dist)
				pool[i]:PivotTo(CFrame.new(p) * CFrame.Angles(i + u * 7, angle, u * 10))
				if u >= 1 then
					pool[i].Parent = nil
				end
			end
			if u >= 1 then
				spray = nil
			end
		end
		local a = active
		local camera = workspace.CurrentCamera
		if not a or not camera then
			return
		end
		local d, kind = a.d, a.kind
		if a.escape then
			local u = now - a.escape
			if u > 1.1 then
				clear()
				return
			end
			local p = a.from + d.origin:VectorToWorldSpace(V(24 * u * d.side, math.abs(math.sin(u * 9)) * 5, 6 * u))
			a.model:PivotTo(CFrame.new(p) * CFrame.Angles(0, u * 12, u * 6))
			return
		end
		if now >= d.finish then
			clear()
			return
		end
		local pos = position(kind, d, now)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local dist = if root and root:IsA("BasePart") then (root.Position - pos).Magnitude else math.huge
		local t = now - d.start
		local ready = t >= (if kind == "Meteor" then C.fall else 0)
		local radius = if kind == "Pinata" then C.partyRadius else C.radius
		if ready and now >= a.nextHit and dist <= radius - C.reach then
			a.nextHit = now + C.repeatHit
			net.send("Catch", a.id)
		end
		local interval = Quality.interval(camera, pos, a.height)
		if now - a.last < (interval or 0.12) then
			return
		end
		a.last = now
		local suffix = if t < 0
			then "  " .. math.ceil(-t) .. "s"
			elseif kind == "Meteor" or kind == "Pinata" then "  ×" .. d.hits
			else ""
		guide(gui, label, camera, pos + V(0, a.height, 0), text(kind) .. suffix)
		if not interval then
			return
		end
		local delta = camera.CFrame.Position - pos
		local yaw = math.atan2(-delta.X, -delta.Z)
		local bounce = math.max(0, 1 - (now - a.impact) * 3)
		local tilt = 0.07 * math.sin(3 * t) + bounce * 0.37 * math.sin((now - a.impact) * 22)
		if kind == "Gourmet" then
			yaw += 0.6 * d.side * math.sin(t * 0.56)
			tilt += 0.16 * math.cos(7 * t)
		elseif kind == "Meteor" then
			tilt += if ready then 0.12 * t else 5 * (t - C.fall)
		elseif kind == "Pinata" then
			pos += V(0, 0.35 + 0.35 * math.sin(t * 3), 0)
		end
		a.model:PivotTo(CFrame.new(pos + V(0, bounce, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, tilt))
	end)
	return function()
		connection:Disconnect()
		clear()
		gui:Destroy()
		for _, m in pool do
			m:Destroy()
		end
	end
end
