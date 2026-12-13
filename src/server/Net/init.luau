--!strict
local storage = game:GetService("ReplicatedStorage")
local Guard = require(script.Parent.Guard)
local Requests = require(script.Requests)
local S = require(storage.Shared.Settings)
local guard = Guard.new(S.cooldowns, os.clock)
local Net = { remove = guard.remove }
local events: { [string]: RemoteEvent } = {}
function Net.start(dispatch: (Player, string, ...any) -> ())
	local folder = Instance.new("Folder")
	folder.Name = "Net"
	local function create(name: string)
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		events[name] = remote
		return remote
	end
	create("Surprise")
	for _, name in { "Snapshot", "Notice", "GourmetOrder", "GourmetResult", "Quests", "CodeResult" } do
		create(name)
	end
	for name in S.cooldowns do
		create(name).OnServerEvent:Connect(function(player, ...)
			if guard.allow(player.UserId, name) and Requests.valid(name, ...) then
				dispatch(player, name, ...)
			end
		end)
	end
	folder.Parent = storage
end
function Net.send(player: Player, name: string, ...: any)
	events[name]:FireClient(player, ...)
end
local Profile = require(script.Parent.Profile)
function Net.snapshot(player: Player, e: any)
	Net.send(player, "Snapshot", Profile.snapshot(e, os.time()))
end
return Net
