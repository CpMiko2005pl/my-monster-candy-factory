--!strict
local player = game:GetService("Players").LocalPlayer
local short = require(game:GetService("ReplicatedStorage").Shared.Format)
local Scope = require(script.Parent.Scope)
local Holiday = require(script.Parent.Parent.Holiday)
local Fx = require(script.Parent.Parent.Fx)
local Reveal = require(script.Parent.Parent.Reveal)
local Network = require(script.Parent.Network)

return function(net: typeof(Network()), hud: any)
	local scope = Scope.new()
	local pending: any = nil
	local sites: { [Model]: any } = {}
	local function deliver()
		if not pending or pending.expiresAt <= workspace:GetServerTimeNow() then
			return
		end
		for factory, site in sites do
			if factory.Parent and factory.Parent:GetAttribute("Owner") == player.UserId then
				site.gourmet(pending)
				return
			end
		end
	end
	net.on("GourmetOrder", function(order)
		pending = order
		deliver()
		Fx.notify()
	end)
	net.on("GourmetResult", function(id, ok, amount)
		if pending and pending.id == id then
			pending = nil
		end
		for factory, site in sites do
			if factory.Parent and factory.Parent:GetAttribute("Owner") == player.UserId then
				site.gourmetResult(id, ok)
			end
		end
		if ok then
			hud.notify("coins", "+" .. short(amount))
			Fx.notify()
		end
	end)
	local function attach(plot: Instance, m: Model)
		local customers = script.Parent.Parent:FindFirstChild("Customers")
		local monsters = script.Parent.Parent:FindFirstChild("Monsters")
		if not customers or not customers:IsA("ModuleScript") or not monsters or not monsters:IsA("ModuleScript") then
			return function() end
		end
		local provider = require(monsters)
		local site = require(customers).start({
			factory = m,
			monsters = {
				create = function(species: string, parent: Instance, at: CFrame)
					local actor = provider.create(species, parent, at)
					Holiday.hat(actor.model)
					local eat = actor.eat
					-- the first monster of the player's own factory that eats a new machine's flavor gets a close-up
					actor.eat = function(a: any, b: any): number
						local flavor: string = if a == actor then b else a
						if plot:GetAttribute("Owner") == player.UserId then
							Reveal.eaten(flavor, actor.model)
						end
						return eat(a, b)
					end
					return actor
				end,
			},
			serve = function(id: number)
				if plot:GetAttribute("Owner") == player.UserId then
					net.send("ServeGourmet", id)
				end
			end,
		})
		sites[m] = site
		local changed = plot:GetAttributeChangedSignal("Owner"):Connect(deliver)
		deliver()
		return function()
			changed:Disconnect()
			sites[m] = nil
			site.destroy()
		end
	end
	scope.add(function()
		for _, site in sites do
			site.destroy()
		end
		table.clear(sites)
	end)
	return { attach = attach, destroy = scope.destroy }
end
