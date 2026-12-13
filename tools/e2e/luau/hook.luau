-- Edit datamodel. execute_luau gets its own copy of required modules, so it cannot see the running
-- server's Runtime. This adds (or with no ARGS.source removes) a TEST ONLY server Script to the open
-- place; it is never written to the project files and disappears at the next reload.
local service = game:GetService("ServerScriptService")
local old = service:FindFirstChild("E2EHook")
if old then
	old:Destroy()
end
if ARGS.source then
	local hook = Instance.new("Script")
	hook.Name = "E2EHook"
	hook.Source = ARGS.source
	hook.Parent = service
end
return { hook = ARGS.source ~= nil }
