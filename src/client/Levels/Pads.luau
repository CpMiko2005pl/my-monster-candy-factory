--!strict
local client = script.Parent.Parent
local player = game:GetService("Players").LocalPlayer
local settings = require(game:GetService("ReplicatedStorage").Shared.Settings)
local A = require(client.Ui.Art)
local W = require(script.Parent.Widgets)
local Layout = require(script.Parent.Layout)
local Reveal = require(client.Reveal.Logic)
local t = require(client.Language).t
local short = require(game:GetService("ReplicatedStorage").Shared.Format)
local offset = UDim2.fromOffset
local function label(screen: ScreenGui)
	local frame = A.box(screen, "Offer", 0, 0, 0, 0, A.ink, 12)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	A.stroke(frame, A.cream, 2)
	local name = W.text(frame, 17)
	name.TextColor3 = A.cream
	name.Size = UDim2.new(1, -8, 0.52, -2)
	name.Position = offset(4, 2)
	local price = W.text(frame, 19)
	price.Position = UDim2.fromScale(0, 0.52)
	price.Size = UDim2.fromScale(1, 0.45)
	local line = A.box(screen, "Stem", 0, 0, 2, 0, A.cream, 2)
	line.ZIndex = 0
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	return { frame = frame, name = name, price = price, line = line }
end
return function(gui: PlayerGui, m: Model, c: any, scope: any)
	local screen = Instance.new("ScreenGui")
	screen.ResetOnSpawn = false
	screen.AutoLocalize = false
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Name = "LevelOffers"
	screen.Parent = gui
	local labels = {}
	local original: BillboardGui? = nil
	scope.add(function()
		if original then
			original.Enabled = true
		end
		screen:Destroy()
	end)
	return function(camera: Camera, used: any, coins: number, hidden: boolean)
		local main = m:FindFirstChild("Pad")
		local multi = m:FindFirstChild("PadA1") ~= nil
		if not original or not original.Parent then
			local guide = workspace:FindFirstChild("GuidePad")
			original = if guide then guide:FindFirstChildWhichIsA("BillboardGui", true) else nil
		end
		if original then
			original.Enabled = not multi
		end
		screen.Enabled = multi and not hidden
		if not screen.Enabled then
			return
		end
		local view = camera.ViewportSize
		local small = view.Y < 550 or view.X < 800
		local w, h = if small then 100 else 158, if small then 36 else 54
		for k = 0, c.levels.ahead do
			local part = if k == 0 then main else m:FindFirstChild("PadA" .. k)
			local ui = labels[k]
			if ui then
				ui.frame.Visible = false
				ui.line.Visible = false
			end
			if not part or not part:IsA("BasePart") then
				continue
			end
			local item = c.purchases[(m:GetAttribute("Count") or 0) + 1]
			local id = if k == 0 then item and item.id else part:GetAttribute("Item")
			local price = (if k == 0 then m else part):GetAttribute("Price")
			if not id or not price or (part.Position - camera.CFrame.Position).Magnitude > 58 then
				continue
			end
			-- a pad ahead keeps its price to itself until it is within a minute of income
			if not Reveal.padVisible(k, price, coins, player:GetAttribute("Income") or 0) then
				continue
			end
			local point = camera:WorldToViewportPoint(part.Position)
			if point.Z <= 0 or point.X < 0 or point.X > view.X or view.X < w + 10 or view.Y < h + 10 then
				continue
			end
			local top = camera:WorldToViewportPoint(part.Position + Vector3.new(0, if k == 0 then 6 else 3.2, 0))
			local margin = 4
			local r = {
				x = math.clamp(point.X, w / 2 + margin, view.X - w / 2 - margin),
				y = math.clamp(
					top.Y - h / 2,
					math.min(view.Y - h / 2 - 4, if small then 152 else 156),
					view.Y - h / 2 - 4
				),
				w = w,
				h = h,
			}
			if
				point.Y > view.Y + 12
				or point.Y < 0
				or not Layout.place(used, r, view.Y, view.X, if small then 245 else 200)
			then
				continue
			end
			if not ui then
				ui = label(screen)
				labels[k] = ui
			end
			ui.frame.Visible = true
			ui.frame.Position = offset(r.x, r.y)
			ui.frame.Size = offset(w, h)
			W.set(ui.name, t("p_" .. id))
			W.set(ui.price, if price == 0 then t("free") else "● " .. short(price))
			local color = if coins >= price then A.mint else A.gold
			ui.price.TextColor3 = color
			ui.frame.UIStroke.Color = color
			local d = Vector2.new(point.X - r.x, point.Y - r.y)
			local root = player.Character and player.Character.PrimaryPart
			ui.line.Visible = root ~= nil and (root.Position - part.Position).Magnitude > settings.padRadius + 4
			ui.line.Size = offset(d.Magnitude, 2)
			ui.line.Rotation = math.deg(math.atan2(d.Y, d.X))
			ui.line.Position = offset(r.x + d.X / 2, r.y + d.Y / 2)
			ui.line.BackgroundColor3 = color
		end
	end
end
