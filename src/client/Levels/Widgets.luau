--!strict
local client = script.Parent.Parent
local A = require(client.Ui.Art)
local Language = require(client.Language)
local Fx = require(client.Fx)
local short = require(game:GetService("ReplicatedStorage").Shared.Format)
local W = {}
W.grey = Color3.fromHex("B7B6CB")
function W.text(parent: Instance, size: number, left: boolean?)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextColor3 = A.ink
	t.Text = ""
	t.TextScaled = true
	if left then
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = t
	t.Parent = parent
	return t
end
function W.set(t: TextLabel, value: string)
	if t.Text ~= value then
		t.Text = value
		t.Font = Language.font(value)
	end
end
function W.button(parent: Instance, name: string, color: Color3, size: number, activate: () -> (), hold: boolean?)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.BackgroundColor3 = color
	b.Size = UDim2.fromOffset(48, 48)
	b.BorderSizePixel = 0
	A.round(b, 13)
	A.stroke(b, A.ink, 2)
	A.paint(b)
	local caption = W.text(b, size)
	caption.Position = UDim2.fromOffset(4, 2)
	caption.Size = UDim2.new(1, -8, 1, -4)
	b.Parent = parent
	local layer = b:FindFirstAncestorWhichIsA("ScreenGui")
	local repeated = false
	if hold then
		b.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
				return
			end
			repeated = false
			local start = input.Position
			local gap = 0.5 -- slow at first, then quicker and quicker down to the server pace
			task.wait(0.39)
			while
				b:IsDescendantOf(game)
				and input.UserInputState ~= Enum.UserInputState.End
				and input.UserInputState ~= Enum.UserInputState.Cancel
				and (input.Position - start).Magnitude < 14
			do
				if
					not b.Interactable
					or (layer and not layer.Enabled)
					or (parent:IsA("GuiObject") and not parent.Visible)
				then
					break
				end
				repeated = true
				activate()
				task.wait(gap)
				gap = math.max(0.16, gap * 0.8)
			end
		end)
	end
	b.Activated:Connect(function()
		if not repeated then
			if not hold then
				Fx.click()
			end
			activate()
		end
		repeated = false
	end)
	return b, caption
end
function W.price(row: any)
	return "+" .. row.n .. "  •  " .. short(row.price)
end
function W.bar(parent: Instance)
	local track = A.box(parent, "Track", 0, 0, 0, 6, A.dark, 5)
	local fill = A.box(track, "Progress", 0, 0, 0, 6, A.gold, 5)
	return track, fill
end
return W
