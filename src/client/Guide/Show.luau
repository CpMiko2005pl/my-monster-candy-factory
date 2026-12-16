--!strict
-- After the first machine is bought the camera backs off for a moment so the player sees it, then returns exactly
-- where it was. Moving, jumping or another script taking the camera ends it at once.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TO, HOLD, BACK = 0.6, 2.2, 0.6
local GRACE = 1.8
local STEP = "GuideShowMachine"
local Show = {}
local running = false

local function ease(x: number): number
	return 1 - (1 - x) ^ 3
end

-- The machine itself, without the long belt that belongs to the same model.
local function bounds(machine: Model): { center: Vector3, size: Vector3 }?
	local low, high
	for _, part in machine:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Belt" and part.Name ~= "Rib" and part.Transparency < 1 then
			local p, h = part.Position, part.Size.Magnitude / 2
			local a, b = p - Vector3.one * h, p + Vector3.one * h
			low = if low then Vector3.new(math.min(low.X, a.X), math.min(low.Y, a.Y), math.min(low.Z, a.Z)) else a
			high = if high then Vector3.new(math.max(high.X, b.X), math.max(high.Y, b.Y), math.max(high.Z, b.Z)) else b
		end
	end
	if low and high then
		return { center = (low + high) / 2, size = high - low }
	end
	return nil
end

-- Back off to `far` studs from `center` for a moment, looking at it. `turn` swings the camera around the target
-- (radians, around Y) away from the straight line to where it was, so the player does not stand in front of it.
function Show.at(center: Vector3, far: number, turn: number?): boolean
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if running or not camera or not humanoid or camera.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	local home = camera.CFrame
	local toward = Vector3.new(home.Position.X - center.X, 0, home.Position.Z - center.Z)
	if toward.Magnitude < 1 then
		toward = Vector3.new(0, 0, 1)
	end
	local side = (CFrame.Angles(0, turn or 0, 0) * toward.Unit) * far
	local goal = CFrame.lookAt(center + side + Vector3.new(0, far * 0.35, 0), center)
	local fov = camera.FieldOfView
	running = true
	camera.CameraType = Enum.CameraType.Scriptable
	local age, leave, from = 0, -1, home
	local function finish()
		RunService:UnbindFromRenderStep(STEP)
		camera.CFrame = home
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = fov
		running = false
	end
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			RunService:UnbindFromRenderStep(STEP)
			running = false
			return
		end
		age += math.min(dt, 0.1)
		-- the purchase happens while the player is still walking onto the pad, so moving only counts once the machine
		-- has been on screen for a moment
		if leave < 0 and age > GRACE and (humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump) then
			leave, from = age, camera.CFrame
		end
		if leave >= 0 then
			local k = (age - leave) / (BACK * 0.6)
			if k >= 1 then
				finish()
			else
				camera.CFrame = from:Lerp(home, ease(k))
			end
		elseif age < TO then
			camera.CFrame = home:Lerp(goal, ease(age / TO))
		elseif age < TO + HOLD then
			camera.CFrame = goal
		elseif age < TO + HOLD + BACK then
			camera.CFrame = goal:Lerp(home, ease((age - TO - HOLD) / BACK))
		else
			finish()
		end
	end)
	return true
end

function Show.play(machine: Model): boolean
	local box = bounds(machine)
	if not box then
		return false
	end
	-- close enough to fill the picture (the machine is about 14 studs tall), from the side away from the plot centre
	local plot = machine.Parent and machine.Parent.Parent
	local middle = if plot and plot:IsA("Model") then plot:GetPivot().Position else box.center
	local camera = workspace.CurrentCamera
	local from = if camera then camera.CFrame.Position else box.center + Vector3.new(0, 0, 1)
	local line = Vector3.new(from.X - box.center.X, 0, from.Z - box.center.Z)
	local inward = Vector3.new(middle.X - box.center.X, 0, middle.Z - box.center.Z)
	local sign = if line:Cross(inward).Y > 0 then 1 else -1
	local far = math.clamp(math.max(box.size.X, box.size.Y, box.size.Z) * 1.5, 18, 26)
	return Show.at(box.center, far, -sign * math.rad(40))
end

return Show
