--!strict
-- What the rest of the game tells the pet: a coin flew, a surprise appeared. Plain signals, no instances.
export type Kind = "catch" | "wonder"

local listeners: { [number]: (Kind) -> () } = {}
local nextId = 0
local Cues = {}

function Cues.fire(kind: Kind)
	for _, listener in listeners do
		listener(kind)
	end
end

function Cues.on(listener: (Kind) -> ()): () -> ()
	nextId += 1
	local id = nextId
	listeners[id] = listener
	return function()
		listeners[id] = nil
	end
end

return Cues
