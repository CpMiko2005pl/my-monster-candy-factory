--!strict
local Logic = require("../src/client/Guide/Logic")

assert(Logic.trailCount(18, 0, 4, 14) == 4)
assert(Logic.trailCount(56, 1, 4, 14) == 14)
assert(Logic.trailCount(57, 0, 4, 14) == 0)
assert(Logic.trailCount(28, 12, 4, 14) == 0)
assert(Logic.trailCount(28, 0, 4, 14) == 7)
