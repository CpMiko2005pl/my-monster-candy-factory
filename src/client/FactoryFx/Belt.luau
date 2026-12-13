--!strict
-- The candies of one factory: hop out of the mouth, ride, collect upgrades below the gates, hop into the window.
local Batch = require(script.Parent.Batch)
local Line = require(script.Parent.Line)
local Pool = require(script.Parent.Pool)
local Pose = require(script.Parent.Pose)

type Candy = {
	slot: number,
	spec: Line.Machine,
	age: number,
	bumped: number,
	gate: number, -- index of the next gate to check
	layers: { Pool.Layer },
}
export type GateState = { spec: Line.Gate, color: Color3, passed: number }

local Belt = {}
local surface, shelf = 1.66, 3.1

function Belt.new(pivot: CFrame, start: number, stop: number)
	local self = { count = 0 }
	local candies: { Candy } = {}
	local used: { [number]: boolean } = {}

	function self.spit(slot: number, spec: Line.Machine, lite: boolean)
		if used[slot] then
			return
		end
		used[slot] = true
		self.count += 1
		table.insert(candies, {
			slot = slot,
			spec = spec,
			age = 0,
			bumped = -9,
			gate = 1,
			layers = { Pool.take(spec.flavor, "base", lite) },
		})
	end

	local function drop(i: number)
		local candy = candies[i]
		for _, layer in candy.layers do
			Pool.give(layer)
		end
		used[candy.slot] = nil
		candies[i] = candies[#candies]
		candies[#candies] = nil
		self.count -= 1
	end

	function self.update(
		now: number,
		dt: number,
		distance: number,
		speed: number,
		lite: boolean,
		gates: { GateState },
		window: boolean
	)
		for i = #candies, 1, -1 do
			local candy = candies[i]
			local spec = candy.spec
			candy.age += dt
			local x = Line.slotX(candy.slot, distance, start)
			local y, z, tilt, yaw = surface, 0, 0, math.sin(now * 2.2 + candy.slot) * 0.22
			if candy.age < spec.flight then
				local u = candy.age / spec.flight
				local target = x + speed * (spec.flight - candy.age)
				x = spec.x + (target - spec.x) * u
				y = Pose.arc(2.1, surface, spec.height, u)
				z = -1.9 * (1 - u)
				tilt = (if target < spec.x then 1 else -1) * u * math.pi * 2
				candy.bumped = now
			elseif x >= stop then
				local u = (x - stop) / (speed * Line.exit)
				if u >= 1 then
					drop(i)
					continue
				end
				x = stop + 2.4 * u
				y = Pose.arc(surface, if window then shelf else 0.4, 1, u)
				tilt = -u * 0.5
			else
				while candy.gate <= #gates and x >= gates[candy.gate].spec.x do
					local gate = gates[candy.gate]
					candy.gate += 1
					if gate.spec.x >= spec.land - 0.5 then
						gate.passed = now
						candy.bumped = now
						table.insert(candy.layers, Pool.take(spec.flavor, gate.spec.upgrade, lite))
						if not lite then
							for side = -1, 1 do
								Pool.puff(
									pivot * Vector3.new(gate.spec.x + side * 0.5, 3.2, 0.9),
									pivot:VectorToWorldSpace(Vector3.new(side * 3, 2.4, 1.6)),
									0.36,
									gate.color,
									0.5,
									0
								)
							end
						end
					end
				end
				local bump = Pose.bump(now - candy.bumped)
				tilt = bump * 0.4
				y += math.max(bump, 0) * 0.45
			end
			local frame = pivot * CFrame.new(x, y + 0.8, z) * CFrame.Angles(0, yaw, tilt) * CFrame.new(0, -0.8, 0)
			for _, layer in candy.layers do
				for _, piece in layer.pieces do
					Batch.push(piece.part, frame * piece.offset)
				end
			end
		end
	end

	-- A gate bought or removed while candies are riding: nobody gets an upgrade retroactively.
	function self.regate(distance: number, gates: { GateState })
		for _, candy in candies do
			local x = Line.slotX(candy.slot, distance, start)
			candy.gate = 1
			while candy.gate <= #gates and x >= gates[candy.gate].spec.x do
				candy.gate += 1
			end
		end
	end

	function self.destroy()
		for i = #candies, 1, -1 do
			drop(i)
		end
	end
	return self
end

return Belt
