--!strict
-- Fun between the plots and the Glutton. The server builds it and referees the marshmallow run.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local config = require(game:GetService("ReplicatedStorage").Shared.PlaygroundConfig)
local Build = require(script.Build)
local Track = require(script.Track)

local Playground = {}
local tracks: { [Player]: Track.Track } = {}
local connections: { RBXScriptConnection } = {}
local RATE = 1 / 20

local function track(player: Player): Track.Track
	local t = tracks[player]
	if not t then
		t = Track.new()
		tracks[player] = t
	end
	return t
end

local function toStart(character: Model, root: BasePart)
	local c = config.track
	local x, z = config.around(c.yard, c.start.phi, c.start.radius)
	local tx, tz = config.around(c.yard, c.steps[1].phi, c.steps[1].radius)
	local y = c.start.top + 3.5
	character:PivotTo(CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(tx, y, tz)))
	root.AssemblyLinearVelocity = Vector3.zero
end

local function watch(player: Player, now: number, onBest: ((Player, number) -> ())?)
	local t = track(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local u, feet, r = 1e6, 0, 0
	if root and humanoid and humanoid.Health > 0 then
		u, r = config.yardOf(config.track.yard, root.Position.X, root.Position.Z)
		local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
		feet = root.Position.Y - root.Size.Y / 2 - legs
	end
	local best = t.best
	local event = Track.update(t, config, u, feet, r, now)
	if not event then
		return
	end
	if event == "start" then
		player:SetAttribute("TrackLast", nil)
	elseif event == "finish" then
		player:SetAttribute("TrackBest", t.best)
		player:SetAttribute("TrackLast", t.last)
		if onBest and t.best ~= best then
			task.spawn(onBest, player, t.best :: number)
		end
	elseif event == "fall" and character and root then
		toStart(character, root)
	end
	player:SetAttribute("TrackStart", t.started)
end

-- Call once after World.build(). onBest(player, seconds) fires on a new record, so it can be saved.
function Playground.start(onBest: ((Player, number) -> ())?): Model
	local old = workspace:FindFirstChild("Playground")
	if old then
		return old :: Model
	end
	local model = Build()
	local wait = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			wait += dt
			if wait < RATE then
				return
			end
			wait = 0
			local now = workspace:GetServerTimeNow()
			for _, player in Players:GetPlayers() do
				watch(player, now, onBest)
			end
		end)
	)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			tracks[player] = nil
		end)
	)
	return model
end

-- Puts back a record loaded from the save.
function Playground.restore(player: Player, seconds: any)
	if type(seconds) == "number" and seconds >= config.track.minRun and seconds <= config.track.maxRun then
		local t = track(player)
		t.best = math.min(t.best or math.huge, seconds)
		player:SetAttribute("TrackBest", t.best)
	end
end

function Playground.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(tracks)
	local model = workspace:FindFirstChild("Playground")
	if model then
		model:Destroy()
	end
end

return Playground
