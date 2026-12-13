--!strict
local outage = require("./soak/Outage")
outage(false)
outage(true)
require("./soak/Run")
