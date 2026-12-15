--!strict
-- Candy garden (docs/ZABAWKI.md): bushes in the front garden carry candies. Tapping a ripe bush or running
-- through it picks them; the server pays a little and the candies grow back on the bush while you watch.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local Logic = require(shared.Toys:WaitForChild("Logic"))
local Parts = require(script.Parent.Parts)
local Effects = require(script.Parent.Effects)

local C = Config.garden
local Garden = {}
local leaf = { Color3.fromHex("50C85D"), Color3.fromHex("3FB27F") }
local candyColors = { Color3.fromHex("FF6FB5"), Color3.fromHex("FFCA44"), Color3.fromHex("5FE3B4") }
local soil = Color3.fromHex("C98B6B") -- biscuit crumbs
-- candy places on a bush, relative to its centre (x, y, z)
local spots = { Vector3.new(-0.75, 1.75, 0.65), Vector3.new(0.8, 1.45, 0.45), Vector3.new(0.1, 2.15, -0.35) }

function Garden.build(ctx: any)
	local folder: Folder, pivot: CFrame, own: boolean = ctx.folder, ctx.pivot, ctx.own
	local first, last = C.bushes[1], C.bushes[#C.bushes]
	Parts.block(
		folder,
		"Bed",
		pivot * CFrame.new((first.x + last.x) / 2, 0.42, (first.z + last.z) / 2 + 1.4),
		Vector3.new(math.abs(last.x - first.x) + 5, 0.16, 7.4),
		soil
	)
	local bushes = {}
	for i, b in C.bushes do
		local center = pivot * Vector3.new(b.x, 0, b.z)
		local body = Parts.ball(folder, "Bush", center + pivot.UpVector * 1.15, 2.7, leaf[i % 2 + 1])
		body.Size = Vector3.new(2.8, 2.3, 2.8)
		local candies = {}
		if own then
			for k, s in spots do
				local candy = Parts.ball(
					folder,
					"Candy",
					(pivot * CFrame.new(b.x, 0, b.z) * CFrame.new(s)).Position,
					0.72,
					candyColors[(i + k) % #candyColors + 1],
					k == 1
				)
				table.insert(candies, candy)
			end
		end
		table.insert(bushes, { body = body, candies = candies, center = center, picked = nil :: number?, ripe = true })
	end

	local handle = {}
	handle.hintAt = pivot * Vector3.new((first.x + last.x) / 2, 5.5, (first.z + last.z) / 2 + 1.4)

	local function show(bush: any, now: number)
		local grown = Logic.grown(bush.picked, C.regrow, now)
		local ripe = grown >= 1
		for _, candy in bush.candies do
			local d = 0.72 * (0.15 + 0.85 * grown)
			candy.Size = Vector3.new(d, d, d)
		end
		if ripe and not bush.ripe then
			-- a quiet "ready" ring when the candies are back
			Effects.ring(bush.center + pivot.UpVector * 0.5, 3.5, candyColors[2])
		end
		bush.ripe = ripe
	end

	local function pick(i: number, now: number)
		local bush = bushes[i]
		if not bush.ripe then
			return
		end
		bush.picked = now
		bush.ripe = false
		show(bush, now)
		local player = Players.LocalPlayer
		local income = player and player:GetAttribute("Income")
		Effects.reward(
			bush.center + pivot.UpVector * 2.4,
			Logic.coins(if type(income) == "number" then income else 0, C.seconds, Config.maxCoins)
		)
		ctx.send("Toy", "garden", i)
	end

	local nextLook = 0
	function handle.step(_dt: number, now: number, root: BasePart?, _humanoid: Humanoid?)
		if not own or now < nextLook then
			return
		end
		nextLook = now + 0.2
		local here = root and pivot:PointToObjectSpace(root.Position)
		for i, bush in bushes do
			show(bush, now)
			local b = C.bushes[i]
			if here and bush.ripe and Logic.flat(here.X, here.Z, b.x, b.z) <= C.touch and here.Y < 8 then
				pick(i, now)
			end
		end
	end

	if own then
		function handle.tap(part: BasePart, at: Vector3, root: BasePart?)
			local best, far = nil, math.huge
			for i, bush in bushes do
				local d = (bush.center - at).Magnitude
				if (part == bush.body or table.find(bush.candies, part)) and d < far then
					best, far = i, d
				end
			end
			if not best then
				return
			end
			local b = C.bushes[best]
			local here = root and pivot:PointToObjectSpace(root.Position)
			if not here or Logic.flat(here.X, here.Z, b.x, b.z) > C.reach then
				Effects.denied(bushes[best].center)
				return
			end
			local bush = bushes[best]
			if bush.ripe then
				pick(best, os.clock())
			else
				-- honest feedback: how long until these candies are ripe
				Effects.note(
					bush.center + pivot.UpVector * 3,
					math.ceil(Logic.left(bush.picked, C.regrow, os.clock())) .. " s"
				)
			end
		end
	end

	function handle.destroy() end
	return handle
end

return Garden
