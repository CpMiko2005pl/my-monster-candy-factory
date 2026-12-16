--!strict
-- Takes one purchased model and moves its parts around the places the server gave them.
local Batch = require(script.Parent.Batch)
local Line = require(script.Parent.Line)
local Pool = require(script.Parent.Pool)
local Pose = require(script.Parent.Pose)

export type View = { now: number, dt: number, interval: number, press: number? }
export type Rig = { update: (view: View, since: number, left: number) -> (), restore: () -> () }
type Home = { part: BasePart, cf: CFrame, size: Vector3, color: Color3, clear: number, at: CFrame }

local Rig = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local white = Color3.new(1, 1, 1)
local steam = Color3.fromHex("FFF1DC")

local function snapshot(model: Instance, origin: CFrame): { Home }
	local homes = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(homes, {
				part = p,
				cf = p.CFrame,
				size = p.Size,
				color = p.Color,
				clear = p.Transparency,
				at = origin:ToObjectSpace(p.CFrame),
			})
		end
	end
	return homes
end

local function restorer(homes: { Home }): () -> ()
	return function()
		for _, h in homes do
			h.part.CFrame = h.cf
			h.part.Size = h.size
			h.part.Color = h.color
			h.part.Transparency = h.clear
		end
	end
end

-- Eyes close by painting the eyeball like an eyelid and hiding the pupil inside it.
local function blinker(eyes: { Home }, lid: Color3, seed: number): (now: number) -> boolean
	local shut = false
	return function(now)
		local want = Pose.shut(now, seed)
		if want ~= shut then
			shut = want
			for _, eye in eyes do
				eye.part.Color = if shut then lid else eye.color
			end
		end
		return shut
	end
end

-- Parts carrying FactoryMotion (docs/FABRYKA.md).
local function motions(homes: { Home }): (view: View, extra: number) -> ()
	local list: { { home: Home, kind: string, seed: number, reach: number } } = {}
	for _, h in homes do
		local kind = h.part:GetAttribute("FactoryMotion")
		if type(kind) == "string" then
			local seed = #list * 0.37
			table.insert(list, { home = h, kind = kind, seed = seed, reach = math.clamp(h.size.X * 0.75, 0.9, 2.6) })
		end
	end
	local angle = 0
	return function(view, extra)
		local t = view.now
		angle += view.dt * (2.4 + 16 * extra)
		for _, m in list do
			local h, reach = m.home, m.reach
			local pose: CFrame? = nil
			local clear: number? = nil
			if m.kind == "Spin" then
				Batch.push(h.part, h.cf * A(0, 0, angle))
			elseif m.kind == "Drip" then
				pose = CF(0, -0.25 * (0.5 - 0.5 * math.cos(t * 3 + m.seed * 5)), 0)
			elseif m.kind == "Orbit" then
				pose = CF(math.cos(t * 2 + m.seed * 6) * reach * 0.4, math.sin(t * 2 + m.seed * 6) * reach * 0.4, 0)
			elseif m.kind == "Wisp" then
				local s = t * 1.6 + m.seed * 6
				pose = CF(math.sin(s) * reach * 0.45, math.sin(s * 1.7) * reach * 0.3, math.cos(s * 0.8) * reach * 0.25)
				clear = 0.3 + 0.2 * math.sin(s * 1.3)
			elseif m.kind == "Bubble" or m.kind == "Snow" then
				local u = (t * 0.45 + m.seed) % 1
				local way = if m.kind == "Snow" then -1 else 1
				pose = CF(math.sin(u * 7 + m.seed) * 0.2 * reach, way * (u - 0.4) * reach * 1.6, 0)
				clear = math.max(math.abs(u - 0.5) * 2, 0.3) ^ 3
			end
			if pose then
				-- Offsets are in factory space; `at` already carries the turn of the part itself.
				Batch.push(h.part, h.cf * h.at.Rotation:Inverse() * pose * h.at.Rotation)
			end
			if clear then
				local step = math.floor(math.max(clear, h.clear) * 12) / 12
				if math.abs(h.part.Transparency - step) > 0.04 then
					h.part.Transparency = step
				end
			end
		end
	end
end

local toppers: { [string]: (now: number, kick: number) -> CFrame } = {
	strawberry = function(now, kick)
		return A(0, math.sin(now * 1.3) * 0.22, math.sin(now * 2.6) * 0.04 + kick * 0.1)
	end,
	lime = function(now, kick)
		return A(0, 0, -now * 0.9 - kick * 0.5)
	end,
	chili = function(now, kick)
		return A(math.sin(now * 9) * 0.02, math.sin(now * 1.7) * 0.18, kick * 0.16)
	end,
	fizzy = function(now, kick)
		return A(0, now * 0.6, math.sin(now * 17) * 0.025 + math.sin(now * 40) * 0.07 * kick)
	end,
	mint = function(now, kick)
		return A(0, now * 0.8 + kick * 0.4, 0)
	end,
	jelly = function(now, kick)
		return A(math.sin(now * 5) * 0.035, 0, math.sin(now * 4) * 0.055 + kick * 0.16)
	end,
	thunder = function(now, kick)
		local shake = if now % 2.4 < 0.35 then 1 else 0.12
		return A(0, math.sin(now * 47) * 0.07 * shake, math.sin(now * 39) * 0.05 * shake + kick * 0.1)
	end,
	galaxy = function(now, kick)
		return A(0, now * 0.9 + kick * 0.5, 0)
	end,
}

function Rig.machine(model: Instance, pivot: CFrame, spec: Line.Machine, seed: number): Rig
	local origin = pivot * CF(spec.x, 0, -6)
	local homes = snapshot(model, origin)
	local vat: Home? = nil
	local eyes: { Home } = {}
	local face: { Home } = {}
	local pupils: { Home } = {}
	local ring: { Home } = {}
	local top: { Home } = {}
	local spout: { Home } = {}
	for _, h in homes do
		local name = h.part.Name
		if name == "Vat" then
			vat = h
		elseif name == "Eye" then
			table.insert(eyes, h)
			table.insert(face, h)
		elseif name == "Pupil" or name == "Gleam" then
			table.insert(pupils, h)
		elseif name == "Collar" or name == "Cap" then
			table.insert(ring, h)
		elseif name == "Chute" or name == "Mouth" then
			table.insert(spout, h)
		elseif h.at.Y > 6 and h.part:GetAttribute("FactoryMotion") == nil then
			table.insert(top, h)
		end
	end
	local fruit = if vat then vat.color else white
	local lid = fruit:Lerp(Color3.new(), 0.18)
	local bubble = fruit:Lerp(white, 0.45)
	local blink = blinker(eyes, lid, seed)
	local move = motions(homes)
	local style = toppers[spec.flavor]
	local centre = CF(0, 7.7, 0)
	local resting = false
	local boil = seed * 0.3

	-- The topper never rests. The rest of the machine stands still between two spits and needs no redrawing.
	local function crown(lift: CFrame, now: number, s: number, kick: number, idle: boolean)
		local turn = if style then style(if idle then now else 0, kick) else CFrame.identity
		local head = lift * CF(0, math.max(-s, 0) * 2.4, 0) * centre * turn * centre:Inverse()
		for _, h in top do
			Batch.push(h.part, head * h.at)
		end
	end
	local still, shutBefore = false, false
	local lastSquash = 9

	local function pose(now: number, s: number, kick: number, shut: boolean, idle: boolean)
		local drop = -4 * s
		if vat then
			if math.abs(s - lastSquash) > 0.005 then
				lastSquash = s
				vat.part.Size = V(vat.size.X * (1 - s), vat.size.Y * (1 + s * 0.6), vat.size.Z * (1 + s * 0.6))
			end
			Batch.push(vat.part, origin * CF(0, drop / 2, 0) * vat.at)
		end
		local lift = origin * CF(0, drop, 0)
		for _, h in ring do
			Batch.push(h.part, lift * h.at)
		end
		local eyeFrame = origin * CF(0, drop * 0.75, 1.2 * s)
		for _, h in face do
			Batch.push(h.part, eyeFrame * h.at)
		end
		if shut then
			eyeFrame *= CF(0, 0, -0.75)
		end
		for _, h in pupils do
			Batch.push(h.part, eyeFrame * h.at)
		end
		local spit = origin * CF(0, drop * 0.3, 0.42 * kick - math.max(s, 0) * 1.4)
		for _, h in spout do
			Batch.push(h.part, spit * h.at)
		end
		crown(lift, now, s, kick, idle)
	end

	return {
		restore = restorer(homes),
		update = function(view, since, left)
			local near = view.interval <= Pose.NEAR
			local s = Pose.squash(since, left) + (view.press or 0)
			local active = math.abs(s) > 0.003
			local shut = if near then blink(view.now) else false
			if near then
				local kick = Pose.recoil(since)
				local quiet = not active and math.abs(kick) < 0.003 and shut == shutBefore
				if quiet and still then
					crown(origin, view.now, 0, 0, true)
				else
					pose(view.now, if quiet then 0 else s, if quiet then 0 else kick, shut, true)
				end
				still, shutBefore, resting = quiet, shut, false
				move(view, 0)
				boil -= view.dt
				if boil <= 0 then
					boil = 0.55 + math.random() * 0.5
					local a = math.random() * math.pi * 2
					local rim = origin * V(math.cos(a) * 2.1, 5.7, math.sin(a) * 2.1)
					Pool.puff(rim, V(0, 2.1, 0), 0.35 + math.random() * 0.4, bubble, 0.8, 0.1)
				end
			elseif active or not resting then
				blink(-seed * 1.37 + 0.2) -- eyes stay open at a distance
				pose(0, if active then s else 0, if active then Pose.recoil(since) else 0, false, false)
				still = false
				resting = not active
			end
		end,
	}
end

-- The strawberry model carries the belt; its ribs make the movement visible.
function Rig.belt(model: Instance, pivot: CFrame, start: number, stop: number): (distance: number) -> ()
	local ribs = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Rib" then
			table.insert(ribs, p)
		end
	end
	table.sort(ribs, function(a, b)
		return pivot:PointToObjectSpace(a.Position).X < pivot:PointToObjectSpace(b.Position).X
	end)
	return function(distance)
		for i, p in ribs do
			local x = math.min(start + (i - 1) * 3 + distance % 3, stop - 0.1)
			Batch.push(p, pivot * CF(x, 1.62, 0))
		end
	end
end

function Rig.gate(model: Instance, pivot: CFrame, spec: Line.Gate): Rig
	local homes = snapshot(model, pivot * CF(spec.x, 0, 0))
	local origin = pivot * CF(spec.x, 0, 0)
	local crown: { Home } = {}
	local glow: { Home } = {}
	for _, h in homes do
		local name = h.part.Name
		if h.at.Y > 4.9 then
			table.insert(crown, h)
		end
		if name == "Barrel" or name == "Arm" then
			table.insert(glow, h)
		end
	end
	local move = motions(homes)
	local lit, resting = false, true
	return {
		restore = restorer(homes),
		update = function(view, since)
			local flash = Pose.flash(since)
			if flash > 0 or lit then
				lit = flash > 0
				for _, h in glow do
					h.part.Color = h.color:Lerp(white, flash * 0.85)
				end
			end
			local bump = Pose.bump(since)
			if math.abs(bump) > 0.01 or not resting then
				resting = math.abs(bump) <= 0.01
				local frame = origin * CF(0, if resting then 0 else bump * 0.75, 0)
				for _, h in crown do
					Batch.push(h.part, frame * h.at)
				end
			end
			if view.interval <= Pose.NEAR then
				move(view, flash)
			end
		end,
	}
end

function Rig.helpers(model: Instance, pivot: CFrame): Rig
	local homes = snapshot(model, pivot)
	local sides: { { body: { Home }, pupils: { Home }, paws: { Home }, blink: (number) -> boolean, seed: number } } = {}
	for i, left in { true, false } do
		local body, pupils, paws, eyes = {}, {}, {}, {}
		for _, h in homes do
			if (h.at.X < 0) == left and h.part.Name ~= "Stand" then
				local name = h.part.Name
				if name == "Pupil" then
					table.insert(pupils, h)
				elseif name == "Paw" then
					table.insert(paws, h)
				else
					table.insert(body, h)
					if name == "Eye" then
						table.insert(eyes, h)
					end
				end
			end
		end
		local skin = white
		for _, h in body do
			if h.part.Name == "Helper" then
				skin = h.color:Lerp(Color3.new(), 0.15)
			end
		end
		sides[i] = { body = body, pupils = pupils, paws = paws, blink = blinker(eyes, skin, 20 + i), seed = i * 1.9 }
	end
	return {
		restore = restorer(homes),
		update = function(view)
			if view.interval > Pose.NEAR then
				return
			end
			for _, side in sides do
				local t = view.now * 3.4 + side.seed
				local frame = pivot * CF(0, math.abs(math.sin(t)) * 0.45, 0)
				local tucked = if side.blink(view.now) then frame * CF(0, 0, -0.7) else frame
				for _, h in side.body do
					Batch.push(h.part, frame * h.at)
				end
				for _, h in side.pupils do
					Batch.push(h.part, tucked * h.at)
				end
				for i, h in side.paws do
					Batch.push(h.part, frame * CF(0, 0.5 * math.sin(t * 2 + i * math.pi), 0.2) * h.at)
				end
			end
		end,
	}
end

-- Anything else that only has FactoryMotion parts, for example the chimney.
function Rig.plain(model: Instance, pivot: CFrame): Rig?
	local homes = {}
	for _, h in snapshot(model, pivot) do
		if h.part:GetAttribute("FactoryMotion") ~= nil then
			table.insert(homes, h)
		end
	end
	if #homes == 0 then
		return nil
	end
	local move = motions(homes)
	return {
		restore = restorer(homes),
		update = function(view)
			if view.interval < 0.1 then
				move(view, 0)
			end
		end,
	}
end

function Rig.spit(pivot: CFrame, spec: Line.Machine)
	local mouth = pivot * V(spec.x, 2.9, -1.7)
	local out = pivot.LookVector * -1
	for side = -1, 1, 2 do
		Pool.puff(mouth, out * 2.2 + pivot.RightVector * side * 1.6 + V(0, 1.8, 0), 0.7, steam, 0.5, 0.25)
	end
end

return Rig
