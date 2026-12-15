--!strict
-- Showing off on the client: a small tag over each head ("★ 3 · 18/24", a gold diamond for
-- the full album) and the rare server announcements. The server counts and decides; the
-- texts are kind on purpose: your own road, never a rank and never a purchase.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local client = script.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local Juice = require(client.Juice)
local A = require(client.Ui.Art)
local Config = require(shared.Brag.Config)
local Text = require(shared.Brag.Text)

local Brag = {}
local kinds: { [string]: boolean } = { galaxy = true, rebirth = true, album = true }

function Brag.start()
	local scope = Scope.new()
	local cleanups: { [Player]: () -> () } = {}

	local function attach(who: Player)
		if cleanups[who] then
			return
		end
		local inner = Scope.new()
		cleanups[who] = inner.destroy
		local label: TextLabel? = nil

		local function build(character: Model)
			local head = character:WaitForChild("Head", 10)
			if not head or not head:IsA("BasePart") then
				return
			end
			local old = head:FindFirstChild("BragTag")
			if old then
				old:Destroy()
			end
			local gui = Instance.new("BillboardGui")
			gui.Name = "BragTag"
			gui.Adornee = head
			gui.Size = UDim2.fromOffset(118, 30)
			gui.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
			gui.AlwaysOnTop = false
			gui.MaxDistance = Config.tagDistance
			gui.ResetOnSpawn = false
			local pill = Instance.new("TextLabel")
			pill.Name = "Text"
			pill.Size = UDim2.fromScale(1, 1)
			pill.BackgroundColor3 = A.ink
			pill.BackgroundTransparency = 0.25
			pill.TextColor3 = A.cream
			pill.TextScaled = true
			pill.Parent = gui
			A.round(pill, 12)
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = 15
			limit.Parent = pill
			gui.Parent = head
			label = pill
			local text = who:GetAttribute("Brag")
			if type(text) == "string" then
				pill.Text = text
				pill.Font = Language.font(text)
				pill.TextColor3 = if string.find(text, "◆", 1, true) then A.gold else A.cream
				gui.Enabled = text ~= ""
			else
				gui.Enabled = false
			end
		end

		inner.listen(who.CharacterAdded, build)
		if who.Character then
			task.spawn(build, who.Character)
		end
		inner.listen(who:GetAttributeChangedSignal("Brag"), function()
			local pill = label
			local text = who:GetAttribute("Brag")
			if pill and pill.Parent and type(text) == "string" then
				pill.Text = text
				pill.Font = Language.font(text)
				pill.TextColor3 = if string.find(text, "◆", 1, true) then A.gold else A.cream
				local gui = pill.Parent
				if gui and gui:IsA("BillboardGui") then
					gui.Enabled = text ~= ""
				end
			elseif who.Character then
				task.spawn(build, who.Character)
			end
		end)
	end

	for _, who in Players:GetPlayers() do
		attach(who)
	end
	scope.listen(Players.PlayerAdded, attach)
	scope.listen(Players.PlayerRemoving, function(who: Player)
		local cleanup = cleanups[who]
		if cleanup then
			cleanups[who] = nil
			cleanup()
		end
	end)
	scope.add(function()
		for _, cleanup in cleanups do
			cleanup()
		end
		table.clear(cleanups)
	end)

	local stopped = false
	scope.add(function()
		stopped = true
	end)
	task.spawn(function()
		local net = game:GetService("ReplicatedStorage"):WaitForChild("Net", 30)
		if not net or stopped then
			return
		end
		local remote = net:WaitForChild("Brag", 30)
		if remote and remote:IsA("RemoteEvent") and not stopped then
			scope.listen(remote.OnClientEvent, function(kind: any, name: any)
				if type(kind) ~= "string" or not kinds[kind] or type(name) ~= "string" or name == "" then
					return
				end
				local line = Text(Language.get(), kind)
				if line ~= "" then
					Juice.banner(string.format(line, name))
				end
			end)
		end
	end)
	return scope.destroy
end

return Brag
