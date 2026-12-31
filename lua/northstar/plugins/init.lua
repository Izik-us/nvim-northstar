local state = require("northstar.state")
return require("northstar.plugins.registry").build(
  state.config or require("northstar.defaults")
)
