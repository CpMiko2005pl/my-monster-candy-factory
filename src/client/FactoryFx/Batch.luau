--!strict
-- Collects every move of one frame and hands them to the engine in a single call.
local Batch = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local count = 0
Batch.moved = 0

function Batch.push(part: BasePart, cf: CFrame)
	count += 1
	parts[count] = part
	frames[count] = cf
end

function Batch.flush()
	if count > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
	Batch.moved = count
	count = 0
end

return Batch
