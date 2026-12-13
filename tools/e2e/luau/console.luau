-- Warnings and errors of this datamodel since play started.
local out = {}
for _, entry in game:GetService("LogService"):GetLogHistory() do
	local kind = entry.messageType
	if kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning then
		table.insert(out, { error = kind == Enum.MessageType.MessageError, text = string.sub(entry.message, 1, 300) })
		if #out >= 60 then
			break
		end
	end
end
return { entries = out }
