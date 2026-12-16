--!strict
-- Everybody's pet on this client. Reads player and plot attributes, see docs/TOWARZYSZE.md.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(shared:WaitForChild("PetConfig"))
local F = require(shared:WaitForChild("FeatureConfig"))
local Motion = require(script.Motion)
local Rig = require(script.Rig)
local Panel = require(script.Panel)
local Bubble = require(script.Bubble)
local Cues = require(script.Cues)
local Language = require(script.Parent.Language)
local Quality = require(script.Parent.Quality)

export type Options = {
	monsters: Rig.Provider,
	choose: (string) -> (), -- sends ChoosePet to the server
	click: (() -> ())?,
	pat: (() -> ())?, -- sound of a stroke, by default Fx.heart
	unlocked: ((string) -> ())?, -- a ready sentence for a toast
	button: boolean?, -- false when the menu already has a button that calls open()
}
type Pet = {
	player: Player,
	id: string,
	rig: Rig.Rig?,
	motion: Motion.State,
	tag: BillboardGui?,
	bubble: Bubble.Bubble?,
	worn: string, -- "b" bow, "c" crown, from the owner's Star_ attributes
	patAt: number,
	spark: ParticleEmitter?,
	y: number,
	purchases: number,
	rebirths: number,
	faded: boolean,
	hidden: boolean,
	wait: number,
	stars: number,
}

local V = Vector3.new
local POLL = 0.2
local FAR, GONE = 70, 170 -- studs from the camera: fewer updates, then none
local FADE = 2.6
local PAT_EVERY = 0.35 -- seconds between strokes of one pet
local TAP_MIN, TAP_MAX = 34, 200 -- tap radius in pixels: a finger is not a pixel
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

	local panel = Panel.mount(me:WaitForChild("PlayerGui") :: PlayerGui, {
		monsters = options.monsters,
		choose = options.choose,
		click = options.click or function() end,
		button = options.button ~= false,
	})

	local function undress(pet: Pet)
		if pet.rig then
			pet.rig.model:Destroy()
		end
		pet.rig, pet.tag, pet.spark, pet.bubble = nil, nil, nil, nil
		pet.faded, pet.hidden = false, false
	end

	local function label(pet: Pet)
		local tag = pet.tag and pet.tag:FindFirstChildOfClass("TextLabel")
		if tag then
			tag.Text = Language.t("m_" .. pet.id) .. "\n" .. Language.t("petTag_" .. pet.id)
			tag.Font = Language.font(tag.Text)
		end
	end

	local function dress(pet: Pet, id: string)
		undress(pet)
		pet.id = id
		if id == C.none then
			return
		end
		local rig =
			Rig.new(id, options.monsters, { bow = pet.worn:find("b") ~= nil, crown = pet.worn:find("c") ~= nil })
		pet.rig = rig
		pet.motion.placed = false
		if rig.model.PrimaryPart then
			pet.spark = sparkle(rig.model.PrimaryPart)
		end
		if pet.player ~= me then
			pet.tag = Rig.tag(rig)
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
					stars = -1,
					worn = "",
					patAt = 0,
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
			local worn = (if (player:GetAttribute("Star_bow") or 0) > 0 then "b" else "")
				.. (if (player:GetAttribute("Star_crown") or 0) > 0 then "c" else "")
			if id ~= pet.id or worn ~= pet.worn then
				local first = pet.purchases < 0
				local same = id == pet.id and pet.rig ~= nil
				pet.worn = worn
				dress(pet, id)
				if same then
					pet.motion.placed = true -- a new ornament does not send it back to its player
				end
				if not first then
					cheer(pet)
				end
			end
			local fever = player:GetAttribute("FeverUntil")
			local dancing = type(fever) == "number" and fever > workspace:GetServerTimeNow()
			if (pet.motion.dance == 1) ~= dancing then
				Motion.dance(pet.motion, dancing)
			end
			if player == me then
				local stars = player:GetAttribute("Stars")
				if type(stars) == "number" then
					if pet.stars >= 0 and stars > pet.stars then
						Motion.cheer(pet.motion)
						pet.motion.event = "stars"
					end
					pet.stars = stars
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
						options.unlocked(string.format(Language.t("petUnlocked"), Language.t("m_" .. p.id)))
					end
				end
			end
		end
	end

	local parts: { BasePart } = {}
	local cfs: { CFrame } = {}
	local target: Motion.Target = { x = 0, z = 0, lookX = 0, lookZ = -1, speed = 0 }

	-- Signs over the head. Events come from Motion, one at a time.
	local function react(pet: Pet, rig: Rig.Rig, dt: number)
		local s = pet.motion
		local event = s.event
		if not event and not s.asleep and not pet.bubble then
			return
		end
		local bubble = pet.bubble
		if not bubble then
			bubble = Bubble.new(rig.model, Rig.headroom(rig) + (if pet.tag then 1.4 else 0.3))
			pet.bubble = bubble
		end
		s.event = nil
		if event == "pat" then
			Bubble.emit(bubble, "\u{2764}\u{FE0F}", 1.1, math.random(-18, 18), 26)
		elseif event == "wonder" then
			Bubble.emit(bubble, "!", 1.2, 0, 34, Color3.fromHex("FFCC54"))
		elseif event == "stars" then
			Bubble.emit(bubble, "\u{2B50}", 1.3, -16, 24)
			Bubble.emit(bubble, "\u{2B50}", 1.3, 16, 20)
		elseif event == "wake" then
			Bubble.clear(bubble)
		end
		if s.asleep then
			Bubble.zzz(bubble, dt)
		end
		Bubble.update(bubble, dt)
	end

	local function stepPet(pet: Pet, dt: number, camera: Camera)
		local eye = camera.CFrame.Position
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
		local every = Quality.interval(camera, root.Position, 4)
		if not every then
			return -- off screen: keep the last pose, no raycast
		end
		if (root.Position - eye).Magnitude > FAR then
			every = math.max(every, 1 / 15)
		end
		-- The budget is for six pets at once, so the ones standing about get fewer poses a second:
		-- 12 asleep, 20 awake and still, 30 when somebody else's pet runs. Mine runs at full rate.
		local m = pet.motion
		if m.asleep then
			every = math.max(every, 1 / 12)
		elseif m.still > 0.5 and m.playT == 0 then
			every = math.max(every, 1 / 20)
		elseif pet.player ~= me then
			every = math.max(every, 1 / 30)
		end
		if pet.wait < every then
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
		react(pet, rig, elapsed)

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
			stepPet(pet, dt, camera)
			if pet.rig then
				stats.pets += 1
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		stats.parts = #parts
		stats.ms += ((os.clock() - started) * 1000 - stats.ms) * 0.05
		if elapsed == 0 then
			folder:SetAttribute("Ms", math.floor(stats.ms * 1000) / 1000) -- for the performance tools
		end
	end)
	-- The coin catch and the surprise only concern my own pet.
	local unlisten = Cues.on(function(kind)
		local mine = pets[me]
		if mine and mine.rig then
			if kind == "catch" then
				Motion.catch(mine.motion)
			else
				Motion.wonder(mine.motion)
			end
		end
	end)

	-- Stroking: a tap on any pet. Only an effect on this client, it never changes anything on the server.
	local function stroke(pet: Pet)
		local now = os.clock()
		if now - pet.patAt < PAT_EVERY then
			return
		end
		pet.patAt = now
		Motion.pat(pet.motion)
		local ok, Fx = pcall(require, script.Parent.Fx)
		if ok and options.pat == nil then
			Fx.heart(false)
		elseif options.pat then
			options.pat()
		end
	end
	local input = UserInputService.InputBegan:Connect(function(object, processed)
		local kind = object.UserInputType
		if processed or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local at = Vector2.new(object.Position.X, object.Position.Y)
		local perStud = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2))
		local best, nearest = nil, math.huge
		for _, pet in pets do
			local rig = pet.rig
			local body = rig and rig.model.Parent and rig.model.PrimaryPart
			if rig and body then
				local point, onScreen = camera:WorldToScreenPoint(body.Position)
				if onScreen and point.Z > 0 then
					local reach = math.clamp(rig.top * 0.5 * perStud / point.Z, TAP_MIN, TAP_MAX)
					local gap = (Vector2.new(point.X, point.Y) - at).Magnitude
					if gap < reach and gap < nearest then
						best, nearest = pet, gap
					end
				end
			end
		end
		if best then
			stroke(best)
		end
	end)
	local language = Language.changed:Connect(function()
		panel.redraw()
		for _, pet in pets do
			label(pet)
		end
	end)

	local handle = { stats = stats, open = panel.open, close = panel.close }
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
		input:Disconnect()
		unlisten()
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
