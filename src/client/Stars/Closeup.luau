--!strict
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local World = require(script.Parent.World)

return function(id: string, shop: ScreenGui)
	local anchor, offset, eye = World.focus(id)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if
		not anchor
		or not camera
		or not human
		or camera.CameraType ~= Enum.CameraType.Custom
		or human.MoveDirection.Magnitude > 0.1
	then
		return
	end
	shop.Enabled = false
	local home = camera.CFrame
	local saved = camera.Focus
	local age = 0
	camera.CameraType = Enum.CameraType.Scriptable
	local connection: RBXScriptConnection
	connection = run.PreRender:Connect(function(dt)
		age += dt
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			connection:Disconnect()
			return
		end
		if
			age >= 2.2
			or not shop.Parent
			or shop.Enabled
			or not anchor.Parent
			or human.Health <= 0
			or human.Jump
			or human.MoveDirection.Magnitude > 0.1
		then
			connection:Disconnect()
			camera.CFrame = home
			camera.Focus = saved
			camera.CameraType = Enum.CameraType.Custom
			return
		end
		local target = anchor.CFrame:PointToWorldSpace(offset)
		local zoom = 1.1 - 0.1 * math.sin(math.min(age, 0.6) / 0.6 * math.pi / 2)
		camera.Focus = CFrame.new(target)
		camera.CFrame = CFrame.lookAt(target + anchor.CFrame:VectorToWorldSpace(eye) * zoom, target)
	end)
end
