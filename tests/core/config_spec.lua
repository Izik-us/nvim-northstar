local config = require("northstar.config")

local core = config.load({ profile = "core" })
assert(core.profile == "core")
assert(core.features.developer == false)
assert(core.features.nsoh == false)
assert(core.features.runner == false)
assert(core.features.projects == false)
assert(core.features.markdown == false)

local developer = config.load({ profile = "developer" })
assert(developer.features.developer == true)
assert(developer.features.nsoh == true)
assert(developer.features.runner == true)
assert(developer.features.projects == true)

local scientific = config.load({ profile = "scientific" })
assert(scientific.features.scientific == true)
assert(scientific.features.nsoh == true)
assert(scientific.features.developer == true)

local ai = config.load({ profile = "ai_engineering" })
assert(ai.features.nsoh == true and ai.features.scientific == true)

local override = config.load({ profile = "core", features = { nsoh = true } })
assert(override.features.nsoh == true)
assert(override.features.developer == false)
print("config profile tests passed")
