--!strict
local themes = require(game:GetService("ReplicatedStorage").Shared.ThemeConfig)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local hex = Color3.fromHex
local vertical, front = A(0, 0, math.pi / 2), A(0, math.pi / 2, 0)
local gold, leaf = hex("FFCA44"), hex("50C85D")
local flavors: { [string]: { x: number, color: string } } = {
	strawberry_machine = { x = -21, color = "FF4075" },
	lime_machine = { x = -15, color = "B7EA50" },
	chili_machine = { x = -9, color = "FF504B" },
	fizzy_machine = { x = -3, color = "55CDFF" },
	mint_machine = { x = 3, color = "5FE3B4" },
	jelly_machine = { x = 9, color = "FF8F46" },
	thunder_machine = { x = 15, color = "FFCA44" },
	galaxy_machine = { x = 21, color = "965AEB" },
}
local gates: { [string]: number } =
	{ sugar_glazer = -14, sprinkle_shaker = -6, choco_waterfall = 1, gift_wrapper = 9, rainbow_glaze = 17 }
local windows: { [string]: number } = { serving_window = 0, second_window = -8, royal_window = -16 }
local FactoryArt = {}

function FactoryArt.build(purchaseId: string, model: Model, cframe: CFrame, themeId: string?)
	local theme = themes[themeId or "default"] or themes.default
	local colors = theme.colors
	local ink, shell, stripe, light, glow, trim =
		hex(colors.ink), hex(colors.shell), hex(colors.stripe), hex(colors.light), hex(colors.glow), hex(colors.trim)
	local origin = cframe
	local function part(
		name: string,
		pos: Vector3,
		size: Vector3,
		color: Color3,
		rotation: CFrame?,
		shape: Enum.PartType?,
		neon: boolean?
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.Color = color
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.CFrame = origin * CF(pos) * (rotation or CFrame.identity)
		p.Parent = model
		return p
	end
	local function orb(name: string, pos: Vector3, d: number, color: Color3, neon: boolean?)
		return part(name, pos, V(d, d, d), color, nil, Enum.PartType.Ball, neon)
	end
	local function drum(
		name: string,
		pos: Vector3,
		h: number,
		d: number,
		color: Color3,
		rotation: CFrame?,
		neon: boolean?
	)
		return part(name, pos, V(h, d, d), color, rotation or vertical, Enum.PartType.Cylinder, neon)
	end
	local function charm(pos: Vector3, s: number)
		local motif = theme.motif
		if motif == "Crystal" then
			for i = -1, 1 do
				part(
					"Shard",
					pos + V(i * 0.57, -math.abs(i) * 0.21, 0) * s,
					V(0.52, 1.55, 0.52) * s,
					glow,
					A(0, 0, -i * 0.45) * A(0, 0.78, 0)
				)
			end
		elseif motif == "Ghost" then
			orb("Ghost", pos, 1.65 * s, glow)
			for _, i in { -1, 1 } do
				orb("Eye", pos + V(i * 0.3, 0.05, 0.74) * s, 0.3 * s, ink)
			end
		elseif motif == "Planet" then
			orb("Planet", pos, 1.6 * s, trim)
			drum("Orbit", pos, 0.13 * s, 2.4 * s, glow, A(0.22, 0, 1.95), true)
			orb("Moon", pos + V(0.85, 0.76, 0) * s, 0.42 * s, light)
		else
			orb("Bonbon", pos, 1.55 * s, stripe)
			for _, i in { -1, 1 } do
				part("Twist", pos + V(i * 0.93, 0, 0) * s, V(0.67, 0.87, 0.82) * s, trim, A(0.78, 0, 0.24 * i))
			end
		end
	end

	local flavor = flavors[purchaseId]
	local gate = gates[purchaseId]
	local window = windows[purchaseId]
	if flavor then
		origin = cframe * CF(flavor.x, 0, -6)
		local fruit = hex(flavor.color)
		drum("Boot", V(0, 0.95, 0), 1.05, 4.35, ink)
		drum("Power", V(0, 1.51, 0), 0.24, 4.15, glow, nil, true)
		drum("Vat", V(0, 3.55, 0), 4, 4, fruit)
		drum("Collar", V(0, 5.63, 0), 0.52, 4.4, light)
		drum("Cap", V(0, 6, 0), 0.34, 3.85, shell)
		drum("Chute", V(0, 2.8, 2.63), 2.6, 2.2, light, front)
		drum("Mouth", V(0, 2.8, 3.96), 0.13, 1.65, ink, front)
		for _, i in { -1, 1 } do
			orb("Eye", V(0.76 * i, 4.6, 1.79), 1.02, light)
			orb("Pupil", V(0.76 * i, 4.6, 2.18), 0.56, ink)
			orb("Gleam", V(0.76 * i - 0.09, 4.7, 2.42), 0.17, light)
		end
		orb("Fizz", V(-1.45, 8.95, 0), 0.53, glow, true):SetAttribute("FactoryMotion", theme.effect)
		if purchaseId == "strawberry_machine" then
			orb("Berry", V(0, 7.53, 0), 3.35, fruit)
			for i = -1, 1 do
				drum("Leaf", V(i * 0.58, 9.17, 0), 0.39, 1.25, leaf, A(0, 0, 1.57 + i * 0.49))
				orb("Seed", V(i * 0.76, 7.48 + math.abs(i) * 0.43, if i == 0 then 1.65 else 1.42), 0.34, gold)
			end
		elseif purchaseId == "lime_machine" then
			drum("Rind", V(0, 7.9, 0), 1.7, 3.9, leaf, front)
			drum("Pith", V(0, 7.9, 0.84), 0.19, 3.65, light, front)
			drum("Juice", V(0, 7.9, 0.95), 0.12, 3.27, fruit, front)
			for i = 0, 2 do
				part("Slice", V(0, 7.9, 1.03), V(0.14, 3.35, 0.1), light, A(0, 0, i * math.pi / 3))
			end
		elseif purchaseId == "chili_machine" then
			orb("Pepper", V(-0.52, 8, 0), 2.45, fruit)
			orb("Curve", V(0.29, 7.17, 0), 1.83, fruit)
			orb("Tip", V(1.13, 6.77, 0), 1.18, fruit)
			drum("Stem", V(-0.85, 9.43, 0), 1.21, 0.56, leaf, A(0, 0, 1.14))
			drum("Calyx", V(-0.59, 9.01, 0), 0.36, 1.52, leaf)
		elseif purchaseId == "fizzy_machine" then
			drum("Can", V(0, 7.55, 0), 2.9, 2.68, fruit)
			for _, y in { 6.33, 8.94 } do
				drum("Seal", V(0, y, 0), 0.28, 2.79, light)
			end
			drum("Straw", V(0.59, 9.43, 0), 1.46, 0.38, stripe, A(0, 0, 1.14))
			for i = 0, 2 do
				orb("Soda", V(0.46 * math.cos(i * 3), 6.95 + i * 0.6, 1.23), 0.63 - i * 0.1, light)
			end
		elseif purchaseId == "mint_machine" then
			part("Ice", V(0, 7.6, 0), V(2.7, 2.7, 2.7), hex("A0F5FF"), A(0, 0.37, 0))
			for _, i in { -1, 1 } do
				drum("Mint", V(0.71 * i, 9.13, 0), 0.48, 1.72, fruit, A(0, 0, 1.57 + i * 0.64))
			end
			for i = 0, 2 do
				part("Frost", V(0, 7.57, 1.56), V(0.18, 1.87, 0.17), light, A(0, 0, i * math.pi / 3))
			end
		elseif purchaseId == "jelly_machine" then
			drum("Plate", V(0, 6.33, 0), 0.33, 4, light)
			for i = 0, 5 do
				local a = i * math.pi / 3
				drum("Flute", V(math.sin(a), 7.42, math.cos(a)), 2, 1.58, fruit, A(0, 0, 1.57 + math.sin(a) * 0.14))
			end
			orb("Cherry", V(0, 8.68, 0), 1.34, hex("FF3167"))
		elseif purchaseId == "thunder_machine" then
			orb("Cloud", V(0, 7.8, 0), 3.47, ink)
			for _, i in { -1, 1 } do
				part("Bolt", V(-0.27 * i, 7.84 + i * 0.74, 1.68), V(0.79, 2, 0.48), gold, A(0, 0, -0.55))
			end
			part("Flash", V(0, 7.84, 1.7), V(2, 0.52, 0.52), gold)
		else
			orb("Cosmos", V(0, 7.74, 0), 3.55, fruit)
			drum("Rings", V(0, 7.74, 0), 0.22, 4.75, trim, A(0.24, 0, 1.95))
			orb("Moon", V(1.5, 9.23, 0), 0.9, light)
		end
	elseif gate then
		origin = cframe * CF(gate, 0, 0)
		local chocolate = hex("83402F")
		local color = if gate == 1
			then chocolate
			elseif gate == -14 then glow
			elseif gate == 9 then shell
			elseif gate == 17 then gold
			else stripe
		drum("Socket", V(0, 0.82, 2.61), 0.83, 1.18, ink)
		drum("Arm", V(0, 2.89, 2.61), 3.7, 0.78, color)
		drum("Barrel", V(0, 4.62, 0.29), 5.46, 1.39, color, front)
		drum("Wheel", V(0, 4.62, 3.04), 0.26, 1.53, ink, front)
		part("Rotor", V(0, 4.62, 3.22), V(1.13, 0.37, 0.22), glow, nil, nil, true):SetAttribute("FactoryMotion", "Spin")
		if gate == 9 then
			part("Parcel", V(0, 5.47, 0), V(2.27, 2.21, 2.75), shell)
			part("Ribbon", V(0, 5.47, 0), V(0.54, 2.33, 2.83), gold)
			for _, i in { -1, 1 } do
				drum("Bow", V(i * 0.52, 6.85, 0), 0.51, 1.17, stripe, front)
			end
		elseif gate == -6 then
			drum("Shaker", V(0, 5.98, 0), 2.02, 2.12, light)
			drum("Lid", V(0, 7, 0), 0.38, 2.28, stripe)
			for i = -1, 1 do
				part(
					"Sprinkle",
					V(i * 0.57, 6, 0.99 - math.abs(i) * 0.12),
					V(0.23, 0.82, 0.22),
					({ trim, shell, glow })[i + 2],
					A(0, 0, i * 0.47)
				)
			end
		elseif gate == 1 then
			for i = 0, 2 do
				drum("Cascade", V(0, 5.44 + i * 0.72, 0), 0.81, 3.26 - i * 0.86, chocolate)
				drum("Fondant", V(0, 5.71 + i * 0.72, 0), 0.21, 3.35 - i * 0.86, hex("D88A55"))
			end
		elseif gate == 17 then
			drum("Reservoir", V(0, 5.21, -0.12), 3, 3.53, shell, front)
			for i, hue in { hex("FF506B"), gold, hex("52ED9A"), hex("54B6FF"), hex("9752F1") } do
				drum("Rainbow", V(0, 5.21, 1.35 + i * 0.09), 0.16, 4.27 - i * 0.62, hue, front)
			end
		else
			charm(V(0, 6.12, 0), 1.25)
		end
		for i = -1, 1 do
			orb("Glaze", V(0, 3.69 + math.abs(i) * 0.17, i * 1.14), 0.75, if gate == 1 then chocolate else light):SetAttribute(
				"FactoryMotion",
				"Drip"
			)
		end
	elseif window then
		origin = cframe * CF(24, 0, window)
		local color = if window == 0 then stripe elseif window == -8 then glow else gold
		local width = if window == -8 then 2.96 else 5
		local offset = if window == -8 then 1.06 else 0
		part("Counter", V(offset, 1.53, 0), V(width, 2.23, 6), color)
		part("Shelf", V(offset, 2.86, 0), V(width + 0.24, 0.48, 6.7), light)
		for _, i in { -1, 1 } do
			drum("Post", V(0, 5.27, i * 2.7), 4.56, 0.54, ink)
		end
		for i = -3, 3 do
			drum("Awning", V(offset, 7.56, i), width + 0.38, 1.13, if i % 2 == 0 then light else color, CFrame.identity)
		end
		charm(V(offset, 8.94, 0), 1.34)
		if window == -16 then
			for i = -1, 1 do
				part("Crown", V(0, 8.68, i * 2.07), V(1.54, 1.54, 1.54), gold, A(0.78, 0, 0))
			end
		end
	elseif purchaseId == "striped_walls" then
		for x = -27, 27, 3 do
			part("Stripe", V(x, 5.42, -18), V(3, 10, 1), if x % 2 == 0 then stripe else light)
		end
		part("Skirting", V(0, 1, -17.4), V(57, 1.2, 0.46), shell)
	elseif purchaseId == "neon_roof" then
		part("Roof", V(0, 11, -11), V(58, 1.2, 16), ink)
		part("Neon", V(0, 10.94, -2.94), V(58, 0.28, 0.34), glow, nil, nil, true)
		for _, i in { -1, 1 } do
			for j = 0, 4 do
				local pos = V(i * (11.7 + j * 3.84), 11.93, -3.95)
				if theme.motif == "Crystal" then
					part("Ice", pos, V(2.55, 2.55, 2), if j % 2 == 0 then light else stripe, A(0, 0, 0.785))
				else
					drum("Scallop", pos, 2, 3.78, if j % 2 == 0 then stripe else shell, front)
				end
			end
			charm(V(i * 22, 14.55, -6), 2.7)
		end
		part("Border", V(0, 13.74, -3), V(20, 5.38, 1.4), trim)
		local sign = part("Sign", V(0, 13.74, -2.76), V(19.42, 4.83, 1.24), shell)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.CanvasSize = Vector2.new(416, 104)
		gui.Parent = sign
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.TextColor3 = light
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = "CANDY"
		label.Parent = gui
	elseif purchaseId == "upper_floor" then
		part("Loft", V(0, 14, -12), V(38, 5, 9), stripe)
		part("Cornice", V(0, 16.57, -12), V(39, 0.83, 10), shell)
		for x = -16, 16, 4 do
			drum("Pane", V(x, 14, -7.42), 0.34, 2.89, light, front)
		end
		for i = -1, 1 do
			charm(V(i * 8, 18.55, -12), 2.28)
		end
	elseif purchaseId == "helper_monsters" then
		for _, x in { -26, 27 } do
			origin = cframe * CF(x, 0, 5)
			drum("Stand", V(0, 0.98, 0), 1, 3.92, shell)
			orb("Helper", V(0, 3, 0), 3.32, if x < 0 then stripe else glow)
			for _, i in { -1, 1 } do
				orb("Paw", V(i * 1.56, 2.71 + i * 0.45, 0.45), 0.91, light)
				orb("Ear", V(i * 1.22, 4.1, 0), 1.15, trim)
				orb("Eye", V(i * 0.61, 3.23, 1.44), 0.97, light)
				orb("Pupil", V(i * 0.61, 3.22, 1.84), 0.49, ink)
			end
			drum("Toque", V(0, 4.7, 0), 0.7, 1.8, light)
			for j = -1, 1 do
				orb("Puff", V(j * 0.73, 5.23 - 0.13 * math.abs(j), 0), 1.27, light)
			end
			orb("Mouth", V(0, 2.46, 1.53), 0.52, ink)
		end
	elseif purchaseId == "candy_garden" then
		for z = -13, 7, 5 do
			local y = if z % 2 == 0 then 7 else 5
			drum("Stick", V(-28, y / 2, z), y, 0.46, light)
			charm(V(-28, y, z), 1.76)
		end
	elseif purchaseId == "turbo_belts" then
		for _, z in { -2, 2 } do
			part("Rail", V(-1, 1.8, z), V(44, 0.3, 0.2), glow, nil, nil, true)
		end
		for _, x in { -20, -10, -2, 5, 13, 19 } do
			for _, i in { -1, 1 } do
				part("Boost", V(x, 1.12 + i * 0.22, 2.04), V(0.87, 0.26, 0.12), trim, A(0, 0, -i * 0.58))
			end
		end
	elseif purchaseId == "golden_chimney" or purchaseId == "castle_tower" then
		local chimney = purchaseId == "golden_chimney"
		local h = if chimney then 23 else 21
		origin = cframe * CF(if chimney then 16 else -23, 0, -14)
		local color = if chimney then gold else shell
		drum("Tower", V(0, h / 2, 0), h, 5, color)
		for y = 3, h, 5 do
			drum("Band", V(0, y, 0), 0.82, 5.34, light)
		end
		drum("Rim", V(0, h, 0), 1.64, 6.58, ink)
		drum("Line", V(0, h + 0.66, 0), 0.36, 6.7, glow, nil, true)
		if chimney then
			for i = 1, 3 do
				orb("Steam", V(i * 0.87 - 1, h + i * 2.68, 0), 4.52 - i * 0.79, if i == 2 then glow else light):SetAttribute(
					"FactoryMotion",
					theme.effect
				)
			end
		else
			for i = 0, 5 do
				local a = i * math.pi / 3
				part(
					"Battlement",
					V(math.sin(a) * 2.65, h + 1.41, math.cos(a) * 2.65),
					V(1.55, 1.46, 1.17),
					stripe,
					A(0, a, 0)
				)
			end
			charm(V(0, h + 3.46, 0), 3.44)
		end
	else
		error("Unknown factory purchase: " .. purchaseId)
	end
end
return FactoryArt
