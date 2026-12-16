--!strict
-- Server rules of trading: invitations, the two offers, both-ready, the countdown and the swap.
-- No Roblox types are needed, so Lune tests run them with fake players and a fake Stars wallet.
-- The swap re-reads both wallets at the last moment, moves everything or nothing (with an undo
-- list), writes the trade id into both profile journals and only then asks for both saves.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Trade.Logic)
	else require("../../shared/Trade/Logic")
local Config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Trade.Config)
	else require("../../shared/Trade/Config")

export type Deps = {
	now: () -> number,
	allowed: (player: any) -> boolean, -- loaded session and a living character
	distance: (a: any, b: any) -> number, -- studs between the two characters, math.huge when unknown
	findPlayer: (userId: number) -> any?,
	name: (player: any) -> string,
	userId: (player: any) -> number,
	stars: (player: any) -> number,
	addStars: (player: any, n: number) -> boolean,
	takeStars: (player: any, n: number) -> boolean,
	items: (player: any) -> { [string]: number },
	giveItem: (player: any, id: string, n: number) -> boolean,
	removeItem: (player: any, id: string, n: number) -> boolean,
	knownItem: (id: string) -> boolean,
	tradeableItem: (id: string) -> boolean,
	itemInfo: (id: string) -> { nameKey: string?, icon: string? }?,
	requestsEnabled: (player: any) -> boolean,
	setRequestsEnabled: (player: any, enabled: boolean) -> boolean,
	mark: (player: any) -> string, -- rebirths/world stamp: any change ends an open trade
	profile: ((player: any) -> any?)?,
	journalHas: (player: any, id: string) -> boolean,
	journalAdd: (player: any, id: string) -> (),
	commitTrade: ((tx: any) -> boolean)?, -- durable ledger (Ledger.luau); absent = old in-memory swap only
	forgetTrade: ((player: any, id: string) -> ())?, -- drops the id from that player's ledger index after a save
	save: (player: any, partner: any) -> boolean,
	newId: () -> string,
	send: (player: any, kind: string, data: any) -> (),
}

type Invite = { from: any, to: any, expires: number }
type Session = {
	a: any,
	b: any,
	offers: { [any]: Logic.Offer },
	ready: { [any]: boolean },
	phase: string, -- "offer" | "countdown" | "saving"
	countdownEnd: number,
	shown: number,
	startedAt: number,
	marks: { [any]: string },
}

local Service = {}

function Service.new(deps: Deps)
	local self = {}
	local limiter = Logic.limiter()
	local incoming: { [any]: Invite } = {}
	local outgoing: { [any]: Invite } = {}
	local sessions: { [any]: Session } = {}

	local function other(session: Session, player: any): any
		return if session.a == player then session.b else session.a
	end

	local function note(player: any, key: string)
		deps.send(player, "closed", { key = key })
	end

	local function clearInvite(invite: Invite)
		if incoming[invite.to] == invite then
			incoming[invite.to] = nil
		end
		if outgoing[invite.from] == invite then
			outgoing[invite.from] = nil
		end
	end

	local function stateFor(player: any, session: Session): any
		local partner = other(session, player)
		local backpack = {}
		local owned = deps.items(player)
		local ids = {}
		for id, count in owned do
			if
				Logic.isId(id)
				and Logic.isAmount(count, 1, 2 ^ 53 - 1)
				and deps.knownItem(id)
				and deps.tradeableItem(id)
			then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		local info: { [string]: any } = {}
		local function describe(id: string)
			if info[id] == nil then
				local found = deps.itemInfo(id)
				info[id] = { nameKey = found and found.nameKey or nil, icon = found and found.icon or nil }
			end
		end
		for _, id in ids do
			describe(id)
			table.insert(backpack, { id = id, count = owned[id] })
		end
		for id in session.offers[player].items do
			describe(id)
		end
		for id in session.offers[partner].items do
			describe(id)
		end
		local countdown = 0
		if session.phase == "countdown" then
			countdown = math.max(0, math.ceil(session.countdownEnd - deps.now()))
		end
		return {
			partner = deps.userId(partner),
			partnerName = deps.name(partner),
			mine = Logic.copy(session.offers[player]),
			theirs = Logic.copy(session.offers[partner]),
			myReady = session.ready[player] == true,
			theirReady = session.ready[partner] == true,
			phase = session.phase,
			countdown = countdown,
			myStars = deps.stars(player),
			backpack = backpack,
			info = info,
		}
	end

	local function publish(session: Session)
		deps.send(session.a, "state", stateFor(session.a, session))
		deps.send(session.b, "state", stateFor(session.b, session))
	end

	local function close(session: Session, key: string)
		if sessions[session.a] == session then
			sessions[session.a] = nil
		end
		if sessions[session.b] == session then
			sessions[session.b] = nil
		end
		note(session.a, key)
		note(session.b, key)
	end

	local function validateOffer(player: any, offer: Logic.Offer): Logic.Offer?
		local clean = Logic.normalize(
			offer.stars,
			offer.items,
			deps.stars(player),
			deps.items(player),
			deps.knownItem,
			deps.tradeableItem
		)
		return clean
	end

	-- Moves both offers at once. Any failing step runs the undo list backwards, so a wallet can
	-- only ever show the state before the trade or after it, never a half of it.
	local function swap(session: Session)
		local a, b = session.a, session.b
		local offerA = validateOffer(a, session.offers[a])
		local offerB = validateOffer(b, session.offers[b])
		if
			offerA == nil
			or offerB == nil
			or not Logic.equal(offerA, session.offers[a])
			or not Logic.equal(offerB, session.offers[b])
		then
			close(session, "reasonChanged")
			return
		end
		if Logic.isEmpty(offerA) and Logic.isEmpty(offerB) then
			close(session, "reasonEmpty")
			return
		end
		local id = deps.newId()
		if type(id) ~= "string" or #id == 0 or #id > 64 or deps.journalHas(a, id) or deps.journalHas(b, id) then
			close(session, "reasonChanged")
			return
		end
		-- With a ledger, the committed tx is durable before either wallet moves. From
		-- here on the trade only ever finishes forward: settle() at the next login
		-- applies whatever a crash or a failed save left undone, exactly once.
		local committed = false
		if deps.commitTrade then
			local tx = {
				id = id,
				a = deps.userId(a),
				b = deps.userId(b),
				aGives = Logic.copy(offerA),
				bGives = Logic.copy(offerB),
			}
			if not deps.commitTrade(tx) then
				close(session, "reasonSave")
				return
			end
			committed = true
		end
		-- A leaving player loses API access before Runtime performs the final save.
		local profile = deps.profile
		local backups: { [any]: any } = {}
		if profile then
			for _, player in { a, b } do
				local p = profile(player)
				if p then
					backups[player] = { data = p, stars = p.stars, items = table.clone(p.items) }
				end
			end
		end
		local undo: { () -> () } = {}
		local function rollback()
			for i = #undo, 1, -1 do
				undo[i]()
			end
		end
		local function step(ok: boolean, undoFn: () -> ()): boolean
			if not ok then
				rollback()
				return false
			end
			table.insert(undo, undoFn)
			return true
		end
		local function moveOut(from: any, offer: Logic.Offer): boolean
			if offer.stars > 0 then
				if
					not step(deps.takeStars(from, offer.stars), function()
						deps.addStars(from, offer.stars)
					end)
				then
					return false
				end
			end
			for itemId, count in offer.items do
				if
					not step(deps.removeItem(from, itemId, count), function()
						deps.giveItem(from, itemId, count)
					end)
				then
					return false
				end
			end
			return true
		end
		local function moveIn(to: any, offer: Logic.Offer): boolean
			if offer.stars > 0 then
				if
					not step(deps.addStars(to, offer.stars), function()
						deps.takeStars(to, offer.stars)
					end)
				then
					return false
				end
			end
			for itemId, count in offer.items do
				if
					not step(deps.giveItem(to, itemId, count), function()
						deps.removeItem(to, itemId, count)
					end)
				then
					return false
				end
			end
			return true
		end
		if not moveOut(a, offerA) or not moveOut(b, offerB) or not moveIn(b, offerA) or not moveIn(a, offerB) then
			-- A committed tx is not undone by an in-memory failure either: the wallets
			-- above are rolled back to the pre-trade state, the journals stay clean,
			-- and settle() applies the tx at the next login of each side.
			close(session, if committed then "reasonSave" else "reasonChanged")
			return
		end
		deps.journalAdd(a, id)
		deps.journalAdd(b, id)
		-- Both saves can yield across another heartbeat or PlayerRemoving.
		session.phase = "saving"
		local savedA = deps.save(a, b)
		-- Without a ledger a failed first save must not persist the second wallet either.
		local savedB = (savedA or committed) and deps.save(b, a)
		if savedA and deps.forgetTrade then
			deps.forgetTrade(a, id)
		end
		if savedB and deps.forgetTrade then
			deps.forgetTrade(b, id)
		end
		if committed and (not savedA or not savedB) then
			-- Never roll a committed trade back: whichever profile saved is final, the
			-- other keeps its ledger entry and settles at its next login. The wallets
			-- in memory already show the finished trade on both sides.
			close(session, "reasonSave")
			return
		end
		if not savedA or not savedB then
			-- The journal keeps the id, so this trade can never be replayed; put the wallets back
			-- and try to persist that too. What stays consistent is each profile on its own.
			rollback()
			for player, old in backups do
				if profile and not profile(player) then
					old.data.stars, old.data.items = old.stars, old.items
				end
			end
			deps.save(a, b)
			deps.save(b, a)
			close(session, "reasonSave")
			return
		end
		sessions[a] = nil
		sessions[b] = nil
		deps.send(a, "done", { id = id })
		deps.send(b, "done", { id = id })
	end

	-- near=true is the click / proximity ask (Config.requestRadius). The chat command passes
	-- near=false, but accepting still needs Config.tradeRadius, checked in respond and tick.
	function self.request(from: any, targetId: any, near: boolean): boolean
		if from == nil or not deps.allowed(from) then
			return false
		end
		if not Logic.isAmount(targetId, 1, 2 ^ 53 - 1) then
			return false
		end
		local fromId = deps.userId(from)
		if targetId == fromId then
			return false
		end
		local target = deps.findPlayer(targetId)
		if target == nil or target == from then
			return false
		end
		if sessions[from] ~= nil or sessions[target] ~= nil then
			note(from, "reasonBusy")
			return false
		end
		local previous = outgoing[from]
		if previous ~= nil and previous.to == target then
			return false -- already asked: a repeat must not restart the timer
		end
		if not deps.allowed(target) then
			note(from, "reasonGone")
			return false
		end
		if not Logic.canRequest(limiter, fromId, targetId, deps.now()) then
			note(from, "reasonLimit")
			return false
		end
		if incoming[target] ~= nil then
			note(from, "reasonBusy")
			return false
		end
		if not deps.requestsEnabled(target) then
			note(from, "reasonOff")
			return false
		end
		if near and not (deps.distance(from, target) <= Config.requestRadius) then
			note(from, "reasonFar")
			return false
		end
		if previous ~= nil then
			clearInvite(previous)
			deps.send(previous.to, "inviteGone", {})
		end
		local invite: Invite = { from = from, to = target, expires = deps.now() + Config.inviteSeconds }
		incoming[target] = invite
		outgoing[from] = invite
		Logic.recordRequest(limiter, fromId, targetId, deps.now())
		deps.send(target, "invite", { from = fromId, name = deps.name(from), seconds = Config.inviteSeconds })
		deps.send(from, "invited", { to = targetId, name = deps.name(target), seconds = Config.inviteSeconds })
		return true
	end

	function self.respond(player: any, accept: any): boolean
		if player == nil or type(accept) ~= "boolean" then
			return false
		end
		local invite = incoming[player]
		if invite == nil then
			return false
		end
		clearInvite(invite)
		if deps.now() >= invite.expires then
			note(invite.from, "reasonExpired")
			deps.send(player, "inviteGone", {})
			return false
		end
		if not accept then
			note(invite.from, "reasonDeclined")
			deps.send(player, "inviteGone", {})
			return true
		end
		local from = invite.from
		if not deps.allowed(from) or not deps.allowed(player) or sessions[from] ~= nil or sessions[player] ~= nil then
			note(from, "reasonGone")
			note(player, "reasonGone")
			return false
		end
		if not (deps.distance(from, player) <= Config.tradeRadius) then
			note(from, "reasonFar")
			note(player, "reasonFar")
			return false
		end
		local session: Session = {
			a = from,
			b = player,
			offers = { [from] = Logic.empty(), [player] = Logic.empty() },
			ready = { [from] = false, [player] = false },
			phase = "offer",
			countdownEnd = 0,
			shown = -1,
			startedAt = deps.now(),
			marks = { [from] = deps.mark(from), [player] = deps.mark(player) },
		}
		sessions[from] = session
		sessions[player] = session
		publish(session)
		return true
	end

	function self.setOffer(player: any, stars: any, items: any): boolean
		local session = sessions[player]
		if session == nil or session.phase == "saving" or not deps.allowed(player) then
			return false
		end
		local offer =
			Logic.normalize(stars, items, deps.stars(player), deps.items(player), deps.knownItem, deps.tradeableItem)
		if offer == nil then
			deps.send(player, "state", stateFor(player, session)) -- snap the window back to the truth
			return false
		end
		if Logic.equal(offer, session.offers[player]) and session.phase == "offer" then
			return true
		end
		session.offers[player] = offer
		session.phase = "offer" -- any change also stops a running countdown
		session.countdownEnd = 0
		session.ready[session.a] = false
		session.ready[session.b] = false
		publish(session)
		return true
	end

	function self.setReady(player: any, ready: any): boolean
		local session = sessions[player]
		if session == nil or session.phase == "saving" or type(ready) ~= "boolean" or not deps.allowed(player) then
			return false
		end
		if session.phase == "countdown" then
			if ready then
				return false
			end
			session.phase = "offer"
			session.countdownEnd = 0
			session.ready[session.a] = false
			session.ready[session.b] = false
			publish(session)
			return true
		end
		session.ready[player] = ready
		if ready and session.ready[session.a] and session.ready[session.b] then
			if Logic.isEmpty(session.offers[session.a]) and Logic.isEmpty(session.offers[session.b]) then
				session.ready[session.a] = false
				session.ready[session.b] = false
				deps.send(session.a, "note", { key = "reasonEmpty" })
				deps.send(session.b, "note", { key = "reasonEmpty" })
				publish(session)
				return true
			end
			if
				validateOffer(session.a, session.offers[session.a]) == nil
				or validateOffer(session.b, session.offers[session.b]) == nil
			then
				session.ready[session.a] = false
				session.ready[session.b] = false
				deps.send(session.a, "note", { key = "reasonChanged" })
				deps.send(session.b, "note", { key = "reasonChanged" })
				publish(session)
				return true
			end
			session.phase = "countdown"
			session.countdownEnd = deps.now() + Config.countdownSeconds
			session.shown = -1
		end
		publish(session)
		return true
	end

	function self.cancel(player: any): boolean
		local session = sessions[player]
		if session ~= nil then
			if session.phase == "saving" then
				return false
			end
			close(session, "reasonCancel")
			return true
		end
		local invite = outgoing[player] or incoming[player]
		if invite ~= nil then
			clearInvite(invite)
			deps.send(invite.to, "inviteGone", {})
			deps.send(invite.from, "inviteGone", {})
			return true
		end
		return false
	end

	function self.setRequests(player: any, enabled: any): boolean
		if player == nil or type(enabled) ~= "boolean" or not deps.allowed(player) then
			return false
		end
		if not deps.setRequestsEnabled(player, enabled) then
			return false
		end
		if not enabled then
			local invite = incoming[player]
			if invite ~= nil then
				clearInvite(invite)
				note(invite.from, "reasonOff")
				deps.send(player, "inviteGone", {})
			end
		end
		deps.send(player, "settings", { requests = enabled })
		return true
	end

	function self.sync(player: any): boolean
		if player == nil or not deps.allowed(player) then
			return false
		end
		deps.send(player, "settings", { requests = deps.requestsEnabled(player) })
		local session = sessions[player]
		if session ~= nil then
			deps.send(player, "state", stateFor(player, session))
		end
		return true
	end

	-- One entry point for the remote: exact action names and argument counts, everything else
	-- is dropped here before any rule runs.
	function self.handle(player: any, action: any, ...: any): boolean
		local count = select("#", ...)
		local a, b = ...
		if action == "request" then
			return count == 1 and self.request(player, a, true)
		elseif action == "respond" then
			return count == 1 and self.respond(player, a)
		elseif action == "offer" then
			return (count == 1 or count == 2) and self.setOffer(player, a, b)
		elseif action == "ready" then
			return count == 1 and self.setReady(player, a)
		elseif action == "cancel" then
			return count == 0 and self.cancel(player)
		elseif action == "setRequests" then
			return count == 1 and self.setRequests(player, a)
		elseif action == "sync" then
			return count == 0 and self.sync(player)
		end
		return false
	end

	function self.tick()
		local now = deps.now()
		for _, invite in table.clone(incoming) do
			if now >= invite.expires and incoming[invite.to] == invite then
				clearInvite(invite)
				note(invite.from, "reasonExpired")
				deps.send(invite.to, "inviteGone", {})
			end
		end
		local seen: { [Session]: boolean } = {}
		for _, session in table.clone(sessions) do
			if seen[session] then
				continue
			end
			seen[session] = true
			if sessions[session.a] ~= session or session.phase == "saving" then
				continue
			end
			if now - session.startedAt > Config.sessionSeconds then
				close(session, "reasonExpired")
			elseif not deps.allowed(session.a) or not deps.allowed(session.b) then
				close(session, "reasonGone")
			elseif
				deps.mark(session.a) ~= session.marks[session.a] or deps.mark(session.b) ~= session.marks[session.b]
			then
				close(session, "reasonCancel") -- rebirth or a world change resets the player
			elseif not (deps.distance(session.a, session.b) <= Config.tradeRadius) then
				close(session, "reasonFar")
			elseif session.phase == "countdown" then
				if now >= session.countdownEnd then
					swap(session)
				else
					local shown = math.ceil(session.countdownEnd - now)
					if shown ~= session.shown then
						session.shown = shown
						publish(session)
					end
				end
			end
		end
	end

	function self.leave(player: any)
		local session = sessions[player]
		if session ~= nil and session.phase ~= "saving" then
			close(session, "reasonGone")
		end
		local invite = outgoing[player] or incoming[player]
		if invite ~= nil then
			clearInvite(invite)
			deps.send(invite.to, "inviteGone", {})
			note(invite.from, "reasonGone")
		end
		Logic.forget(limiter, deps.userId(player))
	end

	function self.busy(player: any): boolean
		return sessions[player] ~= nil
	end

	return self
end

return Service
