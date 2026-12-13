--!strict
local Scope = require(script.Parent.Scope)
local Guide = require(script.Parent.Parent.Guide)
local Fx = require(script.Parent.Parent.Fx)
local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage").Shared
local purchases = require(shared.Purchases).purchases
local locale = require(shared.Locale)
local polish = {
	"Maszyna truskawkowa",
	"Okienko",
	"Lukrownica",
	"Kwaśna limonka",
	"Ściany w paski",
	"Posypka",
	"Maszyna chili",
	"Drugie okienko",
	"Dach i neon",
	"Napój gazowany",
	"Czekoladowy wodospad",
	"Lodowa mięta",
	"Piętro",
	"Galaretka",
	"Pomocnicy",
	"Pakowarka",
	"Grom",
	"Słodki ogród",
	"Turbo taśmy",
	"Galaktyka",
	"Tęczowy lukier",
	"Zamkowa wieża",
	"Królewskie okienko",
	"Złoty komin",
}
local function bind(m: Model, pad: BasePart, pile: BasePart, hud: any)
	local scope = Scope.new()
	local count = m:GetAttribute("Count") or 0
	local amount = m:GetAttribute("Amount") or 0
	local function coins()
		return player:GetAttribute("Coins") or 0
	end
	local function income()
		return player:GetAttribute("Income") or 0
	end
	local function offer()
		local item = purchases[count + 1]
		local pl = hud.language() == "pl"
		return {
			name = if not item then locale[hud.language()].rebirth elseif pl then polish[count + 1] else item.name,
			price = m:GetAttribute("Price") or 0,
			caption = if not item then (if pl then "Od początku" else "Start over") elseif pl then "GRATIS" else "FREE",
			id = item and item.id,
			kind = item and item.kind,
		}
	end
	local buy = Guide.pad(pad, offer())
	local cash = Guide.pile(pile, amount, income())
	local lead = Guide.lead(function()
		local pick = Guide.logic.pick({
			purchases = count,
			coins = coins(),
			pileAmount = amount,
			nextPrice = m:GetAttribute("Price"),
		})
		return (if pick == "pad" then pad elseif pick == "pile" then pile else nil), count
	end)
	scope.add(buy.destroy)
	scope.add(cash.destroy)
	scope.add(lead.destroy)
	local function refresh()
		buy.update(coins(), offer())
	end
	refresh()
	scope.listen(hud.languageChanged, refresh)
	scope.listen(player:GetAttributeChangedSignal("Coins"), function()
		buy.update(coins())
	end)
	scope.listen(player:GetAttributeChangedSignal("Income"), function()
		cash.update(amount, income())
	end)
	scope.listen(m:GetAttributeChangedSignal("Price"), refresh)
	local pending: string? = nil
	local function highlight(item: Instance)
		if item.Name == pending and item:IsA("Model") and item:FindFirstChildWhichIsA("BasePart", true) then
			pending = nil
			Fx.purchase(item)
		end
	end
	scope.listen(m.DescendantAdded, function(part)
		if pending and part:IsA("BasePart") then
			local item = m:FindFirstChild(pending)
			if item then
				highlight(item)
			end
		end
	end)
	scope.listen(m:GetAttributeChangedSignal("Count"), function()
		local old = count
		count = m:GetAttribute("Count") or 0
		refresh()
		lead.poke()
		if count > old and purchases[count] then
			pending = purchases[count].id
			local item = m:FindFirstChild(purchases[count].id)
			if item then
				highlight(item)
			end
		end
	end)
	scope.listen(m:GetAttributeChangedSignal("Amount"), function()
		local old = amount
		amount = m:GetAttribute("Amount") or 0
		cash.update(amount, income())
		if amount < old then
			lead.poke()
			Fx.collect(pile.Position, Guide.logic.stage(old, income()))
		end
	end)
	return scope.destroy
end

return function(plot: Instance, m: Model, hud: any)
	local scope = Scope.new()
	local stop: (() -> ())? = nil
	local function refresh()
		local pad = m:FindFirstChild("Pad")
		local pile = m:FindFirstChild("Pile")
		if
			plot:GetAttribute("Owner") == player.UserId
			and pad
			and pad:IsA("BasePart")
			and pile
			and pile:IsA("BasePart")
			and m:GetAttribute("Count") ~= nil
		then
			if not stop then
				stop = bind(m, pad, pile, hud)
			end
		elseif stop then
			stop()
			stop = nil
		end
	end
	scope.listen(plot:GetAttributeChangedSignal("Owner"), refresh)
	scope.listen(m.ChildAdded, refresh)
	scope.listen(m.ChildRemoved, refresh)
	scope.listen(m:GetAttributeChangedSignal("Count"), refresh)
	scope.add(function()
		if stop then
			stop()
		end
	end)
	refresh()
	return scope.destroy
end
