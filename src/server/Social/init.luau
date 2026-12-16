--!strict
local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage").Shared
local settings = require(shared.Settings)
local C = require(shared.SocialConfig)
local purchases = require(shared.Purchases)
local features = require(shared.FeatureConfig)
local Album = require(shared.Features.Album)
local Logic = require(script.Logic)
local Rankings = require(script.Rankings)
local badges = game:GetService("BadgeService")
local Social = { valid = Logic.valid }
local friends: { [Player]: { [number]: boolean } } = {}
local nextHeart: { [Player]: number } = {}
local done: { [Player]: { [string]: boolean } } = {}
local pending: { [Player]: { [string]: boolean } } = {}
local busy: { [Player]: boolean } = {}
local signs: { [Player]: BasePart } = {}
local progress: (Player) -> any

function Social.multiplier(player: Player): number
	return player:GetAttribute("FriendMultiplier") or 1
end

local function recalculate()
	local ids = {}
	for p in friends do
		table.insert(ids, p.UserId)
	end
	for p, known in friends do
		p:SetAttribute("FriendMultiplier", Logic.multiplier(p.UserId, ids, known))
	end
end

local function checkPair(a: Player, b: Player)
	local yes = Logic.friend(function(id)
		return a:IsFriendsWithAsync(id)
	end, b.UserId)
	if friends[a] and friends[b] then
		friends[a][b.UserId] = yes
		friends[b][a.UserId] = yes
		recalculate()
	end
end

local function join(p: Player)
	if friends[p] or p.Parent ~= players then
		return
	end
	friends[p] = {}
	done[p] = {}
	for other in friends do
		if p ~= other then
			task.spawn(checkPair, p, other)
		end
	end
	recalculate()
end

local function remove(p: Player)
	friends[p] = nil
	for _, known in friends do
		known[p.UserId] = nil
	end
	done[p] = nil
	busy[p] = nil
	pending[p] = nil
	nextHeart[p] = nil
	if signs[p] then
		local plot = signs[p].Parent
		if plot and (not plot:GetAttribute("Owner") or plot:GetAttribute("Owner") == p.UserId) then
			plot:SetAttribute("Likes", nil)
		end
		signs[p]:Destroy()
		signs[p] = nil
	end
	Rankings.remove(p)
	recalculate()
end

local function sign(p: Player, plot: Model, total: number)
	local part = Instance.new("Part")
	part.Name = "FactoryHearts"
	part.Size = Vector3.new(7, 3.5, 0.5)
	part.CFrame = plot:GetPivot() * CFrame.new(-19, 2.2, 20) * CFrame.Angles(0, math.pi, 0)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.Transparency = 1
	part.CanQuery = false
	part:SetAttribute("Owner", p.UserId)
	part:SetAttribute("Hearts", total)
	local face = Instance.new("BillboardGui")
	face.Size = UDim2.fromScale(4, 2)
	face.Adornee = part
	face.LightInfluence = 0
	face.Parent = part
	local count = Instance.new("TextLabel")
	count.BackgroundColor3 = Color3.fromHex("2A2350")
	count.BorderSizePixel = 0
	count.Size = UDim2.fromScale(1, 1)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromScale(0.5, 0.5)
	count.TextScaled = true
	-- up close the counter stays small instead of covering the player
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(96, 48)
	limit.Parent = count
	count.Font = Enum.Font.BuilderSansBold
	count.TextColor3 = Color3.fromHex("FF6FB5")
	count.Parent = face
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = count
	local function display()
		count.Text = utf8.char(0x2665) .. " " .. tostring(part:GetAttribute("Hearts"))
	end
	display()
	part:GetAttributeChangedSignal("Hearts"):Connect(display)
	plot:SetAttribute("Likes", total)
	part.Parent = plot
	signs[p] = part
	part:AddTag("FactoryHearts")
end

function Social.like(voter: Player, index: any): boolean
	local now = time()
	if now < (nextHeart[voter] or 0) then
		return false
	end
	nextHeart[voter] = now + C.heartCooldown
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > settings.plots or not progress(voter) then
		return false
	end
	local plot = workspace:FindFirstChild("Plot" .. index)
	if not plot then
		return false
	end
	local id = plot:GetAttribute("Owner")
	if type(id) ~= "number" then
		return false
	end
	local owner = players:GetPlayerByUserId(id)
	local part = owner and signs[owner]
	local char = voter.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local human = char and char:FindFirstChildOfClass("Humanoid")
	if
		not owner
		or not part
		or part.Parent ~= plot
		or not root
		or not root:IsA("BasePart")
		or not human
		or human.Health <= 0
	then
		return false
	end
	local data = progress(owner)
	if not data or not data.social then
		return false
	end
	local result = Logic.heart(
		data.social,
		voter.UserId,
		id,
		plot:GetAttribute("Owner"),
		(root.Position - part.Position).Magnitude,
		os.time()
	)
	if not result then
		return false
	end
	data.social = result
	part:SetAttribute("Hearts", result.total)
	plot:SetAttribute("Likes", result.total)
	return true
end

-- A heart given while visiting (Neighbors, docs/SASIEDZI.md): same saved counter and sign
-- as the plot-sign heart, but measured to the plot origin and paced by the caller's own
-- per-pair cooldown instead of the daily voter rule. Still no ranking and no coins here.
function Social.visitHeart(voter: Player, index: any, maxDistance: number): boolean
	if
		type(index) ~= "number"
		or index % 1 ~= 0
		or index < 1
		or index > settings.plots
		or not progress(voter)
		or maxDistance ~= maxDistance
		or maxDistance <= 0
	then
		return false
	end
	local plot = workspace:FindFirstChild("Plot" .. index)
	if not plot then
		return false
	end
	local id = plot:GetAttribute("Owner")
	if type(id) ~= "number" or id == voter.UserId then
		return false
	end
	local owner = players:GetPlayerByUserId(id)
	local part = owner and signs[owner]
	local char = voter.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local human = char and char:FindFirstChildOfClass("Humanoid")
	if
		not owner
		or not part
		or part.Parent ~= plot
		or not root
		or not root:IsA("BasePart")
		or not human
		or human.Health <= 0
	then
		return false
	end
	if not ((root.Position - plot:GetPivot().Position).Magnitude <= maxDistance) then
		return false
	end
	local data = progress(owner)
	if not data or not data.social then
		return false
	end
	local result = Logic.bump(data.social)
	data.social = result
	part:SetAttribute("Hearts", result.total)
	plot:SetAttribute("Likes", result.total)
	return true
end

function Social.sync(p: Player, plot: Model, data: any, rate: number, full: boolean?)
	if plot:GetAttribute("Owner") ~= p.UserId or not Logic.valid(data.social) then
		return
	end
	local state = data.social or Logic.new()
	local updated = table.clone(state)
	updated.peak = math.max(state.peak, math.floor(rate))
	updated.feast = state.feast or full == true
	data.social = updated
	if not signs[p] then
		sign(p, plot, updated.total)
	end
	Rankings.track(p, data.rebirths, updated.peak)
	if not done[p] or game:GetService("RunService"):IsStudio() then
		return
	end
	local album = data.album or Album.new()
	local flags = Logic.earned(
		data.count,
		#purchases.purchases,
		data.rebirths,
		updated.feast,
		Album.multiplier(album) > 1,
		album.mask == 2 ^ features.speciesCount - 1
	)
	pending[p] = flags
	if busy[p] then
		return
	end
	local awarded = done[p]
	busy[p] = true
	task.spawn(function()
		while pending[p] do
			local current = pending[p]
			pending[p] = nil
			Logic.award(current, C.badges, awarded, function(id)
				return badges:UserHasBadgeAsync(p.UserId, id) or badges:AwardBadgeAsync(p.UserId, id)
			end)
		end
		busy[p] = nil
	end)
end

function Social.start(getProgress: (Player) -> any)
	progress = getProgress
	players.PlayerAdded:Connect(join)
	players.PlayerRemoving:Connect(remove)
	for _, p in players:GetPlayers() do
		join(p)
	end
	Rankings.start()
	task.spawn(function()
		while true do
			task.wait(C.friendRefresh)
			for a in friends do
				for b in friends do
					if a.UserId < b.UserId then
						task.spawn(checkPair, a, b)
					end
				end
			end
		end
	end)
end
return Social
