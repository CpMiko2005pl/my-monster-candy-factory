--!strict
local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage").Shared
local S = require(shared.Settings)
local C = require(shared.Purchases)
local Scope = require(script.Parent.Scope)
local guidance = require(script.Parent.Guidance)
local candies = require(script.Parent.Parent.Candies)
local run = game:GetService("RunService")

local function attach(plot: Instance, m: Model, hud: any)
	local scope = Scope.new()
	scope.add(guidance(plot, m, hud))
	local move = candies(m)
	local machines = 0
	local function update()
		machines = 0
		for i = 1, m:GetAttribute("Count") or 0 do
			if C.purchases[i].kind == "machine" then
				machines += 1
			end
		end
	end
	scope.listen(m:GetAttributeChangedSignal("Count"), update)
	update()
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
	scope.listen(run.PreRender, function(dt)
		if machines > 0 then
			move(dt, machines)
		end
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
