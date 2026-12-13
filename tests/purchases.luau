--!strict
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local data = serde.decode("json", fs.readFile("src/shared/Purchases.json"))
local ids: { [string]: boolean } = {}
local lastPrice = -1

for index, purchase in data.purchases do
	assert(purchase.order == index, `{purchase.id}: order must match its position`)
	assert(not ids[purchase.id], `{purchase.id}: duplicated id`)
	assert(purchase.kind == "machine" or purchase.kind == "boost", `{purchase.id}: unknown kind`)
	assert(purchase.kind == "machine" or purchase.value > 1, `{purchase.id}: a boost must raise income`)
	assert(purchase.price > lastPrice, `{purchase.id}: price must grow`)
	ids[purchase.id] = true
	lastPrice = purchase.price
end
assert(data.purchases[1].price == 0, "the first purchase must be free, players start with no cash")
print(`purchases: {#data.purchases} ok`)
