-- Edit datamodel: switch the Device Simulator on (ARGS.names, first that exists) or off.
local service = game:GetService("StudioDeviceSimulatorService")
if not ARGS.names then
	if service:GetDeviceAsync() ~= "default" then
		service:StopSimulationAsync()
		task.wait(0.3)
	end
	return { device = service:GetDeviceAsync() }
end
local found = {}
for _, id in service:GetDeviceListAsync() do
	local info = service:GetDeviceInfoAsync(id)
	found[info.Name] = { id = id, info = info }
end
local pick
for _, name in ARGS.names do
	pick = pick or found[name]
end
if not pick then
	for _, entry in found do
		if entry.info.DeviceForm == Enum.DeviceForm.Phone and (not pick or entry.info.Height < pick.info.Height) then
			pick = entry
		end
	end
end
if not pick then
	return { error = "brak telefonu na liście urządzeń" }
end
-- the device first: orientation can only be set once a phone is simulated
service:SetDeviceAsync(pick.id)
task.wait(0.5)
service:SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft)
task.wait(0.5)
return { device = pick.info.Name, width = pick.info.Width, height = pick.info.Height }
