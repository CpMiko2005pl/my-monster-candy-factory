--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local C = require(shared.SocialConfig)
local Logic = require(script.Parent.Logic)
local players = game:GetService("Players")
local studio = game:GetService("RunService"):IsStudio()
local http = game:GetService("HttpService")
local queue = Logic.queue()
local stores: { [string]: OrderedDataStore } = {}
local saved: { [string]: { [string]: number } } = {}
local watch: { [Player]: RBXScriptConnection } = {}
local Rankings = {}

local function store(stat: string): OrderedDataStore
	if not stores[stat] then
		stores[stat] = game:GetService("DataStoreService"):GetOrderedDataStore(C.stores[stat])
	end
	return stores[stat]
end

function Rankings.track(player: Player, rebirths: number, peak: number)
	local key = tostring(player.UserId)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end
	local stars = folder:FindFirstChild("⭐") or Instance.new("IntValue")
	if stars:IsA("IntValue") then
		stars.Name = "⭐"
		stars.Parent = folder
		if not watch[player] then
			local function update()
				local value = player:GetAttribute("StarsEarned") or 0
				stars.Value = value
				if not studio and value > 0 then
					queue.offer("Feeders", key, value)
				end
			end
			watch[player] = player:GetAttributeChangedSignal("StarsEarned"):Connect(update)
			update()
		end
	end
	if not saved[key] then
		saved[key] = {}
	end
	for stat, value in { Rebirths = rebirths, Income = peak } do
		local score = folder:FindFirstChild(stat) or Instance.new("IntValue")
		if score:IsA("IntValue") then
			score.Name = stat
			score.Value = value
			score.Parent = folder
		end
		if not studio and value > (saved[key][stat] or -1) then
			queue.offer(stat, key, value)
		end
	end
end

function Rankings.remove(player: Player)
	if watch[player] then
		watch[player]:Disconnect()
		watch[player] = nil
	end
	saved[tostring(player.UserId)] = nil
end

local function flush()
	queue.flush(
		function(stat, key, transform)
			return store(stat):UpdateAsync(key, transform)
		end,
		task.wait,
		function(stat, key, value)
			if saved[key] then
				saved[key][stat] = value
			end
		end
	)
end

local function read(stat: string)
	local page = Logic.retry(function()
		return store(stat):GetSortedAsync(false, C.rows):GetCurrentPage()
	end, task.wait)
	if not page then
		return
	end
	local rows = {}
	for _, item in page do
		local id = tonumber(item.key)
		if not id then
			continue
		end
		local online = players:GetPlayerByUserId(id)
		local ok, name = pcall(function()
			return if online then online.Name else players:GetNameFromUserIdAsync(id)
		end)
		table.insert(rows, { name = if ok then name else "#" .. item.key, value = item.value })
	end
	shared:SetAttribute("Top" .. stat, http:JSONEncode(rows))
end

function Rankings.start()
	if studio then
		return
	end
	local closing = false
	local flushing = false
	game:BindToClose(function()
		closing = true
		while flushing do
			task.wait()
		end
		flush()
	end)
	task.spawn(function()
		while not closing do
			for stat in C.stores do
				task.spawn(read, stat)
			end
			task.wait(C.refresh)
			if closing then
				break
			end
			flushing = true
			flush()
			flushing = false
		end
	end)
end
return Rankings
