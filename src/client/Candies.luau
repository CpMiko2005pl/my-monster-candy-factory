--!strict
local S = require(game:GetService("ReplicatedStorage").Shared.Settings)
local colors = { "FF6FB5", "B7EA50", "FF504B", "55CDFF", "5FE3B4", "FF8F46", "FFCA44", "965AEB" }
return function(m: Model)
	local pool: { Part } = {}
	local origin = m:GetPivot()
	local length = S.beltEnd - S.beltStart
	local distance = 0
	return function(dt: number, machines: number)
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
	end
end
