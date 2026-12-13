--!strict
-- Everybody's pet on this client. Reads player and plot attributes, see docs/TOWARZYSZE.md.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(shared:WaitForChild("PetConfig"))
local F = require(shared:WaitForChild("FeatureConfig"))
local Motion = require(script.Motion)
local Rig = require(script.Rig)
local Panel = require(script.Panel)
local text = require(script.Text)

export type Options = {
	monsters: Rig.Provider,
	choose: (string) -> (), -- sends ChoosePet to the server
	language: () -> string,
	languageChanged: RBXScriptSignal,
	click: (() -> ())?,
	unlocked: ((string) -> ())?, -- a ready sentence for a toast
	button: boolean?, -- false when the menu already has a button that calls open()
}
type Pet = {
	player: Player,
	id: string,
	rig: Rig.Rig?,
	motion: Motion.State,
	tag: BillboardGui?,
	spark: ParticleEmitter?,
	y: number,
	purchases: number,
	rebirths: number,
	faded: boolean,
	hidden: boolean,
	wait: number,
}

local V = Vector3.new
local POLL = 0.2
local FAR, GONE = 70, 170 -- studs from the camera: fewer updates, then none
local FADE = 2.6
local Pets = {}

local function sparkle(parent: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromHex("FFCC54"), Color3.fromHex("FF6FB5"))
	e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(5, 8)
	e.Acceleration = V(0, -12, 0)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Rate = 0
	e.Parent = parent
	return e
end

-- What the owner has achieved, over other players' pets.
local function nameTag(rig: Rig.Rig): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(130, 36)
	gui.StudsOffsetWorldSpace = V(0, rig.top + 0.2, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = 32
	gui.LightInfluence = 0
	gui.AutoLocalize = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.BuilderSansBold
	label.TextSize = 15
	label.TextColor3 = Color3.fromHex("FFF1DC")
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("2A2350")
	stroke.Thickness = 2
	stroke.Parent = label
	if rig.model.PrimaryPart then
		gui.Adornee = rig.model.PrimaryPart
	end
	gui.Parent = rig.model
	return gui
end

function Pets.start(options: Options)
	local me = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = workspace
	local pets: { [Player]: Pet } = {}
	local pages = 0
	local known: number? = nil
	local stats = { pets = 0, parts = 0, ms = 0 }
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.RespectCanCollide = true

	local function t(key: string): string
		return (text[options.language()] or text.en)[key] or key
	end
	local panel = Panel.mount(me:WaitForChild("PlayerGui") :: PlayerGui, {
		monsters = options.monsters,
		choose = options.choose,
		click = options.click or function() end,
		text = t,
		button = options.button ~= false,
	})

	local function undress(pet: Pet)
		if pet.rig then
			pet.rig.model:Destroy()
		end
		pet.rig, pet.tag, pet.spark = nil, nil, nil
		pet.faded, pet.hidden = false, false
	end

	local function label(pet: Pet)
		local tag = pet.tag and pet.tag:FindFirstChildOfClass("TextLabel")
		if tag then
			tag.Text = C.byId[pet.id].name .. "\n" .. t(pet.id .. "Tag")
		end
	end

	local function dress(pet: Pet, id: string)
		undress(pet)
		pet.id = id
		if id == C.none then
			return
		end
		local rig = Rig.new(id, options.monsters)
		pet.rig = rig
		pet.motion.placed = false
		if rig.model.PrimaryPart then
			pet.spark = sparkle(rig.model.PrimaryPart)
		end
		if pet.player ~= me then
			pet.tag = nameTag(rig)
			label(pet)
		end
	end

	local function cheer(pet: Pet)
		Motion.cheer(pet.motion)
		if pet.spark and not pet.hidden then
			pet.spark:Emit(16)
		end
	end

	-- Attributes are compared a few times a second: no connections to lose when a plot or a factory is rebuilt.
	local function poll()
		local counts: { [number]: number } = {}
		for _, plot in workspace:GetChildren() do
			local owner = plot:GetAttribute("Owner")
			local factory = owner and plot:FindFirstChild("Factory")
			if factory then
				counts[owner] = factory:GetAttribute("Count") or 0
			end
		end
		local characters: { Instance } = { folder }
		for _, player in Players:GetPlayers() do
			local pet = pets[player]
			if not pet then
				pet = {
					player = player,
					id = C.none,
					rig = nil,
					motion = Motion.new(0, 0, if player.UserId % 2 == 0 then 1 else -1),
					y = 0,
					purchases = -1,
					rebirths = -1,
					faded = false,
					hidden = false,
					wait = 0,
				} :: Pet
				pets[player] = pet
			end
			if player.Character then
				table.insert(characters, player.Character)
			end
			local id = player:GetAttribute("Pet")
			if type(id) ~= "string" or not C.byId[id] then
				id = C.none
			end
			if id ~= pet.id then
				local first = pet.purchases < 0
				dress(pet, id)
				if not first then
					cheer(pet)
				end
			end
			local count, rebirths = counts[player.UserId] or -1, player:GetAttribute("Rebirths") or -1
			if (pet.purchases >= 0 and count > pet.purchases) or (pet.rebirths >= 0 and rebirths > pet.rebirths) then
				cheer(pet)
			end
			pet.purchases, pet.rebirths = count, rebirths
		end
		ray.FilterDescendantsInstances = characters
		for player, pet in pets do
			if player.Parent ~= Players then
				undress(pet)
				pets[player] = nil
			end
		end

		local mask = me:GetAttribute("Pets")
		if type(mask) ~= "number" then
			return
		end
		local mine = pets[me]
		panel.update({
			mask = mask,
			chosen = mine and mine.id or C.none,
			purchases = math.max(mine and mine.purchases or 0, 0),
			rebirths = math.max(mine and mine.rebirths or 0, 0),
			pages = pages,
		})
		local before = known
		known = mask
		if before and mask ~= before then
			for _, p in C.list do
				if C.has(mask, p.id) and not C.has(before, p.id) then
					panel.unlocked(p.id)
					if options.unlocked then
						options.unlocked(string.format(t("unlocked"), p.name))
					end
				end
			end
		end
	end

	local parts: { BasePart } = {}
	local cfs: { CFrame } = {}
	local target: Motion.Target = { x = 0, z = 0, lookX = 0, lookZ = -1, speed = 0 }

	local function stepPet(pet: Pet, dt: number, eye: Vector3)
		local rig = pet.rig
		if not rig then
			return
		end
		local character = pet.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			not root
			or not root:IsA("BasePart")
			or not humanoid
			or humanoid.Health <= 0
			or (root.Position - eye).Magnitude > GONE
		then
			if rig.model.Parent then
				rig.model.Parent = nil
				pet.hidden = true
				pet.motion.placed = false
			end
			return
		end
		pet.wait += dt
		if (root.Position - eye).Magnitude > FAR and pet.wait < 1 / 15 then
			return
		end
		local elapsed = math.min(pet.wait, 0.1)
		pet.wait = 0

		local s = pet.motion
		local at, look, velocity = root.Position, root.CFrame.LookVector, root.AssemblyLinearVelocity
		local flat = math.sqrt(look.X * look.X + look.Z * look.Z)
		target.x, target.z = at.X, at.Z
		if flat > 0.1 then
			target.lookX, target.lookZ = look.X / flat, look.Z / flat
		end
		target.speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
		local jumped = Motion.step(s, elapsed, target)

		local feet = at.Y - root.Size.Y / 2 - humanoid.HipHeight
		local hit = workspace:Raycast(V(s.x, at.Y + 1, s.z), V(0, -14, 0), ray)
		local ground = if hit then hit.Position.Y else feet
		if jumped or math.abs(ground - pet.y) > 12 then
			pet.y = ground
		else
			pet.y += (ground - pet.y) * (1 - math.exp(-14 * elapsed))
		end
		local cf = CFrame.new(s.x, pet.y, s.z) * CFrame.Angles(0, s.yaw, 0)
		Rig.pose(rig, cf, Motion.pose(s), s.t, parts, cfs)

		-- Never in the way of the camera.
		local near = (cf.Position + V(0, rig.top / 2, 0) - eye).Magnitude < FADE
		if near ~= pet.faded then
			pet.faded = near
			for _, piece in rig.pieces do
				piece.part.LocalTransparencyModifier = if near then 0.85 else 0
			end
		end
		if not rig.model.Parent then
			rig.model.Parent = folder
			pet.hidden = false
		end
	end

	local elapsed = POLL
	local connection = RunService.PreRender:Connect(function(dt)
		local started = os.clock()
		elapsed += dt
		if elapsed >= POLL then
			elapsed = 0
			poll()
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		table.clear(parts)
		table.clear(cfs)
		stats.pets = 0
		for _, pet in pets do
			stepPet(pet, dt, camera.CFrame.Position)
			if pet.rig then
				stats.pets += 1
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		stats.parts = #parts
		stats.ms += ((os.clock() - started) * 1000 - stats.ms) * 0.05
	end)
	local language = options.languageChanged:Connect(function()
		panel.redraw()
		for _, pet in pets do
			label(pet)
		end
	end)

	local handle = { stats = stats, open = panel.open }
	-- Snapshot.album: the set of discovered species numbers.
	function handle.setAlbum(album: { [any]: any })
		local found: { [number]: number } = {}
		for key, value in album do
			local n = tonumber(key)
			if value and n then
				local page = math.floor((n - 1) / F.pageSize)
				found[page] = (found[page] or 0) + 1
			end
		end
		pages = 0
		for _, n in found do
			if n == F.pageSize then
				pages += 1
			end
		end
	end
	function handle.destroy()
		connection:Disconnect()
		language:Disconnect()
		panel.destroy()
		for _, pet in pets do
			undress(pet)
		end
		table.clear(pets)
		folder:Destroy()
	end
	return handle
end

return Pets
