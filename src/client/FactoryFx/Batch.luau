--!strict
-- Collects every move of one frame and hands them to the engine in a single call.
local Batch = {}
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local count = 0
Batch.moved = 0
-- FireNone where the engine has it (the linter's and test mocks' Enum copies lag behind).
local okMode, fireNone = pcall(function(): any
	return (Enum.BulkMoveMode :: any).FireNone
end)
local mode: Enum.BulkMoveMode = if okMode and fireNone then fireNone else Enum.BulkMoveMode.FireCFrameChanged

function Batch.push(part: BasePart, cf: CFrame)
	count += 1
	parts[count] = part
	frames[count] = cf
end

function Batch.flush()
	if count > 0 then
		-- Nobody listens to CFrame changes of these anchored, client-only parts.
		workspace:BulkMoveTo(parts, frames, mode)
		table.clear(parts)
		table.clear(frames)
	end
	Batch.moved = count
	count = 0
end

return Batch
