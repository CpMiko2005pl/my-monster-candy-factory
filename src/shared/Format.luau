--!strict
local units = { "", "K", "M", "B", "T", "Qa", "Qi" }
return function(value: number): string
	local i = 1
	while value >= 999.95 and i < #units do
		value /= 1000
		i += 1
	end
	local digits = string.format("%.1f", value)
	return (digits:gsub("%.0$", "")) .. units[i]
end
