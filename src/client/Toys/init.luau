--!strict
-- Toys on the plots in the middle of a run (docs/ZABAWKI.md). Each toy appears with the purchase it belongs to
-- and goes with it (rebirth, new look). Built here for every plot, so friends see each other play; touching,
-- tapping and effects only on the local player's side. Money comes only from the server (`Toy` request).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local S = require(shared:WaitForChild("Settings"))
local Parts = require(script.Parts)
local Effects = require(script.Effects)

local player = Players.LocalPlayer
local Toys = {}

type Handle = {
	hintAt: Vector3?,
	step: ((dt: number, now: number, root: BasePart?, humanoid: Humanoid?) -> ())?,
	tap: ((part: BasePart, at: Vector3, root: BasePart?) -> ())?,
	targets: (() -> { Instance })?,
	destroy: () -> (),
}
type Built = { handle: Handle, folder: Folder, item: Instance, theme: any, own: boolean, hide: (() -> ())? }

local builders: { [string]: any } = {}
for _, kind in Config.kinds do
	local m = script:FindFirstChild(string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2))
	if m and m:IsA("ModuleScript") then
		builders[kind] = require(m) :: any
	end
end

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Toys.start(send: (string, ...any) -> ()): () -> ()
	local root = Instance.new("Folder")
	root.Name = "ToysLocal"
	root.Parent = workspace
	local built: { [string]: Built } = {} -- key "<plot index>/<kind>"
	local announced: { [string]: boolean } = {}
	local lastHint: (() -> ())? = nil -- one label at a time, the newest toy wins
	local started = os.clock()
	local connections: { RBXScriptConnection } = {}

	local function remove(key: string)
		local b = built[key]
		if b then
			built[key] = nil
			if b.hide then
				b.hide()
			end
			pcall(b.handle.destroy)
			b.folder:Destroy()
		end
	end

	local function scan()
		for i = 1, S.plots do
			local plot = workspace:FindFirstChild("Plot" .. i)
			local factory = plot and plot:FindFirstChild("Factory")
			for kind, builder in builders do
				local key = i .. "/" .. kind
				local item = factory and factory:FindFirstChild(Config[kind].unlock)
				local own = plot ~= nil and plot:GetAttribute("Owner") == player.UserId
				local theme = plot and plot:GetAttribute("Theme")
				local b = built[key]
				if b and (b.item ~= item or b.theme ~= theme or b.own ~= own or not item) then
					remove(key)
					b = nil
				end
				if not b and item and plot and plot:IsA("Model") then
					local folder = Instance.new("Folder")
					folder.Name = "Plot" .. i .. "_" .. kind
					folder.Parent = root
					local ok, handle = pcall(builder.build, {
						folder = folder,
						pivot = plot:GetPivot(),
						colors = Parts.colors(theme),
						own = own,
						plot = plot,
						factory = factory,
						item = item,
						send = send,
					})
					if not ok then
						warn("Toys: " .. kind .. " failed: " .. tostring(handle))
						folder:Destroy()
						continue
					end
					local entry: Built = { handle = handle, folder = folder, item = item, theme = theme, own = own }
					built[key] = entry
					-- Announce only toys that appear while playing, not the ones already there when joining.
					if own and not announced[kind] and os.clock() - started > 4 then
						announced[kind] = true
						Effects.announce(kind)
						if handle.hintAt then
							if lastHint then
								lastHint()
							end
							entry.hide = Effects.hint(handle.hintAt, kind .. "Hint", Config.hintSeconds)
							lastHint = entry.hide
						end
					elseif own then
						announced[kind] = true
					end
				end
			end
		end
	end

	local function character(): (BasePart?, Humanoid?)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local h = char and char:FindFirstChildOfClass("Humanoid")
		return if r and r:IsA("BasePart") then r else nil, h
	end

	local nextScan = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			local now = os.clock()
			if now >= nextScan then
				nextScan = now + 0.5
				scan()
			end
			local r, h = character()
			for _, b in built do
				if b.handle.step then
					b.handle.step(dt, now, r, h)
				end
			end
		end)
	)

	-- Taps on the toys of the player's own plot. A button of the interface keeps the touch for itself.
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed or not isPointer(input) then
				return
			end
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			local list: { Instance } = {}
			local owners: { [Instance]: Handle } = {}
			for _, b in built do
				if b.own and b.handle.tap then
					local targets = if b.handle.targets then b.handle.targets() else { b.folder }
					for _, t in targets do
						table.insert(list, t)
						owners[t] = b.handle
					end
				end
			end
			if #list == 0 then
				return
			end
			local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = list
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
			if not hit then
				return
			end
			for target, handle in owners do
				if hit.Instance:IsDescendantOf(target) and handle.tap then
					handle.tap(hit.Instance :: BasePart, hit.Position, (character()))
					return
				end
			end
		end)
	)

	scan()
	return function()
		for _, c in connections do
			c:Disconnect()
		end
		table.clear(connections)
		for key in table.clone(built) do
			remove(key)
		end
		root:Destroy()
	end
end

return Toys
