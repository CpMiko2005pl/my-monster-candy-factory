--!strict
-- Tiny helper monsters for the plot dressing: 8 parts each, built once and only moved afterwards.
-- They are pure picture: the server never sees them and they earn nothing. See docs/START.md.
local Layout = require(script.Parent.Layout)

export type Piece = { part: Part, offset: CFrame, held: boolean }
export type Helper = {
	pieces: { Piece },
	route: { Layout.Point },
	offset: number, -- desyncs helpers that share a route shape
}

local V = Vector3.new
local CREAM = Color3.fromHex("FFF1DC")
local NAVY = Color3.fromHex("2A2350")

-- body colour, hat colour and what the helper carries, one set per route
local LOOKS = {
	{ body = "FF6FB5", hat = "FFF1DC", held = "FF4075" }, -- carrier with a strawberry candy
	{ body = "5FE3B4", hat = "FFCA44", held = "FFCA44" }, -- gardener with a golden drop
	{ body = "965AEB", hat = "FF6FB5", held = "5FE3B4" }, -- greeter with a mint candy
}

local function part(parent: Model, name: string, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Shape = shape or Enum.PartType.Ball
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local Helpers = {}

-- routeIndex picks the patrol and the colours; `slot` desyncs copies on neighbouring plots.
function Helpers.create(parent: Model, routeIndex: number, slot: number): Helper
	local look = LOOKS[(routeIndex - 1) % #LOOKS + 1]
	local body, hat, held = Color3.fromHex(look.body), Color3.fromHex(look.hat), Color3.fromHex(look.held)
	local model = Instance.new("Model")
	model.Name = "Helper"
	model.Parent = parent
	local pieces: { Piece } = {}
	local function add(name: string, size: Vector3, color: Color3, at: Vector3, isHeld: boolean?)
		table.insert(pieces, { part = part(model, name, size, color), offset = CFrame.new(at), held = isHeld == true })
	end
	add("Body", V(1.7, 1.7, 1.7), body, V(0, 1.05, 0))
	add("Belly", V(1.05, 1.05, 1.05), CREAM, V(0, 0.82, -0.52))
	for _, side in { -1, 1 } do
		add("Eye", V(0.44, 0.44, 0.44), CREAM, V(side * 0.38, 1.38, -0.7))
		add("Pupil", V(0.2, 0.2, 0.2), NAVY, V(side * 0.38, 1.38, -0.9))
	end
	add("Held", V(0.55, 0.55, 0.55), held, V(0.78, 0.78, -0.62), true)
	local cap = part(model, "Hat", V(0.18, 1.15, 1.15), hat, Enum.PartType.Cylinder)
	table.insert(
		pieces,
		{ part = cap, offset = CFrame.new(0, 1.98, 0) * CFrame.Angles(0, 0, math.pi / 2), held = false }
	)
	return {
		pieces = pieces,
		route = Layout.routes[(routeIndex - 1) % #Layout.routes + 1],
		offset = slot * 7.31 + routeIndex * 3.17,
	}
end

-- Fills `parts`/`frames` for one BulkMoveTo. The held item dips while the helper is busy at a stop.
function Helpers.pose(helper: Helper, pivot: CFrame, now: number, parts: { BasePart }, frames: { CFrame })
	local x, z, yaw, busy = Layout.onRoute(helper.route, now + helper.offset)
	local t = now + helper.offset
	local origin = pivot * CFrame.new(x, 0.42 + Layout.bob(t, busy), z) * CFrame.Angles(0, yaw, 0)
	local dip = if busy then -0.22 * (0.5 + 0.5 * math.sin(t * 3.2)) else 0
	for _, piece in helper.pieces do
		table.insert(parts, piece.part)
		local cf = origin * piece.offset
		if piece.held and dip ~= 0 then
			cf = cf * CFrame.new(0, dip, 0)
		end
		table.insert(frames, cf)
	end
end

function Helpers.setVisible(helper: Helper, visible: boolean)
	local target = if visible then 0 else 1
	for _, piece in helper.pieces do
		if piece.part.Transparency ~= target then
			piece.part.Transparency = target
		end
	end
end

return Helpers
