--!strict
local format = require("../src/shared/Format")
assert(format(0) == "0" and format(4.5) == "4.5")
assert(format(1200) == "1.2K" and format(3400000) == "3.4M")
assert(format(999999) == "1M")
