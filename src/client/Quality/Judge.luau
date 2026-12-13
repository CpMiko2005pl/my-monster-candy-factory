--!strict
-- Decides the quality level from frame times alone. Pure, so tests can feed it any device.
local Judge = {}

export type Judge = { level: number, feed: (dt: number) -> boolean }

local SPAN = 3 -- seconds in one verdict
local SLOW, FAST = 1 / 42, 1 / 56
local CALM = 40 -- seconds of smooth play before trying a higher level

-- feed returns true when the level changed.
function Judge.new(level: number): Judge
	local self = { level = level } :: any
	local time, frames, bad, calm = 0, 0, 0, 0
	local ceiling = 3
	function self.feed(dt: number): boolean
		if dt > 0.4 then
			return false -- a hitch or a switched tab says nothing about the device
		end
		time += dt
		frames += 1
		if time < SPAN then
			return false
		end
		local mean = time / frames
		time, frames = 0, 0
		if mean > SLOW then
			bad += 1
			calm = 0
			if bad >= 2 and self.level > 1 then
				bad = 0
				ceiling = self.level - 1 -- never climb back to a level that was too heavy
				self.level -= 1
				return true
			end
			return false
		end
		bad = 0
		calm = if mean < FAST then calm + SPAN else 0
		if calm >= CALM and self.level < ceiling then
			calm = 0
			self.level += 1
			return true
		end
		return false
	end
	return self
end

return Judge
