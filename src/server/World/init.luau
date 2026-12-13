--!strict
local World = {}

-- Call once, before players join. Returns the folder with all scenery.
function World.build(): Folder
	local old = workspace:FindFirstChild("World")
	if old then
		return old :: Folder
	end
	local folder = Instance.new("Folder")
	folder.Name = "World"
	require(script.Sky)(folder)
	require(script.Ground).build()
	require(script.Scenery).build(folder)
	folder.Parent = workspace
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	return folder
end

return World
