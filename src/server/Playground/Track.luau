--!strict
-- Referee of the marshmallow run: one per player, fed with feet positions seen by the server. No Roblox APIs.
export type Event = "start" | "fall" | "finish" | "cancel"
export type Track = {
	armed: number?,
	started: number?,
	step: number,
	stepAt: number,
	lowAt: number?,
	best: number?,
	last: number?,
}

local Track = {}

function Track.new(best: number?): Track
	return { step = 0, stepAt = 0, best = best }
end

-- Index of the platform under the feet: 0 is the start plate, nil is none.
function Track.under(config: any, u: number, feet: number, r: number): number?
	local c = config.track
	local function on(p: any): boolean
		local a = math.rad(p.phi)
		local du, dr = u - p.radius * math.sin(a), r - (config.centre - p.radius * math.cos(a))
		-- Half a stud of margin: feet may hang over the edge.
		return math.abs(feet - p.top) < 0.9 and math.sqrt(du * du + dr * dr) < p.size / 2 + 0.7
	end
	if on(c.start) then
		return 0
	end
	for i, p in c.steps do
		if on(p) then
			return i
		end
	end
	return nil
end

local function stop(t: Track)
	t.started, t.armed, t.lowAt, t.step = nil, nil, nil, 0
end

function Track.update(t: Track, config: any, u: number, feet: number, r: number, now: number): Event?
	local c = config.track
	local away = math.sqrt(u * u + (r - config.centre) ^ 2) > config.yardRadius + 4
	local at = if away then nil else Track.under(config, u, feet, r)
	local started = t.started

	if at == 0 then
		t.armed, t.step = now, 0
		t.started = nil
		return if started then "cancel" else nil
	end
	if not started then
		local armed = t.armed
		if not armed then
			return nil
		elseif away or now - armed > c.armSeconds then
			t.armed = nil
		elseif at and at <= c.reach then
			t.started, t.step, t.stepAt = armed, at, now
			return "start"
		end
		return nil
	end

	if away or now - started > c.maxRun then
		stop(t)
		return "cancel"
	elseif feet < c.ground then
		-- A hard landing bends the legs for a moment, only a lasting low is a fall.
		local since = t.lowAt or now
		t.lowAt = since
		if now - since < c.fallSeconds then
			return nil
		end
		stop(t)
		return "fall"
	end
	t.lowAt = nil
	if at and at ~= t.step then
		-- Nobody jumps that far or that fast. Dropping to a lower platform is fine.
		if at > t.step + c.reach or (at > t.step and now - t.stepAt < c.minStep) then
			stop(t)
			return "cancel"
		end
		t.step, t.stepAt = at, now
		if at == #c.steps then
			local seconds = math.floor((now - started) * 100 + 0.5) / 100
			stop(t)
			if seconds < c.minRun then
				return "cancel"
			end
			t.last = seconds
			t.best = math.min(t.best or math.huge, seconds)
			return "finish"
		end
	end
	return nil
end

return Track
