--!strict
local Queue = require(script.Parent.Queue)
local V = Vector3.new
local colors = {
	strawberry = "FF6FB5",
	lime = "B7EA50",
	chili = "FF504B",
	fizzy = "55CDFF",
	mint = "5FE3B4",
	jelly = "FF8F46",
	thunder = "FFCA44",
	galaxy = "965AEB",
}
local Lane = {}
export type Monster = { walkTo: (CFrame) -> (), idle: () -> (), eat: (string) -> number, destroy: () -> () }
export type Provider = { create: (string, Instance, CFrame) -> Monster }
type Actor = { folder: Folder, monster: Monster, pos: Vector3, uses: number }

function Lane.color(flavor: string): Color3
	return Color3.fromHex(colors[flavor])
end

local function token(parent: Instance, name: string, shape: Enum.PartType, size: Vector3)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 1
	p.Parent = parent
	return p
end

function Lane.new(
	parent: Instance,
	origin: CFrame,
	index: number,
	menu: { string },
	provider: Provider,
	pick: () -> string
)
	local root = Instance.new("Folder")
	root.Name = "Queue" .. index
	root.Parent = parent
	local q = Queue.new((index - 1) * 0.52)
	local active: { [number]: Actor } = {}
	local pool: { Actor } = {}
	local z = (1 - index) * 8
	local entry = V(50, 0, z + 4)
	local front = V(29.6, 0.4, z)
	local candy = token(root, "Treat", Enum.PartType.Ball, V(1.15, 1.15, 1.15))
	local coin = token(root, "Payment", Enum.PartType.Cylinder, V(0.28, 1.6, 1.6))
	coin.Color = Color3.fromHex("FFCA44")
	local now, start, flavor = 0, 0, ""
	local effect: Part? = nil
	local obstacles: { Vector3 } = {}
	local function discard(a: Actor)
		a.monster.destroy()
		a.folder:Destroy()
	end
	local function event(id: number, action: string, slot: number): number?
		if action == "arrive" then
			local a = table.remove(pool, 1)
			if not a then
				local folder = Instance.new("Folder")
				folder.Name = "Visitor"
				folder.Parent = root
				local monster = provider.create(pick(), folder, origin * CFrame.lookAt(entry, entry - Vector3.xAxis))
				a = { folder = folder, monster = monster, pos = entry, uses = 0 }
			end
			a.folder.Parent = root
			a.uses += 1
			active[id] = a
			return nil
		end
		local a = active[id]
		if action == "leave" then
			active[id] = nil
			a.monster.idle()
			if a.uses >= 5 then
				discard(a)
			else
				a.folder.Parent = nil
				table.insert(pool, a)
			end
		elseif action == "idle" then
			a.monster.idle()
		elseif action == "serve" then
			flavor = menu[(id + index - 2) % #menu + 1]
			candy.Color = Lane.color(flavor)
			start = now
			effect = candy
			return 0.45
		elseif action == "eat" then
			effect = nil
			candy.Transparency = 1
			return a.monster.eat(flavor)
		elseif action == "pay" then
			start = now
			effect = coin
			return 0.75
		else
			local target = if action == "aside"
				then V(31.5, 0, z + 4)
				elseif action == "return" then entry
				elseif slot == 1 then front
				else V(front.X + (slot - 1) * 4.9, 0, z)
			local delta = target - a.pos
			for _, p in obstacles do
				local closest = a.pos + delta * math.clamp((p - a.pos):Dot(delta) / delta:Dot(delta), 0, 1)
				if (p - closest).Magnitude < 3 and (p - a.pos):Dot(delta) > 0 then
					return nil
				end
			end
			local direction = if action == "walk" then -Vector3.xAxis else Vector3.xAxis
			a.monster.walkTo(origin * CFrame.lookAt(target, target + direction))
			a.pos = target
			return delta.Magnitude / 7 + 0.05
		end
		return nil
	end
	local function clear()
		for _, a in active do
			discard(a)
		end
		for _, a in pool do
			discard(a)
		end
		table.clear(active)
		table.clear(pool)
		q = Queue.new(now)
		effect = nil
		candy.Transparency = 1
		coin.Transparency = 1
	end
	return {
		destroy = function()
			clear()
			root:Destroy()
		end,
		step = function(t: number, limit: number, players: { Vector3 }): number
			now = t
			obstacles = players
			while #q.line + #q.exits > limit do
				local g = table.remove(q.exits) or table.remove(q.line)
				if g then
					discard(active[g.id])
					active[g.id] = nil
				end
			end
			local open = true
			for _, p in obstacles do
				if (entry - p).Magnitude < 3 then
					open = false
				end
			end
			Queue.step(q, now, if open then #menu else 0, limit, event)
			local part = effect
			if part then
				local giving = part == candy
				local u = math.min(1, (now - start) / (if giving then 0.45 else 0.75))
				local from = if giving then V(25, 3.8, z) else V(29, 3, z)
				local to = if giving then V(28.6, 2.4, z) else V(21, 1.4, 10)
				local pos = from:Lerp(to, u) + V(0, math.sin(u * math.pi) * (if giving then 1 else 5), 0)
				part.CFrame = origin * CFrame.new(pos) * CFrame.Angles(0, u * math.pi * 3, 0)
				part.Transparency = if u >= 1 then 1 else 0
				if u >= 1 then
					effect = nil
				end
			end
			return #q.line + #q.exits
		end,
	}
end
return Lane
