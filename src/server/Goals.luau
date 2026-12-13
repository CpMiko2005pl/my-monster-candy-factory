--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local Daily = require(shared.Quests.Daily)
local purchases = require(shared.Purchases)
local features = require(shared.FeatureConfig)
local settings = require(shared.Settings)
local Net = require(script.Parent.Net)
local Goals = {}
local function roll(player: Player, e: any, now: number)
	local p = e.session.data
	local missing = features.speciesCount
	for i = 0, features.speciesCount - 1 do
		missing -= bit32.extract(p.album.mask, i)
	end
	local state, carry = Daily.roll(
		p.quests,
		now,
		{ count = p.count, rebirths = p.rebirths, undiscovered = missing, economy = purchases },
		player.UserId
	)
	p.quests = state
	if carry > 0 then
		p.coins += carry
		player:SetAttribute("Coins", p.coins)
	end
end
local function send(player: Player, e: any, now: number)
	Net.send(player, "Quests", Daily.view(e.session.data.quests, now))
end
function Goals.enter(player: Player, e: any)
	local p = e.session.data
	p.quests = Daily.load(p.quests)
	e.onlineAt = time()
	local now = os.time()
	roll(player, e, now)
	send(player, e, now)
end
function Goals.record(player: Player, e: any, event: string, amount: number?)
	local now = os.time()
	roll(player, e, now)
	local p = e.session.data
	p.quests = Daily.record(p.quests, event, amount or 1, e.rate, now)
	if event == "collect" and amount and e.rate > 0 then
		p.quests = Daily.record(p.quests, "feed", amount / e.rate, e.rate, now)
	end
	send(player, e, now)
end
function Goals.tick(player: Player, e: any, force: boolean)
	local seconds = time() - e.onlineAt
	if force or seconds >= settings.questInterval then
		e.onlineAt = time()
		Goals.record(player, e, "online", seconds)
	end
end
function Goals.claim(player: Player, e: any, name: string, arg: any): boolean
	local p = e.session.data
	local now = os.time()
	local coins = 0
	if name == "ClaimQuest" then
		roll(player, e, now)
		p.quests, coins = Daily.claim(p.quests, arg, now)
		send(player, e, now)
	else
		-- Codes are optional. Never reset a malformed or over-limit history and pay it again.
		local Redeem = require(script.Parent.Codes.Redeem)
		if e.leaving or e.session.state ~= "active" or e.session.expires <= os.time() then
			return false
		end
		if p.codes ~= nil and not Redeem.valid(p.codes) then
			Net.send(player, "CodeResult", "locked", 0)
			return false
		end
		local state, result = Redeem.redeem(Redeem.load(p.codes), arg, now, e.rate)
		if not Redeem.valid(state) then
			Net.send(player, "CodeResult", "locked", 0)
			return false
		end
		p.codes = state
		coins = result.coins
		Net.send(player, "CodeResult", result.reason, coins)
	end
	p.coins += coins
	return coins > 0
end
return Goals
