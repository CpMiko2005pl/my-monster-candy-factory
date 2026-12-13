--!strict
-- Runs model builders of the second world outside Studio: real Instances from Lune, files instead of ModuleScripts.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Stage = {}
local roots = { ReplicatedStorage = "src", Shared = "src/shared" }
local cache: { [string]: any } = {}
-- Set by the caller: builders parent what they make to "workspace".
local here: any = nil

local function node(path: string): any
	return setmetatable({ path = path }, {
		__index = function(_, key: string): any
			if key == "Parent" then
				return node((string.gsub(path, "/[^/]+$", "")))
			elseif path == "src" and key == "Shared" then
				return node(roots.Shared)
			end
			return node(path .. "/" .. key)
		end,
	})
end

local game = {}
function game.GetService(_: any, name: string): any
	return if roots[name] then node(roots[name]) else {}
end

function Stage.require(target: any): any
	local path: string = if type(target) == "string" then target else target.path
	if cache[path] then
		return cache[path]
	end
	local result
	if fs.isFile(path .. ".json") then
		result = serde.decode("json", fs.readFile(path .. ".json"))
	else
		local file = if fs.isFile(path .. ".luau") then path .. ".luau" else path .. "/init.luau"
		local environment = setmetatable({
			script = node(path),
			game = game,
			require = Stage.require,
			workspace = here,
			Instance = roblox.Instance,
			Vector3 = roblox.Vector3,
			Vector2 = roblox.Vector2,
			CFrame = roblox.CFrame,
			Color3 = roblox.Color3,
			UDim2 = roblox.UDim2,
			ColorSequence = roblox.ColorSequence,
			NumberSequence = roblox.NumberSequence,
			NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
			Enum = roblox.Enum,
		}, { __index = getfenv() })
		result = luau.load(fs.readFile(file), { debugName = file, environment = environment :: any })()
	end
	cache[path] = result
	return result
end

-- Every part below `root`, as plain numbers: shape, size, position and the three axes, colour, transparency, neon.
function Stage.parts(root: any): { any }
	local out = {}
	for _, p in root:GetDescendants() do
		if p.ClassName == "Part" then
			local mesh = p:FindFirstChildOfClass("SpecialMesh")
			local cf = p.CFrame
			table.insert(out, {
				name = p.Name,
				shape = if mesh then "blob" else p.Shape.Name,
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				cf = { cf:GetComponents() },
				color = { p.Color.R, p.Color.G, p.Color.B },
				clear = p.Transparency,
				neon = p.Material.Name == "Neon",
				solid = p.CanCollide,
				shadow = p.CastShadow,
			})
		end
	end
	return out
end

function Stage.workspace(root: any)
	here = root
	table.clear(cache)
end

Stage.roblox = roblox
return Stage
