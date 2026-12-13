--!strict
local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage").Shared
local S = require(shared.Settings)
local Scope = require(script.Parent.Scope)
local guidance = require(script.Parent.Guidance)
local candies = require(script.Parent.Parent.Candies)
local Fx = require(script.Parent.Parent.Fx)
local run = game:GetService("RunService")

local function attach(plot: Instance, m: Model, hud: any)
	local scope = Scope.new()
	scope.add(guidance(plot, m, hud))
	local motion = script.Parent.Parent:FindFirstChild("FactoryFx")
	if motion and motion:IsA("ModuleScript") then
		scope.add(require(motion).attach(m).destroy)
		local machines = require(motion:WaitForChild("Line")).machines
		for _, spec in machines do
			scope.observe(m, spec.id, function()
				local hum = Fx.work(m:GetPivot() * Vector3.new(spec.x, 2, 0), 1)
				return function()
					hum:Destroy()
				end
			end)
		end
	else
		scope.add(candies(m).destroy)
	end
	local inside = false
	local function touch(value: boolean)
		if inside ~= value then
			inside = value
			hud.setOnPad(value)
		end
	end
	scope.add(function()
		touch(false)
	end)
	scope.listen(run.PreRender, function()
		if plot:GetAttribute("Owner") ~= player.UserId or not player:GetAttribute("CanRebirth") then
			touch(false)
			return
		end
		local pad = m:FindFirstChild("Pad")
		local root = player.Character and player.Character.PrimaryPart
		if not root or not pad or not pad:IsA("BasePart") then
			touch(false)
			return
		end
		local d = root.Position - pad.Position
		local touching = d.Y >= 0 and d.Y <= S.maxHeight and d.X * d.X + d.Z * d.Z <= S.padRadius ^ 2
		touch(touching)
	end)
	return scope.destroy
end

return function(hud: any, guests: any)
	local scope = Scope.new()
	for i = 1, S.plots do
		scope.observe(workspace, "Plot" .. i, function(plot)
			local group = Scope.new()
			group.observe(plot, "Factory", function(m)
				local factory = Scope.new()
				factory.add(attach(plot, m :: Model, hud))
				factory.add(guests.attach(plot, m :: Model))
				return factory.destroy
			end)
			return group.destroy
		end)
	end
	return scope
end
