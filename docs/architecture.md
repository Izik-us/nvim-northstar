# Architecture

Northstar is a modular Neovim distribution. `init.lua` delegates to `northstar.setup()`, which resolves configuration, prepares the runtime, builds a profile-filtered plugin graph, and initialises enabled features.

## Layers

- **Core** owns editor lifecycle, platform preparation, options, keymaps, autocmds, commands, diagnostics and health reporting.
- **Configuration** owns defaults, profile inheritance, persistent user overrides and explicit setup overrides.
- **Plugin registry** owns plugin specification composition. Capability modules are not loaded when their feature is disabled.
- **Features** own Northstar workflows such as runner, projects, Markdown, scientific runtime discovery, themes and dashboard.
- **Integrations** provide boundaries to external systems, including NSOH.
- **Utilities** provide shared process, shell, path, desktop notification and table helpers.

## Debugger

`features/debug/` is split by concern: `init.lua` assembles it; `python.lua`, `native.lua`, `go.lua` and
`javascript.lua` each define adapters and configurations; `breakpoints.lua`, `keymaps.lua`, `ui.lua` and `util.lua`
are shared. `plugins/debugging.lua` only declares plugins and lazy-load triggers.

## NSOH integration boundary

The NSOH client remains the process/RPC orchestrator to preserve the existing protocol and safety behaviour. Public access is separated into transport (`rpc.lua`), panel (`panel.lua`), patch lifecycle (`patches.lua`) and command-registration (`commands.lua`) modules. These modules expose stable contracts and delegate to the client; they do not duplicate the agent loop, patch validation or apply safety.

This is an intentional compatibility boundary, not a claim that every internal function has already been physically extracted from the client. Further internal extraction should be performed only with lifecycle and protocol regression tests.

## Profile and plugin lifecycle

The profile resolver composes inherited feature maps. The plugin registry receives the resolved config and only requires enabled capability modules before lazy.nvim setup. Feature setup is then called from the same resolved feature map, keeping plugin selection and runtime commands aligned.

## Validation

Run `nvim --headless -u NONE -l tests/run.lua` from the repository root. The suite covers debugger helpers, agent editor permissions, profile resolution, plugin graph selection, runner command construction, NSOH public API contracts and dashboard data access. Native Windows/Linux/macOS CI remains necessary for shell and operating-system behaviour.
