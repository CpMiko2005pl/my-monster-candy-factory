--!strict
-- Audio API wiring: AudioPlayer -> AudioFader (one bus for effects, one for music) -> AudioDeviceOutput.
-- Factory hum goes AudioPlayer -> AudioEmitter -> AudioListener (on the camera) -> effects bus.
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Parts = require(script.Parent.Parts)

local Audio = {}

type Catalog = typeof(require(game:GetService("ReplicatedStorage").Shared.SoundCatalog))
type Limits = { voices: number, work: number }
export type Handle = { Destroy: (self: Handle) -> (), SetLevel: (self: Handle, level: number) -> () }
type Work = { part: Part, player: AudioPlayer, level: number, base: number, handle: Handle }

local catalog: Catalog
local limits: Limits = { voices = 12, work = 6 }
local root: Folder? = nil
local effects: AudioFader, music: AudioFader
local listener: AudioListener? = nil
local voices: { [string]: { AudioPlayer } } = {}
local busyUntil: { [AudioPlayer]: number } = {}
local musicPlayer: AudioPlayer? = nil
local works: { Work } = {}
local volumes = { effects = 1, music = 1 }
local musicSpeed, musicBoost = 1, 1
local ticker: RBXScriptConnection? = nil

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = from
end

local function newPlayer(key: string, parent: Instance): AudioPlayer
	local def = catalog.sounds[key]
	local p = Instance.new("AudioPlayer")
	p.Name = key
	p.AssetId = "rbxassetid://" .. def.id
	p.Looping = def.loop == true
	p.Volume = def.volume
	p.Parent = parent
	return p
end

function Audio.setLimits(l: Limits)
	limits = l
end

function Audio.init(c: Catalog)
	if root and root.Parent then
		return
	end
	catalog = c
	local r = Instance.new("Folder")
	r.Name = "FxAudio"
	r.Parent = SoundService
	root = r
	local out = Instance.new("AudioDeviceOutput")
	out.Parent = r
	effects = Instance.new("AudioFader")
	effects.Name = "EffectsBus"
	effects.Volume = volumes.effects
	effects.Parent = r
	music = Instance.new("AudioFader")
	music.Name = "MusicBus"
	music.Volume = volumes.music
	music.Parent = r
	wire(effects, out)
	wire(music, out)
	local all: { Instance } = {}
	for key in c.sounds do
		if key == "music" then
			local p = newPlayer(key, r)
			p.PlaybackSpeed = musicSpeed
			p.Volume = c.sounds.music.volume * musicBoost
			wire(p, music)
			musicPlayer = p
			table.insert(all, p)
		elseif key ~= "work" then
			local list = {}
			for i = 1, 2 do
				local p = newPlayer(key, r)
				wire(p, effects)
				list[i] = p
				table.insert(all, p)
			end
			voices[key] = list
		end
	end
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, all)
	end)
end

local function playing(): number
	local n = 0
	local now = os.clock()
	for _, list in voices do
		for _, p in list do
			if p.IsPlaying or now < (busyUntil[p] or 0) then
				n += 1
			end
		end
	end
	return n
end

-- Plays one sound; returns false when the voice budget is spent and the sound was skipped.
function Audio.play(key: string, volume: number?, speed: number?): boolean
	local list = voices[key]
	if not list then
		return false
	end
	local now = os.clock()
	local pick: AudioPlayer? = nil
	for _, p in list do
		if not p.IsPlaying and now >= (busyUntil[p] or 0) then
			pick = p
			break
		end
	end
	if pick and playing() >= limits.voices then
		return false
	end
	local p = pick or list[1]
	local rate = math.clamp(speed or 1, 0.25, 4)
	p.Volume = catalog.sounds[key].volume * (volume or 1)
	p.PlaybackSpeed = rate
	p.TimePosition = 0
	p:Play()
	busyUntil[p] = now + math.max(p.TimeLength / rate, 0.05)
	return true
end

function Audio.setBus(name: "effects" | "music", value: number)
	local v = if value == value then math.clamp(value, 0, 1) else 1 -- NaN falls back to full
	volumes[name] = v
	local bus = if name == "music" then music else effects
	if bus then
		bus.Volume = v
	end
end

function Audio.startMusic()
	local p = musicPlayer
	if p and not p.IsPlaying then
		p:Play()
	end
end

function Audio.stopMusic()
	if musicPlayer then
		musicPlayer:Stop()
	end
end

-- One music player only: startMusic never starts a second copy, this only retunes the running one.
function Audio.setMusicSpeed(speed: number, volumeScale: number?)
	musicSpeed = if speed == speed then math.clamp(speed, 0.5, 2) else 1
	musicBoost = math.clamp(volumeScale or 1, 0, 1.5)
	local p = musicPlayer
	if p then
		p.PlaybackSpeed = musicSpeed
		p.Volume = catalog.sounds.music.volume * musicBoost
	end
end

function Audio.musicState(): (boolean, number, number)
	local p = musicPlayer
	return if p then p.IsPlaying else false, musicSpeed, musicBoost
end

function Audio.busVolume(name: "effects" | "music"): number
	return volumes[name]
end

-- One row per catalog sound, for Studio checks: nobody here can hear, but loading can be proven.
function Audio.report(): { { key: string, id: number, loaded: boolean, length: number, playing: boolean } }
	local rows = {}
	for key, def in catalog.sounds do
		local p: AudioPlayer? = if key == "music"
			then musicPlayer
			elseif voices[key] then voices[key][1]
			elseif key == "work" and works[1] then works[1].player
			else nil
		table.insert(rows, {
			key = key,
			id = def.id,
			loaded = p ~= nil and (p :: any).IsLoaded == true,
			length = if p then p.TimeLength else 0,
			playing = if p then p.IsPlaying else false,
		})
	end
	table.sort(rows, function(a, b)
		return a.key < b.key
	end)
	return rows
end

local function attachListener(): AudioListener?
	local r = root
	local camera = workspace.CurrentCamera
	if not r or not camera then
		return nil
	end
	local l = listener
	if not l or not l.Parent then
		l = Instance.new("AudioListener")
		wire(l, effects)
		listener = l
	end
	local lis = l :: AudioListener
	if lis.Parent ~= camera then
		lis.Parent = camera
	end
	return lis
end

-- Positional factory hum. Only the nearest limits.work sources inside workRange are actually playing.
function Audio.work(position: Vector3, level: number?): Handle
	local r = root :: Folder
	attachListener()
	local def = catalog.sounds.work
	local part = Instance.new("Part")
	part.Name = "WorkSource"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	part.Parent = Parts.folder()
	local emitter = Instance.new("AudioEmitter")
	local range = catalog.workRange
	emitter:SetDistanceAttenuation({ [0] = 1, [range * 0.35] = 0.45, [range] = 0 })
	emitter.Parent = part
	local player = newPlayer("work", r)
	wire(player, emitter)
	local entry: Work
	local handle: Handle = {
		Destroy = function()
			local at = table.find(works, entry)
			if at then
				table.remove(works, at)
			end
			part:Destroy()
			player:Destroy()
			if #works == 0 and ticker then
				ticker:Disconnect()
				ticker = nil
			end
		end,
		SetLevel = function(_, l: number)
			entry.level = math.clamp(l, 0, 1)
			player.Volume = def.volume * entry.level
		end,
	}
	entry = { part = part, player = player, level = level or 1, base = def.volume, handle = handle }
	player.Volume = def.volume * entry.level
	table.insert(works, entry)
	if not ticker then
		local waited = 1
		ticker = RunService.Heartbeat:Connect(function(dt)
			waited += dt
			if waited >= 0.4 then
				waited = 0
				Audio.updateWork()
			end
		end)
	end
	return handle
end

function Audio.workCount(): number
	return #works
end

-- Called by Fx while hum sources exist: start the nearest ones, stop the rest.
function Audio.updateWork()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	attachListener()
	local origin = camera.CFrame.Position
	local near: { { w: Work, d: number } } = {}
	for _, w in works do
		local d = (w.part.Position - origin).Magnitude
		if d <= catalog.workRange then
			table.insert(near, { w = w, d = d })
		elseif w.player.IsPlaying then
			w.player:Stop()
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	for i, e in near do
		if i <= limits.work then
			if not e.w.player.IsPlaying then
				e.w.player:Play()
			end
		elseif e.w.player.IsPlaying then
			e.w.player:Stop()
		end
	end
end

-- Test helper: peak level measured right after a bus, to see that sound really flows.
function Audio.meter(bus: "effects" | "music"): AudioAnalyzer
	local a = Instance.new("AudioAnalyzer")
	a.Parent = root
	wire(if bus == "music" then music else effects, a)
	return a
end

function Audio.stats(): (number, number)
	return playing(), if root then #root:GetDescendants() else 0
end

function Audio.destroy()
	for _, w in table.clone(works) do
		w.handle:Destroy()
	end
	if root then
		root:Destroy()
		root = nil
	end
	table.clear(voices)
	table.clear(busyUntil)
	listener = nil
	musicPlayer = nil
end

return Audio
