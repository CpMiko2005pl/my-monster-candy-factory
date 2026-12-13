--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local players = game:GetService("Players")
local studio = game:GetService("RunService"):IsStudio()
local live = require(script.Parent.LiveConfig).new(require(shared.FeatureConfig), require(shared.Purchases))
local analytics = require(script.Parent.Analytics.Events).new({
	service = if studio
		then {
			LogCustomEvent = function() end,
			LogEconomyEvent = function() end,
			LogOnboardingFunnelStepEvent = function() end,
		}
		else game:GetService("AnalyticsService"),
	enums = Enum,
	clock = os.clock,
	players = function()
		return #players:GetPlayers()
	end,
})
local function start()
	if not studio then
		task.spawn(live.connect, game:GetService("ConfigService"), task.wait)
	end
end
return { live = live, analytics = analytics, start = start }
