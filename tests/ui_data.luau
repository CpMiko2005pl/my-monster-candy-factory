--!strict
local locale = require("../src/shared/Locale")
local catalog = require("../src/shared/ShopCatalog")
local format = require("../src/shared/Format")
for _, language in locale do
	for key, text in language do
		assert(#text > 0 and locale.pl[key] and locale.en[key], key)
		assert(select(2, locale.en[key]:gsub("%%s", "")) == select(2, locale.pl[key]:gsub("%%s", "")), key)
	end
end
local expected = {
	boots = 79,
	auto = 149,
	double = 199,
	vip = 249,
	haunted = 299,
	ice = 299,
	galaxy = 399,
	small = 25,
	large = 79,
	rain = 49,
}
for i, item in catalog do
	assert(expected[item.id] == item.price and (item.robloxId > 0) == (item.enabled ~= false), item.id)
	assert(item.pass == (i <= 7))
	assert(locale.en[item.id] and locale.en[item.id .. "Info"])
	expected[item.id] = nil
end
assert(next(expected) == nil)
for n, s in
	{
		[0] = "0",
		[999] = "999",
		[1000] = "1K",
		[1125000] = "1.1M",
		[1200] = "1.2K",
		[999999] = "1M",
		[3400000] = "3.4M",
		[1e9] = "1B",
	}
do
	assert(format(n) == s)
end
