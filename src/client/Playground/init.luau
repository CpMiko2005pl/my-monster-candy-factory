--!strict
-- Client side of the playground: moves the local player, plays effects, shows the record.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local colors = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("WorldConfig")).color
local fx = script.Parent:WaitForChild("Fx")
local Audio = require(fx:WaitForChild("Audio"))
local Effects = require(fx:WaitForChild("Effects"))
local Ride = require(script:WaitForChild("Ride"))
local Show = require(script:WaitForChild("Show"))

local Playground = {}
local palette = { colors.pink, colors.mint, colors.gold, colors.purple, colors.cream }
local connections: { RBXScriptConnection } = {}
local running = false

-- Sound layers: name, volume, speed. Sounds come from SoundCatalog and follow the player's volume setting.
local sounds: { [string]: { { any } } } = {
	fuse = { { "tick", 1, 0.8 } },
	cannon = { { "whoosh", 1, 0.8 }, { "pop", 1, 0.6 } },
	lift = { { "pop", 0.9, 0.9 } },
	land = { { "pop", 1, 0.7 }, { "stinger", 0.7, 1.1 } },
	deck = { { "tick", 0.8, 1.2 } },
	slide = { { "whoosh", 0.8, 1.1 } },
	slideEnd = { { "pop", 0.8, 1.2 } },
	start = { { "click", 1, 1.2 } },
	fall = { { "sweep", 0.7, 0.8 } },
	finish = { { "stinger", 1, 1 } },
	record = { { "stinger", 1, 1 }, { "hello", 1, 1 } },
}
local confetti: { [string]: { number } } = {
	cannon = { 14, 22 },
	land = { 22, 24 },
	slideEnd = { 10, 18 },
	finish = { 26, 26 },
	record = { 60, 34 },
}

local function play(event: string, position: Vector3, value: number)
	if event == "bounce" then
		Audio.play("pop", 0.9, 0.75 + 0.2 * value)
		if value == 3 then
			Effects.confetti(position + Vector3.yAxis * 2, 10, 20, palette)
		end
		return
	end
	local layers = sounds[event]
	if layers then
		for _, layer in layers do
			Audio.play(layer[1], layer[2], layer[3])
		end
	end
	local burst = confetti[event]
	if burst then
		Effects.confetti(position + Vector3.yAxis * 3, burst[1], burst[2], palette)
	end
end

local function referee(me: Player)
	local started, best = me:GetAttribute("TrackStart"), me:GetAttribute("TrackBest")
	table.insert(
		connections,
		me:GetAttributeChangedSignal("TrackStart"):Connect(function()
			local now = me:GetAttribute("TrackStart")
			if now then
				play("start", Vector3.zero, 1)
			elseif started and not me:GetAttribute("TrackLast") then
				play("fall", Vector3.zero, 1)
			end
			started = now
			Show.refresh()
		end)
	)
	table.insert(
		connections,
		me:GetAttributeChangedSignal("TrackBest"):Connect(function()
			Show.refresh()
		end)
	)
	table.insert(
		connections,
		me:GetAttributeChangedSignal("TrackLast"):Connect(function()
			local last, top = me:GetAttribute("TrackLast"), me:GetAttribute("TrackBest")
			if type(last) == "number" then
				local record = last == top and top ~= best
				best = top
				play(if record then "record" else "finish", Effects.playerPoint(), 1)
				Show.result(last, record)
			end
			Show.refresh()
		end)
	)
end

-- Call once. Waits for the model built by the server, so it never blocks the caller.
function Playground.start()
	if running then
		return
	end
	running = true
	task.spawn(function()
		local model = workspace:WaitForChild("Playground")
		if not running then
			return
		end
		Show.start(model)
		Ride.init(play)
		referee(Players.LocalPlayer)
		table.insert(connections, RunService.PreSimulation:Connect(Ride.step))
		table.insert(connections, RunService.PreRender:Connect(Show.step))
		table.insert(connections, Players.PlayerRemoving:Connect(Show.forget))
	end)
end

-- "en" or "pl", the same ids as the interface.
function Playground.setLanguage(id: string)
	Show.language(id)
end

-- "cannon", "lift", "slide" or nil: for modules that also move the character.
function Playground.riding(): string?
	return Ride.current()
end

function Playground.destroy()
	running = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	Ride.reset()
	Show.destroy()
end

return Playground
