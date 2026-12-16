--!strict
local Slab = require("../src/client/Clicks/Slab")

-- a belt 48 x 1.2 x 4 seen from above and from in front
assert(Slab.hit(0, 10, 0, 0, -1, 0, 24, 0.6, 2) == 9.4, "straight down hits the top")
assert(Slab.hit(30, 10, 0, 0, -1, 0, 24, 0.6, 2) == nil, "beside the belt")
assert(Slab.hit(0, 5, -20, 0, -0.2, 1, 24, 0.6, 2) ~= nil, "a slanted ray from the front")
assert(Slab.hit(0, 5, -20, 0, 0.2, 1, 24, 0.6, 2) == nil, "a ray that climbs away misses")
assert(Slab.hit(0, 0, 0, 1, 0, 0, 24, 0.6, 2) == 0, "starting inside counts as a hit at 0")
assert(Slab.hit(0, 0, 5, 1, 0, 0, 24, 0.6, 2) == nil, "parallel and outside")
print("clicks_slab ok")
