--!strict
-- Flowing ground arrows from the player to the next thing to do, plus a bouncing arrow on it.
local Players = game:GetService("Players")
local Kit = require(script.Parent.Kit)
local Logic = require(script.Parent.Logic)

export type GetTarget = () -> (BasePart | Vector3 | nil, number?, number?)
export type Handle = {
	update: (dt: number?) -> (),
	poke: () -> (),
	destroy: () -> (),
}

local V = Vector3.new
local ARROWS = 14
local SPACING = 4
local SPEED = 9

export type Options = {
	always: boolean?, -- show regardless of the new-player rules (the Glutton trail)
	farTrail: boolean?, -- draw the arrows next to the player even when the goal is far away
}

return function(getTarget: GetTarget, options: Options?): Handle
	local always = options ~= nil and options.always == true
	local farTrail = options ~= nil and options.farTrail == true
	local model = Kit.model(workspace, "GuideLead")
	-- One chevron is two angled bars; both bars of every arrow are built once and reused.
	local bars: { Part } = {}
	for _ = 1, ARROWS * 2 do
		table.insert(bars, Kit.part(model, "Arrow", V(0.45, 0.45, 1.9), Kit.mint))
	end
	local shaft = Kit.part(model, "Shaft", V(0.85, 1.9, 0.85), Kit.gold)
	local headArms: { Part } = {}
	for _ = 1, 4 do
		table.insert(headArms, Kit.part(model, "Head", V(0.6, 2.1, 0.6), Kit.gold))
	end
	local ringA = Kit.disc(model, "Ring", 5, 0.18, Kit.gold)
	local ringB = Kit.disc(model, "Ring", 7.5, 0.14, Kit.pink)
	local all: { Part } = { shaft, ringA, ringB }
	for _, p in bars do
		table.insert(all, p)
	end
	for _, p in headArms do
		table.insert(all, p)
	end

	local target: Vector3? = nil
	local purchases = 0
	local givenIdle: number? = nil
	local lastProgress = os.clock()
	local lastPurchases = -1
	local poll = 0
	local phase = 0
	local root: BasePart? = nil

	local hidden = false
	local function hide()
		if hidden then
			return
		end
		hidden = true
		for _, p in all do
			p.Transparency = 1
		end
	end

	local function findRoot(): BasePart?
		if root and root.Parent then
			return root
		end
		local character = Players.LocalPlayer.Character
		local found = if character then character:FindFirstChild("HumanoidRootPart") else nil
		root = if found and found:IsA("BasePart") then found else nil
		return root
	end

	local function step(dt: number, now: number)
		poll -= dt
		if poll <= 0 then
			poll = 0.2
			local found, count, idle = getTarget()
			target = if typeof(found) == "Vector3" then found elseif found then (found :: BasePart).Position else nil
			purchases = count or purchases
			givenIdle = idle
			if purchases ~= lastPurchases then
				lastPurchases = purchases
				lastProgress = now
			end
		end
		local idleSeconds = givenIdle or (now - lastProgress)
		local hrp = findRoot()
		local goal = target
		if not goal or not hrp or not (always or Logic.shouldShow(purchases, idleSeconds)) then
			hide()
			return
		end
		local from = hrp.Position
		local flat = V(goal.X - from.X, 0, goal.Z - from.Z)
		local distance = flat.Magnitude
		if distance < 5 then
			lastProgress = now
			hide()
			return
		end
		hidden = false
		local dir = flat / distance
		local groundFrom = from.Y - 2.4
		phase = (phase + dt * SPEED) % SPACING
		local count = if farTrail
			then math.min(ARROWS, math.max(0, math.floor(distance / SPACING)))
			else Logic.trailCount(distance, groundFrom - goal.Y, SPACING, ARROWS)
		local facing = math.atan2(-dir.X, -dir.Z)
		for i = 1, ARROWS do
			local along = phase + (i - 1) * SPACING
			local visible = i <= count and along < distance - 2
			local t = math.clamp(along / distance, 0, 1)
			local y = groundFrom + (goal.Y - groundFrom) * t + 0.55 + 0.12 * math.sin(now * 4 + i)
			local center = V(from.X + dir.X * along, y, from.Z + dir.Z * along)
			for side = 0, 1 do
				local bar = bars[(i - 1) * 2 + side + 1]
				local clear = if visible then 0 else 1
				if bar.Transparency ~= clear then
					bar.Transparency = clear
				end
				if visible then
					local sign = if side == 0 then 1 else -1
					Kit.move(
						bar,
						CFrame.new(center)
							* CFrame.Angles(0, facing + sign * 0.72, 0)
							* CFrame.new(sign * 0.52, 0, 0.35)
					)
				end
			end
		end
		local bounce = math.abs(math.sin(now * 3)) * 1.1
		-- Tip stays about 6 studs above the pad label, clear of it out to the label's 55-stud range.
		local top = V(goal.X, goal.Y + 14.2 + bounce, goal.Z)
		local spin = CFrame.new(top) * CFrame.Angles(0, now * 1.6 % (math.pi * 2), 0)
		Kit.move(shaft, spin * CFrame.new(0, 1.4, 0))
		shaft.Transparency = 0
		for i, arm in headArms do
			local around = (i - 1) * math.pi / 2
			local lean = if i % 2 == 1 then 0.72 else -0.72
			Kit.move(
				arm,
				spin
					* CFrame.Angles(0, around, 0)
					* CFrame.new(if i % 2 == 1 then 0.62 else -0.62, -0.4, 0)
					* CFrame.Angles(0, 0, lean)
			)
			arm.Transparency = 0
		end
		local pulse = 0.5 + 0.5 * math.sin(now * 4)
		ringA.CFrame = Kit.flat(CFrame.new(goal.X, goal.Y + 0.35, goal.Z))
		ringA.Transparency = 0.45 + 0.25 * pulse
		ringB.CFrame = Kit.flat(CFrame.new(goal.X, goal.Y + 0.3, goal.Z))
		ringB.Transparency = 0.65 + 0.25 * (1 - pulse)
	end
	Kit.add(step)
	hide()

	return {
		update = function(dt: number?)
			step(dt or 1 / 60, os.clock())
		end,
		poke = function()
			lastProgress = os.clock()
		end,
		destroy = function()
			Kit.remove(step)
			model:Destroy()
		end,
	}
end
