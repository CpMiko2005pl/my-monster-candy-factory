--!strict
local Scope = require("../src/client/App/Scope")
local function signal()
	local functions = {}
	return {
		Connect = function(_, fn)
			functions[fn] = true
			return {
				Disconnect = function()
					functions[fn] = nil
				end,
			}
		end,
		fire = function(...)
			for fn in functions do
				fn(...)
			end
		end,
		empty = function()
			return next(functions) == nil
		end,
	}
end
local first = { Name = "Factory" }
local nextFactory = { Name = "Factory" }
local plot: any = {
	ChildAdded = signal(),
	ChildRemoved = signal(),
	GetChildren = function()
		return { first }
	end,
}
local scope = Scope.new()
local live = {}
local mounts = 0
scope.observe(plot, "Factory", function(factory)
	assert(not live[factory])
	live[factory] = true
	mounts += 1
	return function()
		assert(live[factory])
		live[factory] = nil
	end
end)
assert(live[first])
plot.ChildAdded.fire(first)
plot.ChildAdded.fire({ Name = "Other" })
plot.ChildAdded.fire(nextFactory)
plot.ChildRemoved.fire(first)
plot.ChildRemoved.fire(first)
assert(mounts == 2 and live[nextFactory] and not live[first])
scope.destroy()
scope.destroy()
assert(not next(live) and plot.ChildAdded.empty() and plot.ChildRemoved.empty())
plot.ChildAdded.fire(first)
assert(mounts == 2)

local function folder(name: string)
	local children = {}
	local node: any = {
		Name = name,
		ChildAdded = signal(),
		ChildRemoved = signal(),
		GetChildren = function()
			return children
		end,
		FindFirstChild = function(_, key)
			return children[key]
		end,
	}
	function node.add(child)
		children[child.Name] = child
		node.ChildAdded.fire(child)
	end
	return node
end

local storage = folder("ReplicatedStorage")
local env = {
	game = {
		GetService = function()
			return storage
		end,
	},
	script = { Parent = { Scope = Scope } },
	require = function(module)
		return module
	end,
}
local source = require("@lune/fs").readFile("src/client/App/Network.luau")
local network = require("@lune/luau").load(source, { environment = env, injectGlobals = true })()()
local received = 0
network.on("Snapshot", function(data)
	received += data.gift.day
end)
network.send("Quote")
local net = folder("Net")
storage.add(net)
local event: any = {
	Name = "Snapshot",
	OnClientEvent = signal(),
	IsA = function(_, kind)
		return kind == "RemoteEvent"
	end,
}
net.add(event)
event.OnClientEvent.fire({ gift = { day = 3 } })
assert(received == 3)
local served = nil
net.add({
	Name = "ServeGourmet",
	IsA = event.IsA,
	FireServer = function(_, id, ...)
		assert(select("#", ...) == 0)
		served = id
	end,
})
network.send("ServeGourmet", 42)
assert(served == 42)
storage.ChildRemoved.fire(net)
assert(event.OnClientEvent.empty())
storage.add(net)
event.OnClientEvent.fire({ gift = { day = 2 } })
assert(received == 5)
network.destroy()
assert(event.OnClientEvent.empty() and storage.ChildAdded.empty())
