--!strict
-- Models of the 24 ice purchases. Same slots as the first factory (machines every 6 studs, gates over the belt, windows at
-- x = 24) and the same part names, so FactoryFx can move them without changes.
local Kit = require(game:GetService("ReplicatedStorage").Shared.Worlds.Ice.Kit)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local c = Kit.color
local glow, motion, shadow = Kit.glow, Kit.motion, Kit.shadow
export type Colors = { ink: Color3, shell: Color3, stripe: Color3, light: Color3, glow: Color3, trim: Color3 }

local machines: { [string]: { x: number, color: Color3 } } = {
	snowcone_machine = { x = -21, color = Color3.fromHex("FF5C8A") },
	cocoa_machine = { x = -15, color = Color3.fromHex("A65E3A") },
	pepper_machine = { x = -9, color = Color3.fromHex("F2B632") },
	icicle_machine = { x = -3, color = Color3.fromHex("4FB8FF") },
	penguin_machine = { x = 3, color = Color3.fromHex("52649E") },
	caramel_machine = { x = 9, color = Color3.fromHex("F08A3C") },
	aurora_machine = { x = 15, color = Color3.fromHex("3FD0A0") },
	truffle_machine = { x = 21, color = Color3.fromHex("8A6BE8") },
}

-- What sits on top of each machine, drawn around y = 7.7.
local toppers: { [string]: (Kit.Pen, Color3, Colors) -> () } = {
	snowcone_machine = function(pen, color, colors)
		pen.disc("Cone", V(0, 6.7, 0), 1.5, 2.1, colors.light)
		pen.disc("Rim", V(0, 7.5, 0), 0.5, 2.8, colors.trim)
		pen.blob("Shaved", V(0, 8.2, 0), V(3.2, 2.6, 3.2), color)
		pen.blob("Syrup", V(-0.2, 9.05, 0.2), V(2, 1.3, 2), color:Lerp(c.snow, 0.6))
		pen.disc("Spoon", V(1.05, 9.5, 0), 2.3, 0.34, colors.glow, "y", A(0, 0, -0.45))
	end,
	cocoa_machine = function(pen, _, colors)
		pen.disc("Handle", V(1.65, 7.45, 0), 0.5, 1.9, colors.stripe, "z")
		pen.disc("Mug", V(0, 7.5, 0), 2.5, 3.1, colors.stripe)
		pen.disc("Cocoa", V(0, 8.75, 0), 0.16, 2.7, c.cocoa)
		pen.block("Mallow", V(-0.5, 9.05, 0.3), V(1, 0.85, 1), c.snow, A(0.25, 0.5, 0.2))
		pen.block("Mallow", V(0.6, 9, -0.2), V(0.9, 0.8, 0.9), c.snow, A(-0.2, 0.1, -0.3))
	end,
	pepper_machine = function(pen, color, colors)
		pen.disc("Shaker", V(0, 7.4, 0), 2.6, 2.7, colors.light)
		pen.blob("Lid", V(0, 8.8, 0), V(2.9, 2.1, 2.9), c.night)
		for i = 0, 2 do
			pen.block("Crystal", V(0, 7.35, 1.35), V(0.3, 2, 0.24), color, A(0, 0, i * math.pi / 3))
		end
	end,
	icicle_machine = function(pen, color)
		pen.blob("Base", V(0, 6.4, 0), V(3.6, 1.2, 3.6), c.snow)
		for i, x in { 0, -1.05, 1.05 } do
			local p = pen.blob(
				"Icicle",
				V(x, if i == 1 then 8.3 else 7.4, 0.15),
				if i == 1 then V(1.6, 4.4, 1.6) else V(1.2, 3, 1.2),
				if i == 1 then c.ice else color:Lerp(c.snow, 0.35),
				A(0, 0, -x * 0.28)
			)
			p.Reflectance = 0.15
		end
	end,
	penguin_machine = function(pen)
		Kit.penguin(pen.at(CF(0, 6.2, 0)), 3.9, c.night)
	end,
	caramel_machine = function(pen, color)
		pen.ball("Ball", V(0, 7.9, 0), 3.3, color)
		pen.disc("Swirl", V(0, 7.9, 0), 0.6, 3.42, color:Lerp(c.snow, 0.55), "y", A(0.5, 0, 0.35))
		pen.disc("Swirl", V(0, 7.9, 0), 0.45, 3.46, c.cocoa, "y", A(-0.7, 0, -0.5))
		pen.blob("Snow", V(0, 9.35, 0), V(2.2, 0.9, 2.2), c.snow)
	end,
	aurora_machine = function(pen)
		pen.disc("Stick", V(0, 6.8, -0.1), 1.8, 0.5, c.snow)
		for i, ring in { c.mint, c.lilac, c.ice, c.berry } do
			pen.disc("Lolly", V(0, 8.7, 0), 0.7 + i * 0.14, 4.3 - i * 0.95, ring, "z")
		end
	end,
	truffle_machine = function(pen, color)
		pen.blob("Fluff", V(0, 7.7, 0), V(3.7, 3.3, 3.3), c.snow)
		pen.blob("Face", V(0, 7.6, 0.75), V(2.4, 2, 2.1), color:Lerp(c.ice, 0.55))
		for _, side in { -1, 1 } do
			pen.blob("Horn", V(side * 1.45, 9.15, 0), V(0.7, 1.9, 0.7), c.amber, A(0, 0, -side * 0.5))
		end
		for _, side in { -1, 1 } do
			pen.ball("Dot", V(side * 0.5, 7.85, 1.6), 0.5, c.night)
		end
	end,
}

local function machine(pen: Kit.Pen, id: string, colors: Colors)
	local info = machines[id]
	local at = pen.at(CF(info.x, 0, -6))
	-- A round body in a scarf and earmuffs: from far away it reads as "somebody dressed for the cold".
	at.blob("Drift", V(0, 0.6, 0.1), V(5.7, 1.5, 5), c.snow)
	shadow(at.disc("Vat", V(0, 3.4, 0), 4.6, 4.2, info.color))
	at.disc("Collar", V(0, 5.75, 0), 0.55, 4.5, colors.light)
	local scarf = if id == "cocoa_machine" or id == "snowcone_machine" then colors.shell else colors.stripe
	at.disc("Scarf", V(0, 1.95, 0), 0.9, 4.6, scarf)
	at.block("Scarf", V(-1.55, 1.15, 1.95), V(0.95, 1.7, 0.4), scarf, A(0, -0.6, 0.12))
	at.disc("Chute", V(0, 2.95, 2.5), 2.5, 2, colors.light, "z")
	at.disc("Mouth", V(0, 2.95, 3.78), 0.13, 1.5, colors.ink, "z")
	for _, side in { -1, 1 } do
		at.ball("Eye", V(0.76 * side, 4.75, 1.8), 1.05, colors.light)
		at.ball("Pupil", V(0.76 * side, 4.75, 2.2), 0.58, colors.ink)
		at.disc("Collar", V(2.2 * side, 4.6, 0), 0.8, 1.9, colors.glow, "x")
	end
	motion(at.ball("Flake", V(-1.6, 9.6, 0), 0.45, c.snow), "Snow")
	toppers[id](at, info.color, colors)
end

-- Common foot of the five gates, then something different above the belt.
local gates: { [string]: { x: number, draw: (Kit.Pen, Colors) -> () } } = {
	snow_duster = {
		x = -14,
		draw = function(pen, colors)
			pen.blob("Barrel", V(0, 5.3, 0), V(3.4, 2.4, 4), colors.light)
			pen.ball("Puff", V(-0.5, 6.3, 0.9), 2, colors.light)
			pen.ball("Puff", V(0.4, 6.4, -0.7), 2.3, c.shade)
			Kit.eyes(pen, V(0, 5.4, 1.8), 0.9, 0.62)
		end,
	},
	star_sprinkler = {
		x = -6,
		draw = function(pen, colors)
			pen.disc("Barrel", V(0, 4.75, 0), 4, 1.5, colors.shell, "z")
			for i = 0, 4 do
				local a = i * math.pi * 0.4
				local out = V(math.sin(a), math.cos(a), 0)
				pen.blob("Star", V(0, 6.8, 0.6) + out * 0.85, V(1.1, 2.2, 0.9), c.gold, A(0, 0, -a))
			end
			Kit.eyes(pen, V(0, 6.8, 1), 0.6, 0.5)
		end,
	},
	cocoa_dip = {
		x = 1,
		draw = function(pen, colors)
			shadow(pen.blob("Barrel", V(0, 5.8, 0), V(3.3, 2.9, 3.7), colors.stripe))
			pen.disc("Lid", V(0, 7.15, 0), 0.4, 2, colors.light)
			pen.ball("Knob", V(0, 7.6, 0), 0.8, colors.glow)
			pen.disc("Spout", V(0, 4.75, 1.5), 1.5, 0.8, colors.stripe, "y", A(-0.4, 0, 0))
			motion(pen.ball("Steam", V(0.5, 8.5, 0), 0.8, c.snow), "Bubble")
		end,
	},
	woolly_wrapper = {
		x = 9,
		draw = function(pen, colors)
			shadow(pen.blob("Barrel", V(0, 5.6, 0), V(3.6, 4, 3.8), colors.shell))
			pen.disc("Cuff", V(0, 4.9, 0), 1.1, 3.9, colors.light)
			pen.disc("Knit", V(0, 6.4, 0), 0.4, 3.35, colors.stripe)
			pen.ball("Pompom", V(0, 7.9, 0), 1.5, colors.light)
		end,
	},
	aurora_arch = {
		x = 17,
		draw = function(pen)
			for ring, hue in { c.mint, c.ice, c.lilac } do
				for i = -2, 2 do
					local a = i * 0.62
					shadow(
						pen.block(
							"Aurora",
							V(ring * 0.75 - 1.5, 3.9 + 3 * math.cos(a), 3 * math.sin(a) * 0.95),
							V(0.75, 0.6, 2.1),
							hue,
							A(a, 0, 0)
						)
					)
				end
			end
		end,
	},
}

local function gate(pen: Kit.Pen, id: string, colors: Colors)
	local at = pen.at(CF(gates[id].x, 0, 0))
	at.blob("Drift", V(0, 0.8, 2.7), V(1.9, 1.1, 1.5), c.snow)
	at.disc("Arm", V(0, 2.9, 2.7), 4, 0.7, if id == "aurora_arch" then colors.ink else colors.trim)
	motion(glow(at.block("Rotor", V(0, 3.9, 3.15), V(1.1, 0.34, 0.2), colors.glow)), "Spin")
	gates[id].draw(at, colors)
	for i = -1, 1, 2 do
		motion(at.ball("Drop", V(0, 3.75, i * 0.9), 0.6, if id == "cocoa_dip" then c.cocoa else colors.light), "Drip")
	end
end

local function post(pen: Kit.Pen, x: number, z: number, colors: Colors)
	pen.disc("Post", V(x, 5, z), 4.4, 0.5, colors.ink)
end

local builders: { [string]: (Kit.Pen, Colors) -> () } = {}

function builders.igloo_window(pen, colors)
	local at = pen.at(CF(24, 0, 0))
	at.block("Counter", V(0, 1.5, 0), V(5.2, 2.2, 6.6), colors.trim)
	at.block("Shelf", V(0, 2.8, 0), V(5.8, 0.5, 7.2), colors.shell)
	shadow(at.blob("Dome", V(0, 3, 0), V(5.2, 10.4, 6.6), colors.light))
	for i = 0, 1 do
		at.disc("Seam", V(0, 4.6 + i * 1.6, 0), 0.16, 5.06 - i * 0.62, c.shade)
	end
	at.disc("Arch", V(1.7, 4.5, 0), 2.6, 3, c.shade, "x")
	glow(at.disc("Door", V(1.8, 4.5, 0), 2.6, 2.2, colors.glow, "x"))
	at.disc("Flag", V(0, 9, 0), 2.6, 0.24, colors.ink)
	at.block("Flag", V(0.85, 9.8, 0), V(1.6, 0.95, 0.14), colors.stripe)
end

function builders.sled_window(pen, colors)
	local at = pen.at(CF(24, 0, -8))
	for _, side in { -1, 1 } do
		at.block("Runner", V(0, 0.75, side * 2.2), V(5.4, 0.3, 0.4), colors.glow)
		at.disc("Curl", V(2.9, 1.25, side * 2.2), 0.4, 1.3, colors.glow, "z")
		post(at, 0.8, side * 2.5, colors)
	end
	shadow(at.block("Counter", V(0, 1.75, 0), V(4.2, 1.5, 5.4), colors.stripe))
	at.block("Shelf", V(0, 2.75, 0), V(4.8, 0.45, 6), colors.light)
	shadow(at.blob("Canopy", V(0.6, 7.4, 0), V(4.8, 1.9, 7.2), colors.stripe))
	at.blob("Cap", V(0.6, 7.95, 0), V(3.6, 1.4, 5.6), c.snow)
	glow(at.ball("Lamp", V(2.4, 6.2, 0), 0.9, colors.glow))
end

function builders.palace_window(pen, colors)
	local at = pen.at(CF(24, 0, -16))
	at.block("Counter", V(0, 1.5, 0), V(4.4, 2.2, 5.2), colors.shell)
	at.block("Shelf", V(0, 2.85, 0), V(5, 0.5, 5.4), c.gold)
	for _, side in { -1, 1 } do
		shadow(at.disc("Turret", V(0, 4.6, side * 2.9), 8, 1.9, colors.trim))
		at.disc("Ring", V(0, 8.5, side * 2.9), 0.6, 2.4, colors.light)
		at.blob("Spire", V(0, 9.6, side * 2.9), V(1.9, 3.6, 1.9), colors.shell)
		at.ball("Tip", V(0, 11.5, side * 2.9), 0.7, c.gold)
	end
	at.block("Arch", V(0, 7.5, 0), V(1.7, 1.5, 4.4), colors.light)
	at.block("Crown", V(0, 8.9, 0), V(1.2, 1.9, 1.9), c.gold, A(0.785, 0, 0))
	glow(at.ball("Gem", V(0.75, 8.9, 0), 0.9, c.berry))
end

function builders.ice_walls(pen, colors)
	for row = 0, 1 do
		for i = 0, 8 + row do
			local x = -25.5 + i * 6.375 - row * 3.19
			local width = if row == 1 and (i == 0 or i == 9) then 3.1 else 6.2
			if width < 4 then
				x += if i == 0 then 1.55 else -1.55
			end
			local tint = colors.trim:Lerp(
				if (i + row) % 2 == 0 then colors.light else colors.shell,
				if (i + row) % 2 == 0 then 0.5 else 0.2
			)
			local p = pen.block("Ice", V(x, 2.9 + row * 4.9, -18), V(width, 4.75, 1.5), tint)
			p.Reflectance = 0.08
		end
	end
	for i, x in { -22, -11, 1, 12, 23 } do
		pen.blob("Snow", V(x, 10.1, -18), V(13.5, 1.7 + (i % 2) * 0.6, 2.8), c.snow)
	end
end

function builders.snowy_roof(pen, colors)
	shadow(pen.block("Roof", V(0, 11, -11), V(58, 0.9, 15.6), colors.ink))
	pen.blob("Snow", V(0, 11.6, -11.4), V(59, 4.4, 17), c.snow)
	for i, x in { -20, 19 } do
		pen.blob("Drift", V(x, 12.6, -11), V(20, 4.6, 12.5), if i == 1 then c.snow else c.shade:Lerp(c.snow, 0.5))
	end
	for i = 0, 8 do
		local x = -27 + i * 6.75
		glow(pen.ball("Bulb", V(x, 10.35, -3.1), 0.95, ({ colors.glow, colors.stripe, c.mint })[i % 3 + 1]))
		if i < 8 then
			local long = 2 + (i * 7 % 3) * 0.7
			local p = pen.blob("Icicle", V(x + 3.4, 10.6 - long / 2, -3.4), V(0.75, long, 0.75), colors.trim)
			p.Reflectance = 0.15
		end
	end
	pen.block("Border", V(0, 14.1, -3.4), V(20, 5, 1), colors.glow)
	local sign = pen.block("Sign", V(0, 14.1, -3.1), V(19, 4, 1), colors.shell)
	pen.blob("Cap", V(0, 16.7, -3.3), V(21, 1.5, 2.4), c.snow)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(475, 100)
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextColor3 = colors.light
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = "BRRR!"
	label.Parent = gui
end

function builders.warm_lodge(pen, colors)
	local at = pen.at(CF(0, 12.6, -12.5))
	shadow(at.block("Cabin", V(0, 3.3, -0.3), V(23, 5.4, 6.6), c.wood))
	for _, side in { -1, 1 } do
		shadow(at.block("Slope", V(0, 7.7, side * 2.4), V(27, 1.1, 6.4), colors.stripe, A(side * 0.62, 0, 0)))
		at.block("Snow", V(0, 8.5, side * 2.3), V(26, 0.9, 5.2), c.snow, A(side * 0.62, 0, 0))
	end
	for _, x in { -8.4, 0, 8.4 } do
		at.block("Frame", V(x, 3.7, 3), V(3.9, 3.5, 0.5), colors.light)
		glow(at.block("Window", V(x, 3.7, 3.2), V(3, 2.6, 0.5), colors.glow))
	end
	at.block("Stack", V(8, 10.4, -1.5), V(2.2, 4.2, 2.2), colors.ink)
	at.blob("Cap", V(8, 12.5, -1.5), V(3.1, 1, 3.1), c.snow)
	motion(at.ball("Smoke", V(8.2, 14.3, -1.5), 1.8, colors.light), "Bubble")
end

function builders.yeti_helpers(pen, colors)
	for _, x in { -26, 27 } do
		local at = pen.at(CF(x, 0, 5))
		local skin = if x < 0 then colors.trim else c.lilac
		at.disc("Stand", V(0, 0.9, 0), 0.9, 4, colors.shell)
		shadow(at.blob("Helper", V(0, 3.1, 0), V(3.7, 4, 3.3), c.snow))
		at.blob("Face", V(0, 3.6, 0.75), V(2.5, 1.9, 2.1), skin)
		at.ball("Mouth", V(0, 3, 1.65), 0.5, colors.ink)
		for _, side in { -1, 1 } do
			at.ball("Paw", V(side * 1.8, 2.5 + side * 0.5, 0.5), 1.1, skin)
			at.blob("Horn", V(side * 1.15, 5.1, 0), V(0.6, 1.4, 0.6), colors.glow, A(0, 0, -side * 0.5))
		end
		Kit.eyes(at, V(0, 3.95, 1.5), 1.15, 0.95, colors.ink)
		at.disc("Apron", V(0, 1.7, 0), 0.7, 3.5, if x < 0 then colors.stripe else colors.glow)
	end
end

function builders.frosty_pines(pen, colors)
	for i, z in { -13, -8, -3, 2, 7 } do
		local tint = if i % 2 == 0 then c.pine else c.pine:Lerp(colors.trim, 0.45)
		Kit.pine(pen.at(CF(-28, 0.3, z)), if i % 2 == 0 then 7 else 9.5, tint)
	end
end

function builders.turbo_skates(pen, colors)
	for _, z in { -2.05, 2.05 } do
		glow(pen.block("Rail", V(-1, 1.75, z), V(44, 0.3, 0.22), colors.trim:Lerp(colors.shell, 0.5)))
	end
	for _, x in { -18.5, -10, -2.5, 5, 13 } do
		pen.block("Boot", V(x, 1.2, 2.2), V(1.5, 0.62, 0.3), colors.stripe)
		pen.block("Blade", V(x + 0.15, 0.78, 2.25), V(2.1, 0.2, 0.2), colors.light)
	end
end

function builders.snow_globe_tower(pen, colors)
	local at = pen.at(CF(-23, 0, -14))
	shadow(at.disc("Tower", V(0, 8.5, 0), 17, 4.6, colors.shell))
	for y = 3, 15, 4 do
		at.disc("Band", V(0, y, 0), 0.8, 5, colors.light)
	end
	at.disc("Tray", V(0, 17.2, 0), 1.2, 7.4, colors.stripe)
	at.disc("Rim", V(0, 18, 0), 0.5, 6.4, colors.glow)
	at.blob("Ground", V(0, 18.6, 0), V(6, 2, 6), c.snow)
	at.block("House", V(-0.9, 20, 0.4), V(1.9, 1.7, 1.7), colors.glow)
	at.block("Roof", V(-0.9, 21, 0.4), V(1.6, 1.6, 2), colors.stripe, A(0, 0, math.pi / 4))
	at.blob("Tree", V(1.4, 20.7, 0), V(1.7, 3, 1.7), c.pine)
	local globe = Kit.clear(at.ball("Globe", V(0, 21.3, 0), 7.4, colors.trim), 0.72)
	globe.Reflectance = 0.1
	for i = 1, 3 do
		motion(at.ball("Flake", V(math.sin(i * 2.1) * 1.8, 21 + i * 0.9, math.cos(i * 2.1) * 1.8), 0.4, c.snow), "Snow")
	end
end

function builders.aurora_arch(pen, colors)
	gate(pen, "aurora_arch", colors)
end

function builders.steam_geyser(pen, colors)
	local at = pen.at(CF(16, 0, -14))
	for i, width in { 7, 5.8, 4.8 } do
		local tint = colors.trim:Lerp(colors.shell, 0.5 - i * 0.12)
		shadow(at.disc("Rock", V(0, 3 + (i - 1) * 5.6, 0), 6, width, tint))
		at.blob("Ledge", V(0, 6 + (i - 1) * 5.6, 0), V(width * 1.06, 1.1, width * 1.06), c.snow)
	end
	glow(at.disc("Spring", V(0, 17.7, 0), 0.4, 3.6, c.mint))
	at.blob("Jet", V(0, 19.4, 0), V(1.9, 5, 1.9), colors.light)
	for i = 1, 3 do
		motion(at.ball("Steam", V(i * 1.1 - 2.2, 21 + i * 1.9, 0), 4.4 - i * 0.7, colors.light), "Wisp")
	end
end

local Art = { machines = machines, gates = gates }

function Art.build(id: string, model: Model, cframe: CFrame, colors: Colors)
	local pen = Kit.pen(model, cframe)
	if machines[id] then
		machine(pen, id, colors)
	elseif builders[id] then
		builders[id](pen, colors)
	elseif gates[id] then
		gate(pen, id, colors)
	else
		error("Unknown ice purchase: " .. id)
	end
end

return Art
