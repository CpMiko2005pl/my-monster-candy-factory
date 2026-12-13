--!strict
local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage").Shared
local purchases = require(shared.Purchases).purchases
local species = require(shared.MonsterSpecies).list
local lifetime = require(shared.FeatureConfig).orderLifetime
local Queue = require(script.Queue)
local Lane = require(script.Lane)
local bubble = require(script.Bubble)
local Quality = require(script.Parent.Quality)

type ReturnTypeLane = { destroy: () -> (), step: (number, number, { Vector3 }) -> number }
type ReturnTypeBubble = { destroy: () -> (), update: (number, boolean, boolean?) -> () }
type Options = { factory: Model, monsters: Lane.Provider, serve: ((number) -> ())? }
type Order = { id: number, flavor: string, expiresAt: number, species: number | string }
type Site = { distance: number, at: Vector3, nextAt: number, quota: number, update: (number, number, { Player }) -> () }
local sites: { Site } = {}
local connection: RBXScriptConnection? = nil
local Customers = {}
local activeOrder: (() -> ())? = nil

local function tickAll()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = time()
	for _, site in sites do
		site.distance = (camera.CFrame.Position - site.at).Magnitude
	end
	table.sort(sites, function(a, b)
		return a.distance < b.distance
	end)
	local people = players:GetPlayers()
	for rank, site in sites do
		local quota = if rank <= 6 then Quality.guests(Queue.budget(rank, site.distance)) else 0
		if site.quota ~= quota or now >= site.nextAt then
			site.quota = quota
			site.nextAt = now + (if site.distance > 75 then 0.2 else 1 / 40)
			site.update(now, quota, people)
		end
	end
end

function Customers.start(options: Options)
	local factory = options.factory
	local origin = factory:GetPivot()
	local provider = options.monsters
	local serve = options.serve
	local root = Instance.new("Folder")
	root.Name = "Customers"
	root.Parent = factory
	local lanes: { [number]: ReturnTypeLane } = {}
	local menu: { string } = {}
	local windows, count = 0, -1
	local sequence = math.random(1, #species)
	local function pick()
		sequence = sequence % (#species - 1) + 1
		return species[sequence].id
	end
	local stopped = false
	local current: Order? = nil
	local guest: Lane.Monster? = nil
	local ui: ReturnTypeBubble? = nil
	local deadline, finish, lastId = 0, 0, 0
	local pending, leaving = false, false
	local result: boolean? = nil
	local spot = origin * CFrame.new(28.5, 0.61, 10) * CFrame.Angles(0, math.rad(125), 0)
	local podium = Instance.new("Part")
	podium.Name = "GourmetSpot"
	podium.Anchored = true
	podium.CanCollide = false
	podium.CanTouch = false
	podium.CanQuery = false
	podium.Shape = Enum.PartType.Cylinder
	podium.Size = Vector3.new(0.21, 4.7, 4.7)
	podium.CFrame = origin * CFrame.new(28.5, 0.505, 10) * CFrame.Angles(0, 0, math.pi / 2)
	podium.Color = Color3.fromHex("FFCA44")
	podium.Material = Enum.Material.Neon
	podium.Transparency = 1
	podium.Parent = root
	local exit = origin * CFrame.new(39, 0, 14) * CFrame.Angles(0, -math.pi / 2, 0)
	local function removeGuest()
		if podium.Parent then
			podium.Transparency = 1
		end
		if ui then
			ui.destroy()
			ui = nil
		end
		if guest then
			guest.destroy()
			guest = nil
		end
		current = nil
		if activeOrder == removeGuest then
			activeOrder = nil
		end
	end
	local function gourmetResult(id: number, ok: boolean)
		if not current or current.id ~= id or result ~= nil or not guest then
			return
		end
		result = ok
		finish = time() + (if ok then guest.eat(current.flavor) else 1.4)
	end
	local function gourmet(order: Order)
		local remaining = order.expiresAt - workspace:GetServerTimeNow()
		if stopped or not serve or order.id <= lastId or remaining <= 0 then
			return
		end
		local _, available = Queue.offer(purchases, factory:GetAttribute("Count") or 0)
		if not table.find(available, order.flavor) then
			return
		end
		removeGuest()
		if activeOrder then
			activeOrder()
		end
		activeOrder = removeGuest
		current = order
		lastId = order.id
		deadline = time() + remaining
		pending, leaving, result = false, false, nil
		local id = order.species
		local entry = if type(id) == "number" then species[id] else nil
		local speciesId = if type(id) == "string" then id elseif entry then entry.id else species[#species].id
		podium.Transparency = 0.12
		guest = provider.create(speciesId, root, spot)
		guest.idle()
		local submit = serve
		ui = bubble(spot.Position, order.flavor, Lane.color(order.flavor), function()
			if current == order and not pending and result == nil and time() < deadline then
				pending = true
				submit(order.id)
			end
		end)
	end

	local stats = { visible = 0, updates = 0 }
	local obstacles: { Vector3 } = {}
	local site: Site = {
		at = origin * Vector3.new(30, 0, -5),
		distance = 0,
		nextAt = 0,
		quota = 0,
		update = function(now, quota, people)
			stats.updates += 1
			local bought = factory:GetAttribute("Count") or 0
			if count ~= bought then
				if bought < count then
					for _, lane in lanes do
						lane.destroy()
					end
					table.clear(lanes)
					removeGuest()
				end
				count = bought
				local unlocked, flavors = Queue.offer(purchases, count)
				windows = unlocked
				table.clear(menu)
				for _, f in flavors do
					table.insert(menu, f)
				end
			end
			table.clear(obstacles)
			for _, player in people do
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					local p = origin:PointToObjectSpace(hrp.Position)
					if p.X > 25 and p.X < 54 and math.abs(p.Y) < 6 then
						table.insert(obstacles, Vector3.new(p.X, 0, p.Z))
					end
				end
			end
			local visible = 0
			for i = 1, windows do
				local cap = math.min(5, math.floor((quota + windows - i) / windows))
				if cap > 0 then
					if not lanes[i] then
						lanes[i] = Lane.new(root, origin, i, menu, provider, pick)
					end
					visible += lanes[i].step(now, cap, obstacles)
				elseif lanes[i] then
					lanes[i].destroy()
					lanes[i] = nil
				end
			end
			if current and guest then
				if result == nil and now >= deadline + (if pending then 2 else 0) then
					gourmetResult(current.id, false)
				end
				if result ~= nil and now >= finish then
					if leaving then
						removeGuest()
					else
						if ui then
							ui.destroy()
							ui = nil
						end
						podium.Transparency = 1
						guest.walkTo(exit)
						leaving = true
						finish = now + 1.65
					end
				end
				if ui then
					ui.update((deadline - now) / lifetime, pending, result)
				end
			end
			stats.visible = visible + (if guest then 1 else 0)
		end,
	}
	table.insert(sites, site)
	if not connection then
		connection = game:GetService("RunService").PreRender:Connect(tickAll)
	end
	local cleanup: RBXScriptConnection?
	local function destroy()
		if stopped then
			return
		end
		stopped = true
		if cleanup then
			cleanup:Disconnect()
		end
		table.remove(sites, table.find(sites, site))
		if #sites == 0 and connection then
			connection:Disconnect()
			connection = nil
		end
		removeGuest()
		for _, lane in lanes do
			lane.destroy()
		end
		root:Destroy()
	end
	cleanup = factory.Destroying:Connect(destroy)
	return { gourmet = gourmet, gourmetResult = gourmetResult, destroy = destroy, stats = stats }
end
return Customers
