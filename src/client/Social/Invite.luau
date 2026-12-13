--!strict
local Invite = {}
function Invite.new(cooldown: number, canInvite: () -> boolean, prompt: () -> ())
	local nextInvite = 0
	local busy = false
	return function(now: number): boolean?
		if busy or now < nextInvite then
			return nil
		end
		busy = true
		nextInvite = now + cooldown
		local ok, result = pcall(function()
			if not canInvite() then
				return false
			end
			prompt()
			return true
		end)
		busy = false
		return ok and result == true
	end
end
return Invite
