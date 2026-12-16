--!strict
local Guard = if script then require(script.Parent.Parent.Guard) else require("../Guard")
local S = if script
	then require(game:GetService("ReplicatedStorage").Shared.Settings)
	else require("../../shared/Settings")
local Pets = if script then require(script.Parent.Parent.Pets) else require("../Pets/Logic")
local Locales = if script
	then require(game:GetService("ReplicatedStorage").Shared.Locales)
	else require("../../shared/Locales")
local QuestConfig = if script
	then require(game:GetService("ReplicatedStorage").Shared.Quests.Config)
	else require("../../shared/Quests/Config")
local CodeConfig = if script then require(script.Parent.Parent.Codes.Config) else require("../Codes/Config")
local Requests = {}
function Requests.valid(name: string, ...: any): boolean
	local a, b = ...
	local count = select("#", ...)
	if name == "Catch" then
		return count == 1 and Guard.id(a)
	elseif name == "ClaimQuest" then
		return count == 1 and Guard.id(a) and a <= QuestConfig.perDay
	elseif name == "RedeemCode" then
		return count == 1 and Guard.text(a, CodeConfig.maxLength)
	elseif name == "BuyRecipe" then
		return count == 1 and Guard.text(a, 24)
	elseif name == "ChoosePet" then
		return count == 1 and Pets.request(a)
	elseif name == "SetSetting" then
		return count == 2
			and Guard.text(a, 13)
			and (
				((a == "music" or a == "effects" or a == "tradeRequests") and type(b) == "boolean")
				or (a == "language" and Locales.isSupported(b))
			)
	elseif name == "LevelUp" then
		return count == 2 and Guard.text(a, 40) and (b == 1 or b == 10 or b == -1)
	elseif name == "Like" or name == "ServeGourmet" then
		return count == 1 and Guard.id(a) and (name ~= "Like" or a <= S.plots)
	end
	return count == 0
		and (
			name == "RefundRecipes"
			or name == "ClaimHoliday"
			or name == "ShopOpened"
			or name == "ClientReady"
			or name == "Quote"
			or name == "ClaimGift"
			or name == "Rebirth"
		)
end
return Requests
