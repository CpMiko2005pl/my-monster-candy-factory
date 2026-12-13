--!strict
local Guard = if script then require(script.Parent.Parent.Guard) else require("../Guard")
local S = if script
	then require(game:GetService("ReplicatedStorage").Shared.Settings)
	else require("../../shared/Settings")
local Requests = {}
function Requests.valid(name: string, ...: any): boolean
	local a, b = ...
	local count = select("#", ...)
	if name == "SetSetting" then
		return count == 2
			and Guard.text(a, 8)
			and (
				((a == "music" or a == "effects") and type(b) == "boolean")
				or (a == "language" and (b == "pl" or b == "en"))
			)
	elseif name == "Like" or name == "ServeGourmet" then
		return count == 1 and Guard.id(a) and (name ~= "Like" or a <= S.plots)
	end
	return count == 0 and (name == "ShopOpened" or name == "Quote" or name == "ClaimGift" or name == "Rebirth")
end
return Requests
