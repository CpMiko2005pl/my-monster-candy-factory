-- Ice monsters and pets: data, part budget and the real Monsters/Pets modules with the ice creatures plugged in.
-- Monsters, Pets and PetConfig are not edited: the plug-in lines are inserted into their source text in memory.
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local game = roblox.Instance.new("DataModel")
local workspace = game:GetService("Workspace")
local cam = roblox.Instance.new("Camera")
cam.Parent = workspace
local handlers = {}
roblox.implementProperty("RunService", "PreRender", function()
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
	}
end)
roblox.implementMethod("Workspace", "BulkMoveTo", function(_, ps, cs)
	for i, p in ps do
		p.CFrame = cs[i]
	end
end)
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
for _, class in { "ReplicatedStorage", "Folder" } do
	roblox.implementMethod(class, "WaitForChild", function(self, name)
		return assert(self:FindFirstChild(name), "missing " .. name)
	end)
end

local seed = 7
local function nextRandom()
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local Random = {
	new = function()
		local r = {}
		function r:NextNumber(a, b)
			a = a or 0
			b = b or 1
			return a + (b - a) * nextRandom()
		end
		function r:NextInteger(a, b)
			return a + math.floor(nextRandom() * (b - a + 1))
		end
		function r:NextUnitVector()
			return roblox.Vector3.new(0, 1, 0)
		end
		return r
	end,
}

local paths, kinds = {}, {}
local function mount(parent, dir)
	for _, name in fs.readDir(dir) do
		local full = dir .. "/" .. name
		if fs.isDir(full) then
			local init = full .. "/init.luau"
			local inst = roblox.Instance.new(fs.isFile(init) and "ModuleScript" or "Folder")
			inst.Name = name
			inst.Parent = parent
			if fs.isFile(init) then
				paths[inst] = init
			end
			mount(inst, full)
		elseif name:match("%.luau$") and name ~= "init.luau" and not name:match("^init%.client") then
			local inst = roblox.Instance.new("ModuleScript")
			inst.Name = name:gsub("%.luau$", "")
			inst.Parent = parent
			paths[inst] = full
		elseif name:match("%.json$") then
			local inst = roblox.Instance.new("ModuleScript")
			inst.Name = name:gsub("%.json$", "")
			inst.Parent = parent
			paths[inst] = full
		end
	end
end
local rs = game:GetService("ReplicatedStorage")
local shared = roblox.Instance.new("Folder")
shared.Name = "Shared"
shared.Parent = rs
mount(shared, "src/shared")
local client = roblox.Instance.new("Folder")
client.Name = "Client"
client.Parent = workspace
for _, name in { "Monsters", "Pets", "Worlds" } do
	local dir = "src/client/" .. name
	if name == "Worlds" then
		local f = roblox.Instance.new("Folder")
		f.Name = name
		f.Parent = client
		mount(f, dir)
	else
		local inst = roblox.Instance.new("ModuleScript")
		inst.Name = name
		inst.Parent = client
		paths[inst] = dir .. "/init.luau"
		mount(inst, dir)
	end
end
local quality = roblox.Instance.new("ModuleScript")
quality.Name = "Quality"
quality.Parent = client
paths[quality] = "stub"

-- The only lines the owners of Monsters, Pets and PetConfig would add themselves.
local patches = {
	["src/client/Monsters/init.luau"] = function(s)
		local a, n = s:gsub(
			"\nlocal monsters: { Monster } = {}",
			"\nrequire(script.Parent.Worlds.Ice.Creatures).register(speciesById)%0"
		)
		assert(n == 1, "patch Monsters")
		return a
	end,
	["src/client/Pets/Extras.luau"] = function(s)
		local a, n = s:gsub("\nreturn build", "\nrequire(script.Parent.Parent.Worlds.Ice.Creatures).extras(build)%0")
		assert(n == 1, "patch Extras")
		return a
	end,
	["src/shared/PetConfig.luau"] = function(s)
		local add = '\tpet("waddles", "Waddles", "purchases", 5, "fish", 0.6),\n\tpet("flurry", "Flurry", "rebirths", 1, "cocoa", 0.6),\n'
			.. '\tpet("yetiti", "Yetiti", "pages", 6, "earmuffs", 0.46),\n\tpet("jingle", "Jingle", "rebirths", 3, "lantern", 0.47),\n'
		local a, n = s:gsub('(\tpet%("twinkle"[^\n]*\n)', "%1" .. add)
		assert(n == 1, "patch PetConfig")
		return a
	end,
}

local warnings = {}
local cache = {
	[quality] = {
		level = 3,
		interval = function()
			return 0
		end,
	},
}
local req
local base = {
	game = game,
	workspace = workspace,
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	NumberRange = roblox.NumberRange,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Enum = roblox.Enum,
	Random = Random,
	math = math,
	table = table,
	string = string,
	os = os,
	print = print,
	error = error,
	assert = assert,
	typeof = typeof,
	type = type,
	pairs = pairs,
	ipairs = ipairs,
	next = next,
	select = select,
	tostring = tostring,
	tonumber = tonumber,
	setmetatable = setmetatable,
	getmetatable = getmetatable,
	pcall = pcall,
	rawget = rawget,
	rawset = rawset,
	bit32 = bit32,
	task = { spawn = function() end, defer = function() end, wait = function() end },
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
}
function req(mod)
	if cache[mod] ~= nil then
		return cache[mod]
	end
	local path = assert(paths[mod], "no path for " .. mod:GetFullName())
	local result
	if path:match("%.json$") then
		result = serde.decode("json", fs.readFile(path))
	else
		local src = fs.readFile(path)
		if patches[path] then
			src = patches[path](src)
		end
		local env = { script = mod, require = req }
		for k, v in base do
			env[k] = v
		end
		result = luau.load(src, { debugName = path, environment = env })()
	end
	cache[mod] = result
	return result
end

local Monsters = req(client.Monsters)
local Creatures = req(client.Worlds.Ice.Creatures)
local Rig = req(client.Pets.Rig)
local Motion = req(client.Pets.Motion)
local PetConfig = req(shared.PetConfig)
local Species = req(shared.MonsterSpecies)
local Shapes = req(client.Monsters.Shapes)
local World = req(shared.Worlds.Ice.World)
local data = req(shared.Worlds.Ice.Monsters)
local Extras = req(client.Pets.Extras)

local hex = "^#%x%x%x%x%x%x$"
local function step(seconds: number)
	for _ = 1, math.floor(seconds * 60) do
		for _, h in handlers do
			h(1 / 60)
		end
	end
end

-- 1. data: 12 species on 2 pages of 6, names in both languages, nothing clashes with the first world
assert(#data.species == 12 and #Creatures.list == 12, "12 ice monsters")
local ids, details = {}, {}
for _, s in Species.list do
	ids[s.id] = true
	details[s.detail] = true
end
local bodies = {
	round = true,
	tall = true,
	wide = true,
	small = true,
	stack = true,
	egg = true,
	lean = true,
	owl = true,
	hulk = true,
}
local slots = {}
for i, s in data.species do
	assert(s.id:match("^[a-z_]+$") and not ids[s.id], "new id " .. s.id)
	ids[s.id] = true
	assert(type(s.name.en) == "string" and s.name.en:match("^%u[%a ]+$"), "English name " .. s.id)
	assert(type(s.name.pl) == "string" and #s.name.pl >= 3 and s.name.pl:sub(1, 1) ~= " ", "Polish name " .. s.id)
	assert(s.page == math.ceil(i / 6) and s.slot == (i - 1) % 6 + 1, "album order " .. s.id)
	assert(not slots[s.page * 10 + s.slot], "slot " .. s.id)
	slots[s.page * 10 + s.slot] = true
	assert(bodies[s.body], "body " .. s.id)
	assert(s.eyes >= 1 and s.eyes <= 3 and s.eyes % 1 == 0, "eyes " .. s.id)
	assert(s.detail:match("^[a-z_]+$") and not details[s.detail], "new silhouette detail " .. s.id)
	details[s.detail] = true
	assert(Creatures.details[s.detail], "builder for " .. s.detail)
	for _, c in { s.bodyColor, s.bellyColor, s.accentColor } do
		assert(c:match(hex), "color " .. s.id)
	end
	local pl = Creatures.names[s.id].pl
	assert(pl == s.name.pl)
end
for i, s in World.album.species do
	assert(s.id == data.species[i].id, "World.json lists the same monsters in the same order: " .. i)
end
assert(#World.album.pages == 2)

-- 2. every monster builds in the real module: part budget, finite numbers, every first-world flavor
local handles, minParts, maxParts = {}, 99, 0
local origin = 0
for _, sp in Creatures.list do
	local h = Monsters.create(sp.id, workspace, roblox.CFrame.new(origin, 0, 0))
	origin += 8
	local n = 0
	for _, d in h.model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			local v = d.CFrame.Position
			assert(v.X == v.X and v.Y == v.Y and v.Z == v.Z, "NaN position " .. sp.id)
			assert(v.Y > -0.5 and v.Y < 12, "inside the height of a monster " .. sp.id .. " " .. d.Name .. " " .. v.Y)
		end
	end
	assert(n >= 17 and n <= 24, sp.id .. " has " .. n .. " parts, budget is 17-24")
	local shape = Shapes.shapes[sp.body]
	local expected = 12
		+ 3 * sp.eyes
		+ (if shape.head then 1 else 0)
		+ #Shapes.details[sp.detail](shape.head or shape.body, shape.body)
	assert(n == expected, sp.id .. " parts " .. n .. " vs counted " .. expected)
	minParts, maxParts = math.min(minParts, n), math.max(maxParts, n)
	assert(h.species == sp.id)
	table.insert(handles, h)
end
step(2)
for _, f in Monsters.flavors or {} do
	for _, h in handles do
		h:eat(f.id)
	end
	step(3.2)
end
for _, h in handles do
	h:idle()
end
step(1.5)
assert(Monsters.stats().effects == 0, "effects left behind")
for _, h in handles do
	for _, d in h.model:GetDescendants() do
		if d:IsA("SpecialMesh") then
			local s = d.Scale
			assert(s.X == s.X and s.Y == s.Y and s.Z == s.Z, "NaN scale " .. h.species)
		end
	end
	h:destroy()
end
step(0.2)
assert(Monsters.stats().monsters == 0)

-- 3. pets: four, on species of this world, with extras that do not reuse the old ones
assert(#data.pets == 4 and #World.pets == 4)
local seen = {}
for i, p in data.pets do
	assert(Creatures.names[p.id] and Creatures.names[p.id].pl, "pet is an ice monster " .. p.id)
	assert(World.pets[i].id == p.id, "World.json pets in the same order")
	assert(not seen[p.extra] and Extras[p.extra], "own extra " .. p.extra)
	seen[p.extra] = true
	local list = Extras[p.extra]()
	assert(#list >= 3 and #list <= 12, "extra size " .. p.extra)
	for _, e in list do
		assert(
			e.size.X > 0
				and e.size.Y > 0
				and e.size.Z > 0
				and (e.shape == "ball" or e.shape == "block" or e.shape == "cylinder")
		)
		assert(e.color:match(hex))
	end
	local cfg = assert(PetConfig.byId[p.id], "PetConfig entry " .. p.id)
	assert(cfg.extra == p.extra)
	local rig = Rig.new(p.id, Monsters)
	Rig.place(rig, roblox.CFrame.new(0, 0, 0), Motion.pose(Motion.new(0, 0, 1)))
	assert(#rig.pieces >= 20 and #rig.pieces <= 34, "pet parts " .. p.id .. " " .. #rig.pieces)
	rig.model:Destroy()
end
for _, old in { "scarf", "lollipop", "chef", "balloon", "cape", "tophat", "jetpack", "crown" } do
	assert(not seen[old], "old extra reused")
end

print(("worlds monsters ok: 12 monsters %d-%d parts, 4 pets"):format(minParts, maxParts))
