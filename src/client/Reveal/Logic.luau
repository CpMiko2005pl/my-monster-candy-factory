--!strict
-- Pure rules of the step-by-step HUD and of the "next flavor" teaser. No Roblox services, so Lune tests it.
-- See docs/ODSLONA.md.

export type State = {
	purchases: number, -- Count of the own factory
	rebirths: number,
	canRebirth: boolean,
	albumFound: number, -- species already in the album
	petMask: number, -- Player attribute "Pets"
	owned: boolean, -- owns a pass
	seconds: number, -- play time of this visit
}
export type Item = { id: string, kind: string }
export type Machine = { index: number, id: string, flavor: string, remaining: number }

local Logic = {}

-- Menu keys and the launchers next to the menu. "settings" is always there: music and language must stay reachable.
Logic.keys = table.freeze({ "shop", "album", "gift", "rebirth", "pets", "quests", "settings" })
Logic.giftSeconds = 120 -- gift and daily tasks appear after two minutes
Logic.shopAt = 9 -- "In the first 10 minutes the game does not talk about the shop" (DESIGN.md)
Logic.veteranPurchases = 4 -- a saved factory this far along is not a new player
Logic.padSeconds = 60 -- a pad ahead shows its price when it is within a minute of income

function Logic.new(): State
	return { purchases = 0, rebirths = 0, canRebirth = false, albumFound = 0, petMask = 0, owned = false, seconds = 0 }
end

-- A player with an old save has everything at once; decided once, when the first state arrives.
function Logic.veteran(s: State): boolean
	return s.rebirths > 0 or s.purchases >= Logic.veteranPurchases or s.albumFound > 0 or s.petMask > 0 or s.owned
end

function Logic.unlocked(s: State, legacy: boolean): { [string]: boolean }
	local all = legacy or s.rebirths > 0
	local later = s.seconds >= Logic.giftSeconds
	return {
		settings = true,
		shop = all or s.owned or s.purchases >= Logic.shopAt,
		album = all or s.albumFound > 0,
		gift = all or later,
		quests = all or later,
		pets = all or s.petMask > 0,
		rebirth = all or s.canRebirth,
	}
end

function Logic.flavorOf(id: string): string
	return (string.gsub(id, "_machine$", ""))
end

-- The nearest machine that is not bought yet. remaining counts the machine itself: 1 is the very next purchase.
function Logic.nextMachine(items: { Item }, count: number): Machine?
	for i = math.max(count, 0) + 1, #items do
		local item = items[i]
		if item.kind == "machine" then
			return { index = i, id = item.id, flavor = Logic.flavorOf(item.id), remaining = i - count }
		end
	end
	return nil
end

-- A sign for a pad ahead only when its price is near; the pad under your feet always shows it.
function Logic.padVisible(ahead: number, price: number, coins: number, income: number): boolean
	return ahead <= 0 or price <= coins + Logic.padSeconds * math.max(income, 0)
end

return table.freeze(Logic)
