--!strict
-- One Heartbeat connection that drives every running effect and sleeps when none is left.
local RunService = game:GetService("RunService")

export type Task = {
	step: (dt: number) -> boolean, -- true when finished
	cancel: () -> (), -- must leave the world clean; called on cancelAll and on errors
}

local Loop = {}
local tasks: { Task } = {}
local connection: RBXScriptConnection? = nil
local manual = false

local function advance(dt: number)
	for i = #tasks, 1, -1 do
		local task = tasks[i]
		local ok, finished = pcall(task.step, dt)
		if not ok then
			warn("Fx task failed: " .. tostring(finished))
			pcall(task.cancel)
			finished = true
		end
		if finished then
			table.remove(tasks, i)
		end
	end
	if #tasks == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

function Loop.add(task: Task)
	table.insert(tasks, task)
	if not connection and not manual then
		connection = RunService.Heartbeat:Connect(advance)
	end
end

function Loop.cancelAll()
	local list = tasks
	tasks = {}
	for _, task in list do
		pcall(task.cancel)
	end
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

function Loop.count(): number
	return #tasks
end

-- Test mode: effects only move when Loop.advance is called, so frames can be captured at exact times.
function Loop.setManual(on: boolean)
	manual = on
	if on and connection then
		connection:Disconnect()
		connection = nil
	elseif not on and #tasks > 0 and not connection then
		connection = RunService.Heartbeat:Connect(advance)
	end
end

function Loop.advance(dt: number)
	advance(dt)
end

return Loop
