--!strict
local valid = require("../src/server/Net/Requests").valid
for _, name in { "ShopOpened", "Rebirth", "Quote", "ClaimGift" } do
	assert(valid(name) and not valid(name, nil) and not valid(name, 100000))
end
for _, v in { 0, -1, 0 / 0, math.huge, 1.1, "1", {}, false } do
	assert(not valid("ServeGourmet", v) and not valid("Like", v))
end
assert(valid("Like", 1) and not valid("Like", 7))
assert(valid("ServeGourmet", 2) and not valid("ServeGourmet", 2, 3))
assert(valid("SetSetting", "music", false) and valid("SetSetting", "language", "pl"))
assert(
	not valid("SetSetting", "coins", true)
		and not valid("SetSetting", "language", {})
		and not valid("SetSetting", "effects", 1)
)
assert(valid("ChoosePet", "none") and not valid("ChoosePet", "fake"))
assert(valid("ClaimHoliday") and not valid("ClaimHoliday", 1))
assert(valid("SetSetting", "language", "de") and not valid("SetSetting", "language", "xyz"))
