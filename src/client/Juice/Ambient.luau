--!strict
local Loop = require(script.Parent.Parent.Fx.Loop)
local Parts = require(script.Parent.Parent.Fx.Parts)
local Quality = require(script.Parent.Parent.Quality)
local Motion = require(script.Parent.Motion)

local Ambient = {}
local steam = Color3.fromHex("FFF1DC")
local gum = Color3.fromHex("FF73BE")

local function visible(camera: Camera, at: Vector3): boolean
	local interval = Quality.interval(camera, at, 4)
	if not interval or interval > 0.06 then
		return false
	end
	local _, on = camera:WorldToViewportPoint(at)
	return on
end

local function emit(anchor: BasePart, kind: Motion.Kind, offset: Vector3, color: Color3)
	local part = Parts.acquire("ball")
	if not part then
		return
	end
	part.Transparency = 1
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	local age = 0
	local duration = Motion.duration(kind)
	local function release()
		Parts.release("ball", part)
	end
	Loop.add({
		step = function(dt)
			age += dt
			if age >= duration or not anchor:IsDescendantOf(workspace) then
				release()
				return true
			end
			local size, rise, drift, alpha = Motion.pose(kind, age / duration)
			local source = anchor.Position + offset
			if kind == "gum" then
				source += anchor.CFrame.LookVector * (0.12 + size * 0.49)
			end
			part.CFrame = CFrame.new(source + Vector3.new(drift, rise, 0))
			part.Size = Vector3.one * size
			part.Transparency = alpha
			return false
		end,
		cancel = release,
	})
end

-- Pick one visible rim per beat. Do not iterate over the parts of all the machines.
function Ambient.boil(factory: Instance, camera: Camera, beat: number)
	local rims: { BasePart } = {}
	for _, item in factory:GetChildren() do
		local rim = item:FindFirstChild("Collar")
		if rim and rim:IsA("BasePart") and visible(camera, rim.Position) then
			table.insert(rims, rim)
		end
	end
	local rim = rims[1 + beat % math.max(#rims, 1)]
	if not rim then
		if (factory:GetAttribute("Count") or 0) == 0 then
			local pad = factory:FindFirstChild("Pad")
			if pad and pad:IsA("BasePart") and visible(camera, pad.Position) then
				emit(pad, "syrup", Vector3.new(math.cos(beat) * 3, 0.2, math.sin(beat) * 3), pad.Color)
			end
		end
		return
	end
	local angle = beat * 2.4
	local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 2.2
	if beat % 2 == 0 then
		emit(rim, "steam", offset, steam)
	else
		local vat = rim.Parent and rim.Parent:FindFirstChild("Vat")
		emit(rim, "syrup", offset, if vat and vat:IsA("BasePart") then vat.Color:Lerp(steam, 0.32) else gum)
	end
end

-- Follow the animated mouth without moving the customer or interrupting its order.
function Ambient.blow(factory: Instance, camera: Camera): boolean
	local customers = factory:FindFirstChild("Customers")
	if not customers then
		return false
	end
	local mouths: { BasePart } = {}
	for _, part in customers:GetDescendants() do
		if part.Name == "Mouth" and part:IsA("BasePart") and visible(camera, part.Position) then
			table.insert(mouths, part)
		end
	end
	if #mouths == 0 then
		return false
	end
	emit(mouths[math.random(#mouths)], "gum", Vector3.zero, gum)
	return true
end
return Ambient
