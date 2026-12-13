--!strict
-- Second world: every model builds, names and sizes fit the slots of FactoryFx and the part budget holds.
local Stage = require("./worlds_stage")
local r = Stage.roblox
local root = r.Instance.new("Folder")
Stage.workspace(root)
local c = Stage.require("src/shared/Worlds/Ice/Purchases")
local w = Stage.require("src/shared/Worlds/Ice/World")
w.origin = { 0, 0, 0 }
local Line = require("../src/client/FactoryFx/Line")
local Art = Stage.require("src/server/Worlds/Ice/Art")
local Plots = Stage.require("src/server/Worlds/Ice/Plots")
local Snowmen = Stage.require("src/shared/Worlds/Ice/Snowmen")
local Candy = Stage.require("src/client/Worlds/Ice/Candy")
local Reactions = Stage.require("src/client/Worlds/Ice/Reactions")
local OLD_PLOT, OLD_SCENERY = 443, 1200 + 181 + 94 -- docs/FABRYKA.md and docs/MAPA.md

local function count(parts: { any }, name: string): number
	local n = 0
	for _, p in parts do
		n += if p.name == name then 1 else 0
	end
	return n
end

-- Purchases: FactoryFx finds the same names in the same places.
local machines, gates = 0, {}
for _, g in Line.gates do
	gates[g.x] = true
end
for _, item in c.purchases do
	local m = r.Instance.new("Model")
	Art.build(item.id, m, r.CFrame.new(), Plots.colors("default"))
	local parts = Stage.parts(m)
	assert(#parts >= 8 and #parts <= 30, `{item.id}: {#parts} parts`)
	for _, p in parts do
		assert(
			math.abs(p.cf[1]) < 33 and p.cf[3] > -23 and p.cf[3] < 12 and p.cf[2] > 0,
			item.id .. ": outside the plot"
		)
		assert(not p.solid, item.id .. ": decoration must not block the player")
	end
	if item.kind == "machine" then
		machines += 1
		assert(Art.machines[item.id].x == Line.machines[machines].x)
		assert(w.flavors[machines].machine == item.id)
		assert(count(parts, "Vat") == 1 and count(parts, "Mouth") == 1 and count(parts, "Eye") >= 2, item.id)
	elseif Art.gates[item.id] then
		local x = Art.gates[item.id].x
		assert(gates[x] and Candy.aliases[item.id])
		gates[x] = nil
		for _, p in parts do
			-- A candy on the belt is 3 studs high and 2 deep, nothing but drops may hang there.
			local low = p.cf[2] - math.min(p.size[1], p.size[2], p.size[3]) / 2
			if p.name ~= "Drop" and math.abs(p.cf[3]) < 1 then
				assert(low > 3.2, `{item.id}: {p.name} would touch the candies`)
			end
		end
	end
end
assert(machines == 8 and next(gates) == nil)

-- A full server: six plots with everything, snowmen included, next to the first world.
local plots = Plots.start()
for i, plot in plots do
	Plots.restore(plot, { rebirths = 5, snowmen = 3, balls = 0, count = #c.purchases })
	local yard = r.Instance.new("Folder")
	yard.Parent = plot
	local heaviest = 0
	for _, man in w.snowmen do
		local m = r.Instance.new("Model")
		Snowmen.build(m, r.CFrame.new(), man.id)
		local parts = #Stage.parts(m)
		assert(parts >= 8 and parts <= 17, man.id .. ": " .. parts)
		heaviest = math.max(heaviest, parts)
	end
	for j = 1, 3 * heaviest + 9 do -- the three heaviest, one in progress and the ball
		local p = r.Instance.new("Part")
		p.Parent = yard
	end
	assert(plot.Name == "IcePlot" .. i)
end
local factories = #Stage.parts(root)
local holder = r.Instance.new("Folder")
Stage.require("src/client/Worlds/Ice/Island").build(holder, 1)
local scenery = #Stage.parts(holder)
local total, old = factories + scenery, 6 * OLD_PLOT + OLD_SCENERY
assert(total <= old, `ice world: {total} parts, the first one has {old}`)
for _, theme in { "haunted", "ice", "galaxy" } do
	assert(Plots.colors(theme).shell ~= Plots.colors("default").shell, "a bought look must be visible here too")
end

-- Candies: the limits of tests/candy_art.luau.
for i, flavor in Candy.flavors do
	assert(flavor == w.flavors[i].id and Candy.fits[flavor])
	local base = Candy.bases[flavor]
	assert(#base >= 3 and #base <= 4, flavor)
	for _, s in base do
		assert(#s.size == 3 and #s.at == 3 and #s.color == 6)
		assert(s.at[2] + s.size[2] * 0.3 < 2, flavor .. ": would hit the gates")
		assert(s.shape ~= "ball" or s.size[1] == s.size[2])
	end
	assert(#Candy.fits[flavor].cap == 5 and #Candy.fits[flavor].dip == 5)
end

-- Reactions: they stay near the window, never leave a broken number and end calm.
local calm = { x = 0.12, z = 0.12, lift = 0.1, pitch = 0.1, roll = 0.1 }
for _, f in w.flavors do
	assert(Reactions.play[f.id] and Reactions.needs[f.id] and Reactions.cues[f.id], f.id)
	local moved = 0
	for step = 0, 100 do
		local at = f.duration * step / 100
		local pose: any = { mouth = 0.5, eyeOpen = 1 }
		Reactions.play[f.id]({}, at, pose)
		for key, value in pose do
			assert(type(value) ~= "number" or (value == value and math.abs(value) < 8), f.id .. "." .. key)
		end
		moved = math.max(moved, math.abs(pose.z or 0), math.abs(pose.x or 0))
		if step == 100 then
			for key, most in calm do
				assert(math.abs(pose[key] or 0) <= most, `{f.id}: {key} does not come to rest`)
			end
		end
	end
	assert(moved <= 3, f.id .. ": runs too far")
end
print(`ice art ok: {factories} + {scenery} = {total} parts, the first world {old}`)
