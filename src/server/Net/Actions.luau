--!strict
local server = script.Parent.Parent
local shared = game:GetService("ReplicatedStorage").Shared
local E = require(shared.Economy)
local C = require(shared.Purchases)
local S = require(shared.Settings)
local Social = require(server.Social)
local Pets = require(server.Pets)
local Goals = require(server.Goals)
local Orders = require(server.Orders)
local Profile = require(server.Profile)
local Factory = require(server.Factory)
local Upgrades = require(server.Upgrades)
local Levels = require(server.Levels)
local Commerce = require(server.Commerce)
local analytics = require(server.Services).analytics
local Net = require(script.Parent)
return function(entries: any, progress: any, inside: any, step: () -> (), refresh: any)
	return function(player: Player, name: string, a: any, b: any)
		local e = entries[player]
		if e and e.model and not e.leaving and e.session.state == "saving" and name == "SetSetting" then
			Net.snapshot(player, e)
			return
		end
		local p: any = progress(player)
		if not e or not p or e.plot:GetAttribute("Owner") ~= player.UserId then
			return
		end
		if name == "Like" then
			if Social.like(player, a) then
				Net.send(player, "Notice", "like")
			end
			return
		end
		local m = e.model :: Model
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local h = char and char:FindFirstChildOfClass("Humanoid")
		if
			not root
			or not root:IsA("BasePart")
			or not h
			or h.Health <= 0
			or not ((root.Position - e.plot:GetPivot().Position).Magnitude <= S.requestRadius)
		then
			return
		end
		local function rebuild()
			if e.order.flavor ~= "" then
				Net.send(player, "GourmetResult", e.order.id, false, 0)
			end
			-- Order ids stay unique for the session: a stale request must not match a fresh order.
			local fresh = Orders.new()
			fresh.id = e.order.id
			e.order = fresh
			m:Destroy()
			e.model = Factory.restore(e.plot, p)
		end
		if name == "Rebirth" and inside(root.Position, m.Pad) then
			step()
			local before = p.coins
			if E.rebirth(C, p) then
				analytics.rebirth(player, p.rebirths, before)
				-- A pack quote must not outlive the factory it was priced on.
				p.quotes, e.quotes = nil, nil
				Upgrades.rebirth(e)
				rebuild()
				refresh(player, e)
				Goals.record(player, e, "rebirth")
			end
		elseif name == "BuyRecipe" or name == "RefundRecipes" then
			step()
			local before = p.count
			if Upgrades.change(e, name, a, os.time()) then
				if p.count < before then
					rebuild()
				end
				if char then
					Commerce.character(char, e)
				end
				refresh(player, e)
			end
		elseif name == "LevelUp" then
			step()
			if Levels.up(player, e, a, b) > 0 then
				step() -- publishes the new Income at once
				require(server.Missions).record(player, e, "level")
			end
		elseif name == "ClaimQuest" or name == "RedeemCode" then
			if Goals.claim(player, e, name, a) then
				refresh(player, e)
			end
		elseif name == "ChoosePet" then
			if Pets.choose(p, a) then
				Pets.sync(player, p)
			end
		elseif name == "ClaimGift" or name == "ClaimHoliday" then
			local coins = if name == "ClaimGift" then Profile.claim(p, os.time()) else Profile.holiday(p, os.time())
			if coins > 0 then
				analytics.earn(player, "gift", coins, p.coins)
				Net.send(player, "Notice", "gift", coins)
				refresh(player, e)
			end
		elseif name == "ServeGourmet" and (root.Position - e.plot:GetPivot().Position).Magnitude <= S.serveRadius then
			step()
			local oldAlbum = p.album
			if Orders.serve(player, e, a) then
				refresh(player, e)
				Goals.record(player, e, "gourmet")
				if p.album ~= oldAlbum then
					Goals.record(player, e, "discover")
				end
			end
		elseif name == "SetSetting" then
			p.settings = table.clone(p.settings)
			p.settings[a] = b
			Net.snapshot(player, e)
		elseif name == "ShopOpened" then
			analytics.shopOpen(player)
		elseif name == "Quote" then
			Commerce.quote(player, e)
		end
	end
end
