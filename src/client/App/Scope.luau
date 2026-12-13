--!strict
local Scope = {}
function Scope.new()
	local cleanup: { () -> () } = {}
	local function add(fn: () -> ())
		table.insert(cleanup, fn)
	end
	local function listen(signal: RBXScriptSignal, fn: (...any) -> ())
		local connection = signal:Connect(fn)
		add(function()
			connection:Disconnect()
		end)
	end
	local function observe(parent: Instance, name: string, start: (Instance) -> () -> ())
		local stop: { [Instance]: () -> () } = {}
		local function attach(child: Instance)
			if child.Name == name and not stop[child] then
				stop[child] = start(child)
			end
		end
		listen(parent.ChildAdded, attach)
		listen(parent.ChildRemoved, function(child)
			if stop[child] then
				stop[child]()
				stop[child] = nil
			end
		end)
		add(function()
			for _, fn in stop do
				fn()
			end
		end)
		for _, child in parent:GetChildren() do
			attach(child)
		end
	end
	local function destroy()
		for i = #cleanup, 1, -1 do
			cleanup[i]()
		end
		table.clear(cleanup)
	end
	return { add = add, listen = listen, observe = observe, destroy = destroy }
end
return Scope
