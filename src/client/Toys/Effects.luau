--!strict
-- Feedback of the toys through the shared pools and sounds of Fx and Juice (no new assets, no flashes).
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Text = require(shared:WaitForChild("Toys"):WaitForChild("Text"))
local Fx = require(script.Parent.Parent.Fx)
local Audio = require(script.Parent.Parent.Fx.Audio)
local Juice = require(script.Parent.Parent.Juice)
local Language = require(script.Parent.Parent.Language)

local Effects = {}
local palette = {
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("FFCA44"),
	Color3.fromHex("965AEB"),
	Color3.fromHex("FFF1DC"),
}
local pink, gold = palette[1], palette[3]

function Effects.text(key: string): string
	return Text.get(Language.get(), key)
end

-- Fx creates the audio players on its first effect (long before a toy unlocks); before that this stays silent.
local function sound(name: string, volume: number, speed: number)
	pcall(Audio.play, name, volume, speed)
end

function Effects.launch(at: Vector3, color: Color3)
	Fx.stage.ring(at, 1.5, 7, 0.45, color)
	sound("whoosh", 0.8, 1.15)
	sound("pop", 0.7, 0.55)
end

function Effects.cheer(at: any, key: string, color: Color3?)
	Juice.number(at, Effects.text(key), color or pink)
end

function Effects.land(at: Vector3, colors: any)
	Fx.stage.confetti(at + Vector3.yAxis, 14, 26, palette, 0.9)
	Fx.stage.ring(at + Vector3.yAxis * 0.3, 1, 6, 0.5, colors.glow)
	sound("pop", 0.8, 1.3)
end

-- A small reward the server pays: candies fly to the wallet and the coins show over the toy.
function Effects.reward(at: Vector3, coins: number)
	Fx.stage.puff(at, 0.6, 3, 0.35, gold)
	sound("coin", 0.6, 1.1)
	Juice.coins(at, 3)
	if coins > 0 then
		Juice.number(at + Vector3.yAxis * 1.5, "+" .. require(shared:WaitForChild("Format"))(coins), gold)
	end
end

function Effects.note(at: Vector3, text: string)
	Juice.number(at, text, palette[5])
end

function Effects.denied(at: Vector3)
	Fx.denied(at)
end

-- One short sound for toys that only play (bell, hug, lever).
function Effects.sound(name: string, volume: number, speed: number)
	sound(name, volume, speed)
end

function Effects.confetti(at: Vector3, count: number)
	Fx.stage.confetti(at, count, 24, palette, 0.8)
end

function Effects.ring(at: Vector3, to: number, color: Color3)
	Fx.stage.ring(at, 1, to, 0.5, color)
end

-- The banner when a toy appears on the player's own plot.
function Effects.announce(kind: string)
	Juice.banner(Effects.text(kind), Color3.fromHex("5FE3B4"))
	sound("hello", 0.6, 1)
end

-- A floating label over a toy for `seconds`: tells a child what to do with it. Returns a remover.
local hideCurrent: (() -> ())? = nil -- one label on the whole screen: the newest replaces the older

function Effects.hint(at: Vector3, key: string, seconds: number): () -> ()
	if hideCurrent then
		hideCurrent()
		hideCurrent = nil
	end
	local player = Players.LocalPlayer
	local gui = player and player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return function() end
	end
	local anchor = Instance.new("Part")
	anchor.Name = "ToyHint"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = at
	anchor.Parent = workspace
	local board = Instance.new("BillboardGui")
	board.Name = "ToyHint"
	board.Adornee = anchor
	board.AlwaysOnTop = false
	-- part studs, part pixels: small, readable up close, never a wall over a phone screen
	board.Size = UDim2.new(3, 70, 0.5, 16)
	board.StudsOffset = Vector3.zero
	board.MaxDistance = 42 -- only close up: from far away two labels would pile onto each other
	board.Parent = gui
	local pill = Instance.new("TextLabel")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromHex("2A2350")
	pill.BackgroundTransparency = 0.1
	pill.TextColor3 = Color3.fromHex("FFF1DC")
	pill.TextScaled = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 18
	cap.MinTextSize = 8
	cap.Parent = pill
	local text = Effects.text(key)
	pill.Text = text
	pill.Font = Language.font(text)
	pill.Parent = board
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.14, 0)
	pad.PaddingBottom = UDim.new(0.14, 0)
	pad.Parent = pill
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("FF6FB5")
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = pill
	local alive = true
	local started = os.clock()
	local function remove()
		if alive then
			alive = false
			board:Destroy()
			anchor:Destroy()
			if hideCurrent == remove then
				hideCurrent = nil
			end
		end
	end
	hideCurrent = remove
	task.spawn(function()
		-- a gentle bob, about once per second (no flashing)
		while alive and os.clock() - started < seconds do
			board.StudsOffset = Vector3.new(0, 0.5 * math.abs(math.sin((os.clock() - started) * 3)), 0)
			task.wait(1 / 20)
		end
		remove()
	end)
	return remove
end

return Effects
