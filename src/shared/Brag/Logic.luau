--!strict
-- Pure brag rules: the overhead tag text, which changes are worth an announcement,
-- and the one-per-cooldown gate. The first sight of a player is a baseline and never announces.
local Config = if script then require(script.Parent.Config) else require("./Config")

export type Seen = { rebirths: number, count: number, album: boolean, galaxy: boolean }

local Logic = {}

-- "★ 3 · 18/24", plus a gold diamond when the album is full. Shown over the head.
function Logic.tag(rebirths: number, count: number, total: number, albumFull: boolean): string
	local text =
		string.format("★ %d · %d/%d", math.max(0, math.floor(rebirths)), math.max(0, math.floor(count)), total)
	if albumFull then
		text ..= " ◆"
	end
	return text
end

function Logic.seen(rebirths: number, count: number, albumFull: boolean, galaxy: boolean): Seen
	return { rebirths = rebirths, count = count, album = albumFull, galaxy = galaxy }
end

-- Kinds crossed since `seen`, in the order they should be read out. Going back (a fresh
-- rebirth run, a read that lost a flag) only resets the baseline, it never announces.
function Logic.crossed(seen: Seen, rebirths: number, albumFull: boolean, galaxy: boolean): { string }
	local kinds: { string } = {}
	if galaxy and not seen.galaxy then
		table.insert(kinds, "galaxy")
	end
	if rebirths > seen.rebirths then
		table.insert(kinds, "rebirth")
	end
	if albumFull and not seen.album then
		table.insert(kinds, "album")
	end
	return kinds
end

-- Server-wide gate: one announcement per cooldown, a short queue so two rare moments
-- in the same seconds both get said, the rest is dropped instead of spamming the chat zone.
function Logic.gate()
	local lastAt = -math.huge
	local queue: { { kind: string, name: string } } = {}
	local self = {}

	function self.offer(kind: string, name: string): boolean
		if type(kind) ~= "string" or type(name) ~= "string" or name == "" then
			return false
		end
		if #queue >= Config.queueLimit then
			return false
		end
		for _, item in queue do
			if item.kind == kind and item.name == name then
				return false
			end
		end
		table.insert(queue, { kind = kind, name = name })
		return true
	end

	-- The next announcement allowed out right now, or nil.
	function self.take(now: number): { kind: string, name: string }?
		if #queue == 0 or now - lastAt < Config.announceCooldown then
			return nil
		end
		lastAt = now
		return table.remove(queue, 1)
	end

	function self.pending(): number
		return #queue
	end

	return self
end

return Logic
