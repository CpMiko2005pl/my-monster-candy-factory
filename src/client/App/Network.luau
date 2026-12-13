--!strict
local storage = game:GetService("ReplicatedStorage")
local Scope = require(script.Parent.Scope)
return function()
	local scope = Scope.new()
	local function send(name: string, ...: any)
		local net = storage:FindFirstChild("Net")
		local event = net and net:FindFirstChild(name)
		if event and event:IsA("RemoteEvent") then
			event:FireServer(...)
		end
	end
	local function on(name: string, fn: (...any) -> ())
		scope.observe(storage, "Net", function(net)
			local events = Scope.new()
			events.observe(net, name, function(event)
				if event:IsA("RemoteEvent") then
					local connection = event.OnClientEvent:Connect(fn)
					return function()
						connection:Disconnect()
					end
				end
				return function() end
			end)
			return events.destroy
		end)
	end
	return { send = send, on = on, destroy = scope.destroy }
end
