--!strict
-- Two seconds of close-up on the first monster that eats a new machine's flavor. Moving skips it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TO, HOLD, BACK = 0.4, 1.2, 0.4 -- seconds in, still, out: two seconds in all
local STEP = "RevealCloseup"
local TIGHT = 42 -- field of view of the close-up
local Closeup = {}
local running = false

local function ease(x: number): number
	return 1 - (1 - x) ^ 3
end

function Closeup.busy(): boolean
	return running
end

-- blocked(): true while a window covers the screen. The camera is given back exactly where it was.
function Closeup.play(model: Model, blocked: () -> boolean): boolean
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		running
		or not camera
		or not humanoid
		or not model:IsDescendantOf(workspace)
		or blocked()
		or humanoid.MoveDirection.Magnitude > 0.1
	then
		return false
	end
	-- GetBoundingBox would count the parts a monster keeps parked far away: measure only what stands near its pivot.
	local pivot = model:GetPivot().Position
	local low, high = pivot, pivot
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and (part.Position - pivot).Magnitude < 8 then
			low = Vector3.new(
				math.min(low.X, part.Position.X),
				math.min(low.Y, part.Position.Y),
				math.min(low.Z, part.Position.Z)
			)
			high = Vector3.new(
				math.max(high.X, part.Position.X),
				math.max(high.Y, part.Position.Y),
				math.max(high.Z, part.Position.Z)
			)
		end
	end
	local size = (high - low) + Vector3.new(2, 2, 2)
	local center = { Position = (high + low) / 2 }
	local home = camera.CFrame
	local toward = Vector3.new(home.Position.X - center.Position.X, 0, home.Position.Z - center.Position.Z)
	if toward.Magnitude < 1 or toward.Magnitude > 90 then
		return false
	end
	local far = math.max(size.X, size.Y, size.Z) * 1.7
	-- a little to the side and from above, so the counter of the window does not hide the monster
	local side = CFrame.Angles(0, math.rad(35), 0):VectorToWorldSpace(toward.Unit)
	local eye = center.Position + side * far + Vector3.new(0, size.Y * 0.7, 0)
	local goal = CFrame.lookAt(eye, center.Position + Vector3.new(0, size.Y * 0.1, 0))
	local type, fov = camera.CameraType, camera.FieldOfView
	running = true
	camera.CameraType = Enum.CameraType.Scriptable
	local age = 0
	local leave = -1 -- age at which the way back started when the player skips
	local from = home
	local zoom = 0 -- 0 the player's field of view, 1 the tight close-up one
	local fromZoom = 0
	local function finish()
		RunService:UnbindFromRenderStep(STEP)
		camera.CFrame = home
		camera.FieldOfView = fov
		camera.CameraType = type
		running = false
	end
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			-- somebody else took the camera: let go of it
			RunService:UnbindFromRenderStep(STEP)
			running = false
			return
		end
		age += math.min(dt, 0.1)
		if leave < 0 and (humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump or blocked()) then
			leave = age
			from = camera.CFrame
			fromZoom = zoom
		end
		if leave >= 0 then
			local k = (age - leave) / (BACK * 0.6)
			if k >= 1 or not camera.Parent then
				finish()
				return
			end
			camera.CFrame = from:Lerp(home, ease(k))
			camera.FieldOfView = fov + (TIGHT - fov) * fromZoom * (1 - ease(k))
			return
		end
		if age < TO then
			zoom = ease(age / TO)
			camera.CFrame = home:Lerp(goal, zoom)
		elseif age < TO + HOLD then
			zoom = 1
			camera.CFrame = goal
		elseif age < TO + HOLD + BACK then
			zoom = 1 - ease((age - TO - HOLD) / BACK)
			camera.CFrame = goal:Lerp(home, 1 - zoom)
		else
			finish()
			return
		end
		camera.FieldOfView = fov + (TIGHT - fov) * zoom
	end)
	return true
end

return Closeup
