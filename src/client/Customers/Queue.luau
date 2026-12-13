--!strict
local Queue = {}
type Guest = { id: number, phase: string, due: number, slot: number }
export type Lane = { line: { Guest }, exits: { Guest }, nextAt: number, serial: number }
type Event = (number, string, number) -> number?

function Queue.offer(items: { { id: string, kind: string } }, count: number): (number, { string })
	local windows, menu = 0, {}
	for i = 1, math.min(count, #items) do
		local item = items[i]
		if item.kind == "machine" then
			table.insert(menu, (string.gsub(item.id, "_machine$", "")))
		elseif string.match(item.id, "_window$") then
			windows += 1
		end
	end
	return math.min(3, windows), menu
end

-- Reserve one of 30 for a server order. Budgets include customers leaving.
function Queue.budget(rank: number, distance: number): number
	local quota = if rank == 1 then 15 elseif rank == 2 then 6 else 2
	return if distance > 130 then 1 elseif distance > 75 then math.min(3, quota) else quota
end

function Queue.new(delay: number): Lane
	return { line = {}, exits = {}, nextAt = delay, serial = 0 }
end

function Queue.step(q: Lane, now: number, machines: number, cap: number, event: Event)
	for i = #q.exits, 1, -1 do
		local g = q.exits[i]
		if now >= g.due then
			if g.phase == "return" then
				event(g.id, "leave", 0)
				table.remove(q.exits, i)
			else
				local duration = event(g.id, "return", 0)
				if duration then
					g.phase = "return"
					g.due = now + duration
				end
			end
		end
	end
	local line = q.line
	if
		machines > 0
		and now >= q.nextAt
		and (#line == 0 or line[#line].slot < 5)
		and #line < 4
		and #line + #q.exits < cap
	then
		q.serial += 1
		table.insert(line, { id = q.serial, slot = 5, due = now, phase = "idle" })
		event(q.serial, "arrive", #line)
		q.nextAt = now + math.max(1.65, 5.6 - 0.58 * machines)
	end
	for slot, g in line do
		if now < g.due then
			continue
		end
		if g.phase == "walk" then
			event(g.id, "idle", slot)
			g.phase = "idle"
		end
		if g.phase == "aside" then
			table.remove(line, 1)
			table.insert(q.exits, g)
			break
		elseif g.phase == "paid" then
			if #q.exits > 0 then
				continue
			end
			local duration = event(g.id, "aside", slot)
			if duration then
				g.phase = "aside"
				g.due = now + duration
			end
		elseif g.phase == "idle" and slot < g.slot then
			if slot > 1 and line[slot - 1].slot >= slot then
				continue
			end
			-- Recheck the path at every position, even on an empty lane.
			local target = g.slot - 1
			local duration = event(g.id, "walk", target)
			if duration then
				g.phase = "walk"
				g.slot = target
				g.due = now + duration
			end
		elseif slot == 1 then
			local action = if g.phase == "idle" then "serve" elseif g.phase == "serve" then "eat" else "pay"
			g.due = now + (event(g.id, action, slot) or 0)
			g.phase = if action == "pay" then "paid" else action
		end
	end
end
return Queue
