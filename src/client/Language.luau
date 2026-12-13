--!strict
-- The one place on the client that decides the language of every text. Starts from the Roblox locale,
-- and Ui calls set() whenever the player picks a language in Settings or the saved choice arrives.
-- Everything else calls get()/t() and listens to changed.
local Locales = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Locales"))

local current = Locales.resolve(game:GetService("LocalizationService").RobloxLocaleId, nil)
local event = Instance.new("BindableEvent")
local Language = {}
Language.changed = event.Event :: RBXScriptSignal

function Language.get(): string
	return current
end

function Language.set(code: string)
	if Locales.isSupported(code) and code ~= current then
		current = code
		event:Fire(code)
	end
end

function Language.t(key: string): string
	return Locales.get(current, key)
end

-- FredokaOne lacks ą ę ś ż ğ İ ş and the symbols ★ ✓ …, so it is only for plain ASCII text.
function Language.font(text: string): Enum.Font
	return if string.find(text, "[\128-\255]") then Enum.Font.BuilderSansBold else Enum.Font.FredokaOne
end

return Language
