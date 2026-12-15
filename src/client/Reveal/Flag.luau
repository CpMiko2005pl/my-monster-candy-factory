--!strict
-- A button that has just appeared: it pops out with a bounce and carries a "New!" tag until it is used.
local Tween = game:GetService("TweenService")
local client = script.Parent.Parent
local A = require(client.Ui.Art)
local Language = require(client.Language)
local Text = require(script.Parent.Text)

local Flag = {}

-- The pop-out alone, for a button that is shown without a tag.
function Flag.pop(button: GuiObject)
	local scale = button:FindFirstChild("RevealPop") :: UIScale?
	if not scale then
		local made = Instance.new("UIScale")
		made.Name = "RevealPop"
		made.Parent = button
		scale = made
	end
	local s = scale :: UIScale
	s.Scale = 0.2
	Tween:Create(s, TweenInfo.new(0.62, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Adds the tag and the pop (no pop when quiet, for a button that is rebuilt). The tag sits on the top edge, or on the
-- bottom edge for the launchers that have the menu or the wallet above them. Returns a function that removes the tag; pressing the button does it as well.
function Flag.mark(button: GuiButton, quiet: boolean?, below: boolean?): () -> ()
	if not quiet then
		Flag.pop(button)
	end
	local old = button:FindFirstChild("RevealTag")
	if old then
		old:Destroy()
	end
	local tag = A.box(button, "RevealTag", 0, 0, 0, 0, A.pink, 9)
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.fromScale(0.5, if below then 1 else 0)
	tag.Size = UDim2.new(1, 2, 0, 17)
	tag.ZIndex = 20
	A.stroke(tag, A.ink, 2)
	local text = Instance.new("TextLabel")
	text.Name = "Caption"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.BuilderSansBold
	text.TextColor3 = A.white
	text.TextScaled = true
	text.ZIndex = 21
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 13
	limit.MinTextSize = 8
	limit.Parent = text
	text.Parent = tag
	local function words()
		text.Text = Text.get(Language.get(), "newTag")
	end
	words()
	local language = Language.changed:Connect(words)
	-- a slow pulse, well under three beats a second
	local pulse = Instance.new("UIScale")
	pulse.Parent = tag
	local loop = Tween:Create(
		pulse,
		TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.1 }
	)
	loop:Play()
	local done = false
	local press: RBXScriptConnection? = nil
	local function clear()
		if done then
			return
		end
		done = true
		loop:Cancel()
		language:Disconnect()
		if press then
			press:Disconnect()
		end
		tag:Destroy()
	end
	press = button.Activated:Connect(clear)
	button.Destroying:Connect(clear)
	return clear
end

return Flag
