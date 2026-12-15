--!strict
-- Server side of clicking. No Roblox types are needed, so Lune tests run the real rules with a fake environment.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Clicks.Logic)
	else require("../../shared/Clicks/Logic")
local Config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Clicks.Config)
	else require("../../shared/Clicks/Config")

export type Deps = {
	now: () -> number, -- monotonic seconds
	serverNow: () -> number, -- the clock clients share (Workspace:GetServerTimeNow)
	allowed: (player: any) -> boolean, -- own factory, alive, close enough, session active
	rate: (player: any) -> number, -- normal income per second
	pay: (player: any, coins: number) -> (), -- adds coins to the saved progress
	publish: (player: any, key: string, value: number) -> (), -- Combo and FeverUntil attributes
}

local Service = {}

function Service.new(deps: Deps)
	local states: { [any]: Logic.State } = {}
	local lastTap: { [any]: number } = {}
	local shown: { [any]: { combo: number, fever: number } } = {}
	local self = {}

	local function stateOf(player: any): Logic.State
		local s = states[player]
		if not s then
			s = Logic.new(deps.now())
			states[player] = s
			lastTap[player] = deps.now()
			shown[player] = { combo = -1, fever = -1 }
		end
		return s
	end

	local function show(player: any, s: Logic.State, now: number)
		local seen = shown[player]
		local combo = math.floor(s.combo + 0.5)
		if seen.combo ~= combo then
			seen.combo = combo
			deps.publish(player, "Combo", combo)
		end
		local fever = if now < s.feverUntil then s.feverUntil - now + deps.serverNow() else 0
		if (fever == 0) ~= (seen.fever == 0) or math.abs(fever - seen.fever) > 0.5 then
			seen.fever = fever
			deps.publish(player, "FeverUntil", fever)
		end
	end

	-- Returns the coins paid for this packet.
	function self.tap(player: any, count: number): number
		if type(count) ~= "number" or count ~= count or count < 1 or not deps.allowed(player) then
			return 0
		end
		local now = deps.now()
		local s = stateOf(player)
		local dt = math.max(now - lastTap[player], 0)
		lastTap[player] = now
		Logic.settle(s, now)
		local rate = deps.rate(player)
		Logic.refill(s, now, dt, rate)
		local k = Logic.accept(s, math.floor(count))
		if k == 0 then
			return 0
		end
		-- The Frenzy rate applies to taps that arrive while it runs, the one that starts it pays the normal rate.
		local coins = Logic.pay(s, now, k, rate)
		local started = Logic.tap(s, now, k)
		if script then
			require(script.Parent.Parent.Missions).tap(player, k, started)
		end
		if coins > 0 then
			deps.pay(player, coins)
		end
		show(player, s, now)
		return coins
	end

	-- Starts a Frenzy right now without taps (the playtime gift, see docs/PREZENTY.md).
	-- Same state and limits as a bar filled by tapping, so the gift pays no more than play does.
	function self.forceFever(player: any): boolean
		-- No plot check here: the gift already checked its own, and taps still need `allowed` to pay.
		local now = deps.now()
		local s = stateOf(player)
		Logic.settle(s, now)
		s.combo = Config.comboMax
		s.feverUntil = now + Config.feverSeconds
		s.cooldownUntil = s.feverUntil + Config.cooldown
		s.fevers += 1
		show(player, s, now)
		return true
	end

	-- Lets the bar drain and the Frenzy end while nobody taps. Call a few times per second.
	function self.step()
		local now = deps.now()
		for player, s in states do
			Logic.settle(s, now)
			show(player, s, now)
		end
	end

	function self.remove(player: any)
		states[player] = nil
		lastTap[player] = nil
		shown[player] = nil
	end

	function self.state(player: any): Logic.State?
		return states[player]
	end
	return self
end

return Service
