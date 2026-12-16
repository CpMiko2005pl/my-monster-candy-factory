--!strict
local S = require(game:GetService("ReplicatedStorage").Shared.Settings)
local config = require(game:GetService("ReplicatedStorage").Shared.Purchases)
local run = game:GetService("RunService")
local Quality = require(script.Parent.Quality)
-- FireNone where the engine has it (the linter's and test mocks' Enum copies lag behind).
local okMode, fireNone = pcall(function(): any
	return (Enum.BulkMoveMode :: any).FireNone
end)
local bulkMode: Enum.BulkMoveMode = if okMode and fireNone then fireNone else Enum.BulkMoveMode.FireCFrameChanged
local colors = { "FF6FB5", "B7EA50", "FF504B", "55CDFF", "5FE3B4", "FF8F46", "FFCA44", "965AEB" }
local palette: { Color3 } = {}
for i, hex in colors do
	palette[i] = Color3.fromHex(hex)
end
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
				p.Color = palette[(i - 1) % machines + 1]
			end
			p.Transparency = if machines > 0 and i <= Quality.scale(4 + machines * 2) then 0 else 1
		end
	end
	local countChanged = m:GetAttributeChangedSignal("Count"):Connect(recount)
	local qualityChanged = Quality.onChange(recount)
	recount()
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local wait = 0
	local render = run.PreRender:Connect(function(dt)
		if machines == 0 then
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local every = Quality.interval(camera, origin.Position, 45)
		if not every then
			return -- off screen: the belt waits, distance catches up below
		end
		wait += dt
		if wait < every then
			return
		end
		local step = math.min(wait, 0.25)
		wait = 0
		distance = (distance + step * S.beltSpeed) % length
		local count = Quality.scale(math.min(S.poolSize, 4 + machines * 2))
		table.clear(parts)
		table.clear(frames)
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
				p.CastShadow = false
				p.Color = palette[(i - 1) % machines + 1]
				p.Parent = m
				pool[i] = p
			end
			local x = S.beltStart + (distance + length * i / count) % length
			table.insert(parts, p)
			table.insert(frames, origin * CFrame.new(x, 2.25, 0))
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, bulkMode)
		end
	end)
	return {
		destroy = function()
			render:Disconnect()
			countChanged:Disconnect()
			qualityChanged()
			for _, p in pool do
				p:Destroy()
			end
		end,
	}
end
