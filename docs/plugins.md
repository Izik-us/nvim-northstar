# Plugin architecture

Plugin specifications are grouped by capability under `lua/northstar/plugins/`. `lua/northstar/plugins/registry.lua` builds the complete spec from the resolved configuration before lazy.nvim is called.

Disabled module groups are not required or evaluated. The optional ProjectHub specification is filtered separately from the navigation group. This means the `core` profile does not install or load the developer plugin groups merely because their Lua modules exist in the distribution.

Plugin dependencies declared inside an enabled specification remain lazy.nvim-managed. A dependency that is also declared as a top-level feature plugin is only present when that feature is enabled; feature-specific plugin modules should not declare dependencies on disabled feature plugins.

To add a plugin:
1. Add its spec to the appropriate capability module.
2. If it is feature-specific within a shared module, filter it in `plugins/registry.lua`.
3. Add a registry test for enabled and disabled profiles.
4. Update `lazy-lock.json` through lazy.nvim after validating the plugin.
