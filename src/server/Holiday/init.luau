--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.HolidayConfig)
local Holiday = { Calendar = require(script.Calendar) }

function Holiday.build(): Folder?
	local now = workspace:GetServerTimeNow()
	if not config.active(now) then
		return nil
	end
	local old = workspace:FindFirstChild("Holiday")
	if old then
		return old :: Folder
	end
	local folder = Instance.new("Folder")
	folder.Name = "Holiday"
	require(script.Decor)(folder)
	folder.Parent = workspace
	task.delay(config.endsAt - now, function()
		folder:Destroy()
	end)
	return folder
end
return Holiday
