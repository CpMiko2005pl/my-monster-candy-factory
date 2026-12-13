--!strict
-- What everybody sees: wobbling jelly, the cannon kick, rainbow trails and the player's own record board.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local config = require(shared:WaitForChild("PlaygroundConfig"))
local colors = require(shared:WaitForChild("WorldConfig")).color
local V = Vector3.new

type Jelly = { part: BasePart, mesh: SpecialMesh, squash: number, speed: number, still: boolean }

local Show = {}
local jellies: { Jelly } = {}
local barrel: { BasePart }, frames: { CFrame } = {}, {}
local aim, kick = Vector3.zero, 0
local above: { [Player]: Jelly? } = {}
local board: SurfaceGui? = nil
local labels: { [string]: TextLabel } = {}
local words = config.text.en
local shownAt = 0

local function listen(m: Instance)
	for _, item in m:GetDescendants() do
		if item.Name == "Jelly" and item:IsA("BasePart") then
			local mesh = item:FindFirstChildOfClass("SpecialMesh")
			if mesh then
				table.insert(jellies, { part = item, mesh = mesh, squash = 0, speed = 0, still = true })
			end
		elseif item.Name == "Barrel" and item:IsA("BasePart") then
			table.insert(barrel, item)
			table.insert(frames, item.CFrame)
			aim += item.CFrame.LookVector
		end
	end
	aim = if aim.Magnitude > 0 then aim.Unit else aim
end

local function label(parent: Instance, y: number, height: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0.05, y)
	l.Size = UDim2.fromScale(0.9, height)
	l.FontFace = Font.fromEnum(Enum.Font.BuilderSansExtraBold)
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = ""
	l.Parent = parent
	return l
end

local function makeBoard(m: Instance)
	local face = m:FindFirstChild("Board", true)
	if not face or not face:IsA("BasePart") then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PlaygroundBoard"
	gui.Adornee = face
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(720, 480)
	gui.LightInfluence = 0
	gui.MaxDistance = 120
	gui.ResetOnSpawn = false
	labels.title = label(gui, 0.05, 0.17, colors.rose)
	labels.bestName = label(gui, 0.24, 0.12, colors.lilac)
	labels.best = label(gui, 0.35, 0.3, colors.gold)
	labels.lastName = label(gui, 0.67, 0.1, colors.lilac)
	labels.last = label(gui, 0.77, 0.18, colors.mint)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	board = gui
end

local function seconds(value: any): string
	return if type(value) == "number" then string.format("%.2f s", value) else words.none
end

function Show.refresh()
	if not board then
		return
	end
	local me = Players.LocalPlayer
	local started = me:GetAttribute("TrackStart")
	labels.title.Text, labels.bestName.Text, labels.lastName.Text = words.title, words.best, words.last
	labels.best.Text = seconds(me:GetAttribute("TrackBest"))
	labels.last.Text = if type(started) == "number"
		then string.format("%.1f s", math.max(0, workspace:GetServerTimeNow() - started))
		else seconds(me:GetAttribute("TrackLast"))
end

function Show.language(id: string)
	words = config.text[id] or config.text.en
	Show.refresh()
end

-- Time of a finished run above the player's head.
function Show.result(value: number, record: boolean)
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PlaygroundResult"
	gui.Adornee = head
	gui.Size = UDim2.fromScale(11, 4)
	gui.StudsOffsetWorldSpace = V(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	for i, text in { if record then words.record else "", seconds(value) } do
		local l = label(gui, (i - 1) * 0.4, if i == 1 then 0.4 else 0.6, if i == 1 then colors.gold else colors.cream)
		l.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.Color = colors.navy
		stroke.Thickness = 3
		stroke.Parent = l
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.delay(3, gui.Destroy, gui)
end

local function trail(root: BasePart, flying: boolean)
	local t = root:FindFirstChild("CandyTrail") :: Trail?
	if not t then
		if not flying then
			return
		end
		local a, b, new = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
		a.Position, b.Position = V(0, 1.1, 0), V(0, -1.1, 0)
		a.Parent, b.Parent = root, root
		new.Name = "CandyTrail"
		new.Attachment0, new.Attachment1 = a, b
		new.Lifetime = 1.1
		new.FaceCamera = true
		new.LightEmission = 0.4
		new.WidthScale = NumberSequence.new(1, 0.4)
		new.Transparency = NumberSequence.new(0.1, 1)
		new.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, colors.gold),
			ColorSequenceKeypoint.new(0.35, colors.pink),
			ColorSequenceKeypoint.new(0.7, colors.mint),
			ColorSequenceKeypoint.new(1, colors.purple),
		})
		new.Parent = root
		t = new
	end
	if t and t.Enabled ~= flying then
		t.Enabled = flying
	end
end

local function watch(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		above[player] = nil
		return
	end
	local velocity, position = root.AssemblyLinearVelocity, root.Position
	-- Only the cannon is that fast sideways.
	local flying = V(velocity.X, 0, velocity.Z).Magnitude > 50
	if flying and kick < 0.1 and #barrel > 0 and (position - barrel[1].Position).Magnitude < 16 then
		kick = 1
	end
	trail(root, flying)

	local under: Jelly? = nil
	for _, j in jellies do
		local offset = position - j.part.Position
		if offset.Y > 0 and offset.Y < 4.6 and V(offset.X, 0, offset.Z).Magnitude < j.part.Size.X / 2 then
			under = j
			break
		end
	end
	if under and above[player] ~= under then
		under.speed = 9
		under.still = false
	end
	above[player] = under
end

function Show.step(dt: number)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	local h = math.min(dt, 1 / 30)
	for _, j in jellies do
		if not j.still then
			j.speed += (-260 * j.squash - 7 * j.speed) * h
			j.squash = math.clamp(j.squash + j.speed * h, -0.4, 0.6)
			if math.abs(j.squash) < 0.004 and math.abs(j.speed) < 0.05 then
				j.squash, j.speed, j.still = 0, 0, true
			end
			j.mesh.Scale = V(1 + j.squash * 0.25, 1 - j.squash, 1 + j.squash * 0.25)
		end
	end
	if kick > 0 then
		kick = math.max(0, kick - dt * 1.8)
		local back = aim * (-2 * kick * kick)
		local moved = table.create(#frames)
		for i, frame in frames do
			moved[i] = frame + back
		end
		workspace:BulkMoveTo(barrel, moved, Enum.BulkMoveMode.FireCFrameChanged)
	end
	shownAt += dt
	if shownAt > 0.1 and Players.LocalPlayer:GetAttribute("TrackStart") then
		shownAt = 0
		Show.refresh()
	end
end

function Show.start(m: Instance)
	listen(m)
	makeBoard(m)
	Show.refresh()
end

function Show.forget(player: Player)
	above[player] = nil
end

function Show.destroy()
	if board then
		board:Destroy()
		board = nil
	end
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local t = root and root:FindFirstChild("CandyTrail") :: Trail?
		if t then
			(t.Attachment0 :: Attachment):Destroy();
			(t.Attachment1 :: Attachment):Destroy()
			t:Destroy()
		end
	end
	table.clear(jellies)
	table.clear(barrel)
	table.clear(frames)
	table.clear(above)
	aim, kick = Vector3.zero, 0
end

return Show
