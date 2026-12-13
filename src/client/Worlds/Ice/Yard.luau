--!strict
-- Draws what one plot has outside its factory: the rolling ball, the snowman in progress and the last three finished ones.
-- Server attributes read here: plot.Owner, plot.Snowmen, plot.Balls, player.Snowball (0 to 1).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").Shared.Worlds.Ice
local Kit = require(shared.Kit)
local Snow = require(shared.Snow)
local Snowmen = require(shared.Snowmen)
local world = require(shared.World) :: any
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SPOT = CF(-25.5, 0.1, 27.5) * A(0, 0.7, 0)
local PARADE = {
	CF(24.5, 0.1, 29) * A(0, -0.5, 0),
	CF(25, 0.1, 39) * A(0, -0.8, 0),
	CF(-25.5, 0.1, 38) * A(0, 0.8, 0),
}
local EAT = 0.45
local Yard = {}

-- burst: called with a world position when the oven has eaten a ball, for sound and particles of Fx.
function Yard.attach(plot: Model, burst: ((Vector3) -> ())?): () -> ()
	local pivot = plot:GetPivot()
	local folder = Instance.new("Folder")
	folder.Name = "IceYard"
	folder.Parent = plot
	local connections: { RBXScriptConnection } = {}

	local function rebuild()
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				child:Destroy()
			end
		end
		local men = plot:GetAttribute("Snowmen") :: number? or 0
		local function model(name: string): Model
			local m = Instance.new("Model")
			m.Name = name
			m.Parent = folder
			return m
		end
		for i = 0, math.min(men, #PARADE) - 1 do
			local man = world.snowmen[men - i]
			-- The slot depends on the number, so old snowmen stay where they were.
			Snowmen.build(model("Snowman"), pivot * PARADE[(men - i - 1) % #PARADE + 1], man.id)
		end
		local nextMan = world.snowmen[men + 1]
		if nextMan and plot:GetAttribute("Owner") then
			local balls = plot:GetAttribute("Balls") :: number? or 0
			Snowmen.unfinished(model("Unfinished"), pivot * SPOT, balls / nextMan.balls)
		end
	end
	for _, name in { "Snowmen", "Balls", "Owner" } do
		table.insert(connections, plot:GetAttributeChangedSignal(name):Connect(rebuild))
	end
	rebuild()

	local pen = Kit.pen(folder, pivot)
	local ball = Kit.shadow(pen.ball("Ball", V(0, -20, 0), 1, Kit.color.snow))
	local patch = pen.ball("Patch", V(0, -20, 0), 1, Kit.color.shade)
	local oven = pivot * V(world.snow.oven.x, 3, world.snow.oven.z + 2.5)
	local spin, last, eaten = CFrame.identity, nil :: Vector3?, nil :: { from: Vector3, size: number, t: number }?
	local shownSize, place = 0, pivot.Position

	local function draw(position: Vector3, diameter: number)
		ball.Size = V(diameter, diameter, diameter)
		ball.CFrame = CF(position) * spin
		-- A darker dent is what makes the rolling visible.
		patch.Size = ball.Size * 0.5
		patch.CFrame = ball.CFrame * CF(0, 0, diameter * 0.285)
	end

	local away = CF(0, -60, 0)
	table.insert(
		connections,
		RunService.PreRender:Connect(function(dt)
			local owner = plot:GetAttribute("Owner") :: number?
			local player = if owner then Players:GetPlayerByUserId(owner) else nil
			local size = if player then player:GetAttribute("Snowball") :: number? or 0 else 0
			local root = player
				and player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if eaten then
				eaten.t += dt
				local k = math.min(eaten.t / EAT, 1)
				draw(eaten.from:Lerp(oven, k) + V(0, math.sin(k * math.pi) * 3, 0), eaten.size * (1 - 0.6 * k))
				if k == 1 then
					eaten = nil
					if burst then
						burst(oven)
					end
				end
				return
			end
			if size <= 0 or not root then
				if shownSize >= world.snow.smallest and root and (root.Position - oven).Magnitude < 16 then
					eaten = { from = place, size = Snow.diameter(shownSize), t = 0 }
				elseif shownSize > 0 then
					ball.CFrame, patch.CFrame = away, away
				end
				shownSize, last = 0, nil
				return
			end
			shownSize += (size - shownSize) * math.min(1, dt * 8)
			local d = Snow.diameter(shownSize)
			local look = root.CFrame.LookVector * V(1, 0, 1)
			look = if look.Magnitude > 0.1 then look.Unit else V(0, 0, 1)
			local ahead = root.Position + look * (d / 2 + 1.4)
			place = V(ahead.X, pivot.Y + 0.35 + d / 2, ahead.Z)
			if last then
				local moved = (place - last) * V(1, 0, 1)
				if moved.Magnitude > 0.005 then
					local axis = V(0, 1, 0):Cross(moved.Unit)
					spin = CFrame.fromAxisAngle(axis, moved.Magnitude / (d / 2)) * spin
				end
			end
			last = place
			draw(place, d)
		end)
	)

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		folder:Destroy()
	end
end

return Yard
