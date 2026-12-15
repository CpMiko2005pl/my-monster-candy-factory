--!strict
local Motion = {}
export type Kind = "steam" | "syrup" | "gum"

function Motion.gap(level: number): number
	return if level == 1 then 1.05 elseif level == 2 then 0.75 else 0.58
end

function Motion.duration(kind: Kind): number
	return if kind == "steam" then 2.2 elseif kind == "gum" then 1.65 else 1.45
end

function Motion.pose(kind: Kind, u: number): (number, number, number, number)
	local sway = math.sin(u * math.pi * 2)
	if kind == "steam" then
		return 0.5 + 2.7 * u, 4.7 * u, 0.8 * u + 0.32 * sway, 0.62 + 0.38 * u
	elseif kind == "gum" then
		local pop = math.clamp(u * 5 - 4, 0, 1)
		local size = 0.15 + 2.45 * math.min(u / 0.8, 1) ^ 2
		return size + pop, 0.26 * u, 0.12 * sway, 0.18 + 0.82 * pop
	end
	return 0.22 + 1.25 * u, 2.9 * u * u, 0.44 * sway, 0.24 + 0.76 * u ^ 4
end
return Motion
