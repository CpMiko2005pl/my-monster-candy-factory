--!strict
-- Pure curves. Everything is a function of time, so a skipped frame never breaks an animation.
local Pose = {}
local windup = 0.28

-- Positive: pressed down. Negative: stretched up. `since` and `left` are seconds around a spit.
function Pose.squash(since: number, left: number): number
	local spring = if since < 0.9 then -0.2 * math.exp(-5.5 * since) * math.cos(19 * since) else 0
	if left < windup then
		local k = 1 - left / windup
		spring += 0.17 * k * k * (3 - 2 * k)
	end
	return spring
end

-- A finger on the machine: pressed down at once, then it springs back a little too far. Positive: pressed down.
function Pose.press(since: number): number
	return if since < 0.6 then 0.2 * math.exp(-8 * since) * math.cos(15 * since) else 0
end

function Pose.recoil(since: number): number
	return if since < 0.5 then math.exp(-9 * since) * math.cos(12 * since) else 0
end

-- Used by a gate while a candy passes below and by the candy itself when it lands.
function Pose.bump(since: number): number
	return if since < 0.8 then math.exp(-6 * since) * math.sin(17 * since) else 0
end

function Pose.flash(since: number): number
	return if since < 0.35 then (1 - since / 0.35) ^ 2 else 0
end

function Pose.shut(time: number, seed: number): boolean
	local period = 2.7 + (seed * 0.83) % 1.9
	local t = (time + seed * 1.37) % period
	return t < 0.13 or (seed % 2 < 1 and t > 0.28 and t < 0.39)
end

function Pose.arc(from: number, to: number, height: number, u: number): number
	return from + (to - from) * u + 4 * height * u * (1 - u)
end

-- A factory up close is redrawn every other frame: at a belt speed of 10 studs a second
-- one step is a third of a stud, which reads the same and halves the parts moved per frame.
Pose.NEAR = 0.02

-- How often a factory is redrawn, in seconds. nil: not at all.
function Pose.interval(distance: number, ahead: number, side: number, reach: number): number?
	if ahead < -reach or side > math.max(ahead, 0) * 1.5 + reach then
		return nil
	end
	if distance < 50 then
		return Pose.NEAR
	elseif distance < 100 then
		return 1 / 24
	elseif distance < 180 then
		return 0.09
	elseif distance < 260 then
		return 0.2
	end
	return nil
end

return Pose
