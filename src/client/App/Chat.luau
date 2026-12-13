--!strict
-- Roblox chat stays on, but out of the way: its default corner is where the wallet is.
-- PC: bottom left. Phone: bottom centre, between the joystick and the jump button.
-- Legacy chat is moved with SetCore, TextChatService only has alignment and scale.
local TextChatService = game:GetService("TextChatService")
local StarterGui = game:GetService("StarterGui")
local UserInput = game:GetService("UserInputService")
local Scope = require(script.Parent.Scope)

return function()
	local scope = Scope.new()
	local alive = true
	scope.add(function()
		alive = false
	end)
	local phone = UserInput.TouchEnabled and not UserInput.MouseEnabled
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService and window then
		window.VerticalAlignment = Enum.VerticalAlignment.Bottom
		window.HorizontalAlignment = if phone then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
		window.WidthScale = if phone then 0.8 else 1
		window.HeightScale = if phone then 0.7 else 1
	else
		task.spawn(function()
			-- the chat script of Roblox loads a little later than ours
			for _ = 1, 40 do
				local width, height = if phone then 300 else 360, if phone then 110 else 170
				local position = if phone
					then UDim2.new(0.5, -width / 2, 1, -(height + 8))
					else UDim2.new(0, 8, 1, -(height + 8))
				local ok = pcall(function()
					StarterGui:SetCore("ChatWindowPosition", position)
					StarterGui:SetCore("ChatWindowSize", UDim2.fromOffset(width, height))
				end)
				if ok or not alive then
					return
				end
				task.wait(0.5)
			end
		end)
	end
	return { destroy = scope.destroy }
end
