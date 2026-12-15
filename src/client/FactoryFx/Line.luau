--!strict
-- Pure belt logic, no Roblox types: when each machine spits, where its candy is and which gates it passes.
-- The belt carries numbered slots and every machine owns its own share of them, so candies can never overlap.
export type Machine = { id: string, flavor: string, x: number, land: number, flight: number, height: number }
export type Gate = { id: string, upgrade: string, x: number }

local Line = {}
Line.gap = 2.75
Line.minimum = 2 -- a lone machine fills every second slot, so the first belts do not look empty
Line.exit = 0.32 -- seconds of the hop from the belt to the window
Line.turbo = 1.4

local function machine(id: string, x: number, land: number, flight: number?, height: number?): Machine
	return {
		id = id .. "_machine",
		flavor = id,
		x = x,
		land = land,
		flight = flight or 0.5,
		height = height or 1.1,
	}
end
-- Landing points are chosen so that every flavour still meets at least one gate.
Line.machines = {
	machine("strawberry", -21, -20),
	machine("lime", -15, -16.3),
	machine("chili", -9, -8.6),
	machine("fizzy", -3, -2.4),
	machine("mint", 3, 3.4),
	machine("jelly", 9, 7.4),
	machine("thunder", 15, 14.6),
	machine("galaxy", 21, 12.4, 1, 6.4), -- flies over the rainbow gate, then rides back through it
}
Line.gates = {
	{ id = "sugar_glazer", upgrade = "glaze", x = -14 },
	{ id = "sprinkle_shaker", upgrade = "sprinkles", x = -6 },
	{ id = "choco_waterfall", upgrade = "chocolate", x = 1 },
	{ id = "gift_wrapper", upgrade = "gift", x = 9 },
	{ id = "rainbow_glaze", upgrade = "rainbow", x = 17 },
}

function Line.cycle(machines: number): number
	return math.max(machines, Line.minimum)
end

function Line.period(machines: number, speed: number): number
	return Line.cycle(machines) * Line.gap / speed
end

function Line.slotX(slot: number, distance: number, start: number): number
	return start + distance - slot * Line.gap
end

-- Whole part: index of the latest spit. Fraction: progress towards the next one.
function Line.progress(m: Machine, order: number, machines: number, distance: number, start: number, speed: number)
	local cycle = Line.cycle(machines)
	return ((distance + speed * m.flight - (m.land - start)) / Line.gap - (order - 1)) / cycle
end

function Line.slot(spit: number, order: number, machines: number): number
	return spit * Line.cycle(machines) + order - 1
end

return Line
