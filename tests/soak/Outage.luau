--!strict
local Store = require("./Store")
local World = require("./World")
return function(receipt: boolean)
	local db = Store.new({ calls = 0, errors = 0, delays = 0, writes = 0, peak = 0, budget = 0, waitSeconds = 0 })
	local w = World.new(db, 1)
	local info = { PlayerId = 1, ProductId = w.products.rain.robloxId, PurchaseId = "test" }
	db.delay = true
	db.interrupt = function()
		assert(not w.process(info), "processed while loading")
	end
	local p = w.join(1)
	w.fire(p, "ClaimGift")
	local amount = w.features.gifts[1]
	assert(w.progress(p).coins == amount)
	db.fail = 3
	local granted = receipt and w.process(info)
	w.leave(p)
	w.unix += 181
	local nextPlayer = w.join(1)
	assert(w.progress(nextPlayer).coins == amount, if receipt then "W2" else "W1")
	if receipt then
		assert(granted and w.process(info), "receipt not recovered")
		local profile = db.read(w, 1).data
		assert(#profile.receipts == 1 and profile.rainCredits == 0, "rain replay")
	end
	w.leave(nextPlayer)
end
