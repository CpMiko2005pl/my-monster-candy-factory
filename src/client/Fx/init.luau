--!strict
-- Sound and effect feedback for player actions.
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local catalog = require(shared:WaitForChild("SoundCatalog"))
local purchasesConfig = require(shared:WaitForChild("Purchases"))
local Audio = require(script.Audio)
local burp = require(script.Burp)
local Effects = require(script.Effects)
local Loop = require(script.Loop)
local Parts = require(script.Parts)
local Juice = require(script.Parent.Juice)
local Cues = require(script.Parent.Pets.Cues) -- the pet jumps for coins and gasps at surprises

local Fx = {}
local palette = {
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("FFCA44"),
	Color3.fromHex("965AEB"),
	Color3.fromHex("FFF1DC"),
}
local red = { Color3.fromHex("FF504B"), Color3.fromHex("FFF1DC") }
local gold = Color3.fromHex("FFCA44")

local profile: "desktop" | "mobile" = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	then "mobile"
	else "desktop"
local ready = false
local combo, lastCollect = 0, -1e9
local lastDenied = -1e9

local function init()
	if ready then
		return
	end
	ready = true
	local l = catalog.limits[profile]
	Audio.setLimits(l)
	Parts.setCaps(l.confetti, l.coins + l.rings, 6)
	Audio.init(catalog)
end

local function number(value: any, fallback: number): number
	return if type(value) == "number" and value == value then value else fallback
end

-- Plays a cue from the catalog; layers with a delay wait on the effect loop so cancelAll can stop them.
local function cue(name: string, volume: number?, speed: number?)
	init()
	local layers = if name == "burp" then burp else catalog.cues[name]
	for _, layer in layers do
		local v = (layer.volume or 1) * (volume or 1)
		local s = (layer.speed or 1) * (speed or 1)
		if (layer.delay or 0) <= 0 then
			Audio.play(layer.sound, v, s)
		else
			local left = layer.delay :: number
			Loop.add({
				step = function(dt)
					left -= dt
					if left <= 0 then
						Audio.play(layer.sound, v, s)
						return true
					end
					return false
				end,
				cancel = function() end,
			})
		end
	end
end

local function isRich(model: Model): boolean
	local list = purchasesConfig.purchases
	for i, item in list do
		if item.id == model.Name then
			return i > #list * (1 - catalog.richShare)
		end
	end
	return false
end

local function valid(value: any, class: string): boolean
	return typeof(value) == "Instance" and value:IsA(class) and value:IsDescendantOf(game)
end

-- A bought item springs up from nothing with confetti and a pop. Dear items (top share by price rank in Purchases.json,
-- or options.rich) get more confetti, a ring and a stinger. The model ends with exactly its old CFrames and sizes.
function Fx.purchase(model: Model, options: { rich: boolean? }?)
	if not valid(model, "Model") then
		return
	end
	init()
	local rich = if options and options.rich ~= nil then options.rich else isRich(model)
	local box, extent = model:GetBoundingBox()
	local top = box.Position + Vector3.new(0, extent.Y / 2, 0)
	Effects.pop(model, if rich then 0.8 else 0.6)
	cue(if rich then "rich" else "pop")
	local l = catalog.limits[profile]
	Effects.confetti(top, if rich then l.confetti else math.floor(l.confetti * 0.4), if rich then 34 else 24, palette)
	if rich then
		Effects.ring(
			box.Position - Vector3.new(0, extent.Y / 2 - 0.3, 0),
			2,
			math.max(extent.X, extent.Z) + 6,
			0.7,
			gold
		)
		Effects.puff(top, 1, 6, 0.5, palette[5])
	end
	Juice.purchased(model)
end

-- Coins fly from a point to the wallet; amountTier 1 to 5 sets how many. Quick pickups raise the tone.
function Fx.collect(fromPosition: Vector3, amountTier: number?, amount: number?)
	if typeof(fromPosition) ~= "Vector3" then
		return
	end
	init()
	Cues.fire("catch")
	local tier = math.clamp(math.floor(number(amountTier, 1)), 1, #catalog.coinsPerTier)
	local now = os.clock()
	combo = if now - lastCollect < catalog.comboWindow then combo + 1 else 0
	lastCollect = now
	local pitch = math.min(1 + combo * catalog.comboStep, catalog.comboMax)
	cue("coin", 0.7 + 0.06 * tier, pitch)
	Juice.collected(fromPosition, tier, amount, function(n)
		if n <= 3 then
			cue("tick", 0.6, pitch * (1 + 0.12 * n))
		end
	end)
end

-- Position of the refused action (nil: at the player). Rate limited so a held button is not a siren.
function Fx.denied(position: Vector3?)
	init()
	local now = os.clock()
	if now - lastDenied < 0.2 then
		return
	end
	lastDenied = now
	local at = if typeof(position) == "Vector3" then position else Effects.playerPoint()
	cue("denied")
	Effects.puff(at, 0.6, 2.4, 0.3, red[1])
	Effects.confetti(at, math.floor(catalog.limits[profile].confetti * 0.1), 10, red, 0.8)
end

-- Nova receptura: the fanfare, one gold ring and the opening burst. The rest of the party (about six seconds) is
-- Juice.reborn and its timetable in src/client/Rebirth/Plan.luau.
function Fx.rebirth(plotModel: Model)
	if not valid(plotModel, "Model") then
		return
	end
	init()
	local center = plotModel:GetPivot().Position + Vector3.new(0, 1, 0)
	cue("rebirth")
	local l = catalog.limits[profile]
	Effects.ring(center, 3, 14, 1.1, gold, 0)
	Effects.puff(center + Vector3.new(0, 4, 0), 3, 12, 0.9, palette[5])
	Effects.confetti(
		center + Vector3.new(0, 3, 0),
		math.min(l.confetti, if profile == "mobile" then 20 else 40),
		52,
		palette,
		1.3
	)
	Juice.reborn(plotModel)
end

-- One tap on a machine (Clicks): a short, quiet pop. `pitch` is a playback speed; Clicks raises it as the combo
-- grows, and every tap is detuned a little at random so 10 taps a second do not sound like one machine-gun note.
local lastTap, lastRapid = -1e9, {} :: { [string]: number }
function Fx.tap(pitch: number, volume: number?)
	init()
	local now = os.clock()
	if now - lastTap < catalog.tapMinGap then
		return
	end
	lastTap = now
	local detune = 1 + (math.random() * 2 - 1) * catalog.tapJitter
	Audio.play("pop", number(volume, 1) * catalog.tapVolume, math.clamp(number(pitch, 1), 0.5, 4) * detune)
end

-- Rapid cues share one throttle so holding a button cannot stack the same sound many times a second.
local function rapid(name: string): boolean
	local gap = catalog.minGap[name]
	if not gap then
		return true
	end
	local now = os.clock()
	if now - (lastRapid[name] or -1e9) < gap then
		return false
	end
	lastRapid[name] = now
	return true
end

-- Sugar Frenzy starts and ends (Clicks, on the server's FeverUntil): a clear rise, faster music, then a soft fall.
function Fx.fever(on: boolean)
	init()
	if on then
		cue("feverStart")
		Audio.setMusicSpeed(catalog.feverMusicSpeed, catalog.feverMusicVolume)
	else
		cue("feverEnd")
		Audio.setMusicSpeed(1, 1)
	end
end

-- One paid level-up request (Levels): amount is 1, 10 or -1 for as many as the wallet allows.
function Fx.levelUp(amount: number)
	if rapid("levelUp") then
		cue(if amount == -1 then "levelMax" elseif amount >= 10 then "levelUpMany" else "levelUp")
	end
end

-- A machine crossed a 10/25/50/100 mark (Levels): the loudest of the everyday sounds, it happens rarely.
function Fx.mark()
	cue("mark")
end

-- A mission card finished (Missions); every fifth one pays the big reward and sounds bigger.
function Fx.mission(big: boolean)
	cue(if big then "missionBig" else "mission")
end

-- Surprises: one alert for every arrival, a quiet tick per hit, and a burst that names the kind by ear.
-- The coin reward itself still flies and rings through Fx.collect, called by Surprises as before.
function Fx.surprise(kind: string, phase: string)
	if phase == "start" then
		Cues.fire("wonder")
		if rapid("surprise") then
			cue("surprise")
		end
	elseif phase == "hit" then
		if rapid("hit") then
			cue("hit")
		end
	elseif phase == "burst" then
		cue(
			if kind == "Balloon"
				then "balloonPop"
				elseif kind == "Meteor" then "meteorBurst"
				elseif kind == "Gourmet" then "gourmetGold"
				elseif kind == "Pinata" then "pinataBurst"
				else "event"
		)
	end
end

-- The free belt to the wallet just unlocked (Levels): manual collecting is over, once per run.
function Fx.belt()
	cue("belt")
end

-- Stars, trading and neighbors: each is a short cue behind its own minimum gap (minGap), so none can become a rattle.
local function limited(name: string)
	if rapid(name) then
		cue(name)
	end
end

function Fx.starLand()
	limited("starLand")
end

function Fx.starBuy()
	limited("starBuy")
end

function Fx.invite()
	limited("invite")
end

function Fx.tradeDone()
	cue("tradeDone")
end

-- A neighbor heart: received = a warm chime, sent = a small pop.
function Fx.heart(received: boolean)
	limited(if received then "heartGot" else "heartSent")
end

function Fx.firework()
	limited("firework")
end

function Fx.click()
	cue("click")
end

function Fx.notify()
	cue("notify")
end

-- Candy rain starts with a server notice.
function Fx.serverEvent()
	cue("event")
	cue("burp")
	Effects.ring(Effects.playerPoint() - Vector3.new(0, 2.5, 0), 1, 14, 0.8, palette[4])
end

-- Quiet background music; stop it with stopAmbient.
function Fx.startAmbient()
	init()
	Audio.startMusic()
end

function Fx.stopAmbient()
	Audio.stopMusic()
end

-- Positional factory hum at a world position, loudest nearby and silent beyond catalog.workRange.
-- Returns a handle with :SetLevel(0..1) and :Destroy().
function Fx.work(position: Vector3, level: number?): Audio.Handle
	init()
	return Audio.work(position, level)
end

function Fx.setMusic(volume: number)
	Audio.setBus("music", number(volume, 1))
end

function Fx.setEffects(volume: number)
	Audio.setBus("effects", number(volume, 1))
	Juice.setEffects(number(volume, 1) > 0)
end

-- World effects for Juice (confetti, rings, puffs) from the same pools and budgets as the rest of Fx.
Fx.stage = {
	confetti = function(at: Vector3, count: number, power: number, colors: { Color3 }, scale: number?)
		init()
		Effects.confetti(at, math.min(count, catalog.limits[profile].confetti), power, colors, scale)
	end,
	ring = function(at: Vector3, from: number, to: number, duration: number, color: Color3)
		init()
		Effects.ring(at, from, to, duration, color)
	end,
	puff = function(at: Vector3, from: number, to: number, duration: number, color: Color3)
		init()
		Effects.puff(at, from, to, duration, color)
	end,
}

function Fx.setProfile(name: "desktop" | "mobile")
	if catalog.limits[name] then
		profile = name
		ready = false
		init()
	end
end

-- Stops running effects and returns all parts to their pools. Models being popped get their exact old shape back.
function Fx.cancelAll()
	Loop.cancelAll()
end

-- Everything created by the module is removed; the next call builds it again.
function Fx.destroy()
	Loop.cancelAll()
	Audio.destroy()
	Parts.destroyAll()
	ready = false
end

function Fx.stats(): { [string]: number }
	local pooled, parts = Parts.count()
	local voices, audioObjects = Audio.stats()
	local folder = workspace:FindFirstChild("FxClient")
	return {
		running = Loop.count(),
		pooledParts = pooled,
		createdParts = parts,
		voices = voices,
		audioObjects = audioObjects,
		worldObjects = if folder then #folder:GetDescendants() else 0,
		hum = Audio.workCount(),
	}
end

Fx.test = {
	setManual = Loop.setManual,
	advance = Loop.advance,
	meter = Audio.meter,
	sounds = Audio.report,
	music = Audio.musicState,
	bus = Audio.busVolume,
}

return Fx
