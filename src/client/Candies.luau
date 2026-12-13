--!strict
local S = require(game:GetService("ReplicatedStorage").Shared.Settings)
local config = require(game:GetService("ReplicatedStorage").Shared.Purchases)
local run = game:GetService("RunService")
local colors = { "FF6FB5", "B7EA50", "FF504B", "55CDFF", "5FE3B4", "FF8F46", "FFCA44", "965AEB" }
return function(m: Model)
	local pool: { Part } = {}
	local origin = m:GetPivot()
	local length = S.beltEnd - S.beltStart
	local distance = 0
	local machines = 0
	local function recount()
		machines = 0
		for i = 1, m:GetAttribute("Count") or 0 do
			if config.purchases[i].kind == "machine" then
				machines += 1
			end
		end
		for i, p in pool do
			if machines > 0 then
				p.Color = Color3.fromHex(colors[(i - 1) % machines + 1])
			end
			p.Transparency = if machines > 0 and i <= 4 + machines * 2 then 0 else 1
		end
	end
	local countChanged = m:GetAttributeChangedSignal("Count"):Connect(recount)
	recount()
	local render = run.PreRender:Connect(function(dt)
		if machines == 0 then
			return
		end
		distance = (distance + dt * S.beltSpeed) % length
		local count = math.min(S.poolSize, 4 + machines * 2)
		for i = 1, count do
			local p = pool[i]
			if not p then
				p = Instance.new("Part")
				p.Name = "Candy"
				p.Shape = Enum.PartType.Ball
				p.Size = Vector3.new(1.35, 1.15, 1.15)
				p.Anchored = true
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
				p.Color = Color3.fromHex(colors[(i - 1) % machines + 1])
				p.Parent = m
				pool[i] = p
			end
			local x = S.beltStart + (distance + length * i / count) % length
			p.CFrame = origin * CFrame.new(x, 2.25, 0)
		end
	end)
	return {
		destroy = function()
			render:Disconnect()
			countChanged:Disconnect()
			for _, p in pool do
				p:Destroy()
			end
		end,
	}
end
