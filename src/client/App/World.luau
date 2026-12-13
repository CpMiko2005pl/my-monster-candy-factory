--!strict
local storage = game:GetService("ReplicatedStorage")
local Scope = require(script.Parent.Scope)
local source = script.Parent.Parent:FindFirstChild("WorldFx")
local WorldFx = if source and source:IsA("ModuleScript") then require(source) else nil

return function(hud: any)
	local scope = Scope.new()
	local Holiday = require(script.Parent.Parent.Holiday)
	Holiday.start()
	scope.add(Holiday.destroy)
	if WorldFx then
		WorldFx.start()
	end
	local function hunger()
		if WorldFx then
			WorldFx.setHunger(workspace:GetAttribute("Hunger") or 0)
		end
	end
	local last = 0
	local timer: thread? = nil
	local function update()
		local deadline = workspace:GetAttribute("RainUntil") or 0
		local remaining = deadline - workspace:GetServerTimeNow()
		if WorldFx and remaining > 0 and deadline > last then
			WorldFx.burp()
			hunger()
		end
		last = deadline
		hud.setRain(math.max(0, math.ceil(remaining)), workspace:GetAttribute("RainBy") or "")
		if timer then
			task.cancel(timer)
			timer = nil
		end
		if remaining > 0 then
			timer = task.delay(math.min(remaining, 1), function()
				timer = nil
				update()
			end)
		end
	end
	scope.listen(workspace:GetAttributeChangedSignal("Hunger"), hunger)
	scope.listen(workspace:GetAttributeChangedSignal("RainUntil"), update)
	scope.listen(workspace:GetAttributeChangedSignal("RainBy"), update)
	scope.listen(hud.languageChanged, update)
	scope.add(function()
		if timer then
			task.cancel(timer)
		end
		if WorldFx and WorldFx.destroy then
			WorldFx.destroy()
		end
	end)
	hunger()
	update()
	local started = false
	scope.observe(storage, "Net", function(net)
		local events = Scope.new()
		events.observe(net, "Like", function()
			if not started then
				started = true
				task.spawn(function()
					require(script.Parent.Parent.Social).start()
				end)
			end
			return function() end
		end)
		return events.destroy
	end)
	return scope
end
