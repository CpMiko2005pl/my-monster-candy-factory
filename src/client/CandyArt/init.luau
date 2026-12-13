--!strict
-- Turns Recipes into parts. create() is for anyone who wants one finished candy; layer() feeds the belt pool.
local Recipes = require(script.Recipes)

export type Piece = { part: Part, offset: CFrame }
local CandyArt = {
	flavors = Recipes.flavors,
	upgrades = Recipes.upgrades,
	flavor = Recipes.flavor,
	upgrade = Recipes.upgrade,
}
local shapes = {
	egg = Enum.PartType.Block,
	ball = Enum.PartType.Ball,
	block = Enum.PartType.Block,
	disc = Enum.PartType.Cylinder,
}

local function solid(s: Recipes.Solid, name: string): Piece
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Shape = shapes[s.shape]
	p.Size = Vector3.new(table.unpack(s.size))
	p.Color = Color3.fromHex(s.color)
	p.Material = if s.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if s.shape == "egg" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	local turn = s.turn or { 0, 0, 0 }
	return {
		part = p,
		offset = CFrame.new(table.unpack(s.at))
			* CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3])),
	}
end

function CandyArt.layer(flavor: string, layer: string, lite: boolean?): { Piece }
	local out = {}
	for i, s in Recipes.layer(flavor, layer, lite) do
		out[i] = solid(s, layer)
	end
	return out
end

-- Anchored model standing on its pivot. Move it with PivotTo, resize it with ScaleTo.
function CandyArt.create(flavorId: string, upgrades: { string }?): Model
	local flavor = Recipes.flavor(flavorId)
	assert(flavor, "Unknown candy flavor: " .. flavorId)
	local model = Instance.new("Model")
	model.Name = "Candy_" .. flavor
	local wanted: { [string]: boolean } = { base = true }
	for _, id in upgrades or {} do
		local upgrade = Recipes.upgrade(id)
		assert(upgrade, "Unknown candy upgrade: " .. id)
		wanted[upgrade] = true
	end
	for _, layer in { "base", table.unpack(Recipes.upgrades) } do
		if wanted[layer] then
			for _, piece in CandyArt.layer(flavor, layer) do
				piece.part.CFrame = piece.offset
				piece.part.Parent = model
			end
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

return CandyArt
