# NORTHSTAR

<div align="center">

<h1>Northstar Neovim Distribution</h1>

<p>
  A modular, profile-driven Neovim environment for engineering work.<br>
  LSP, completion, Treesitter, Git, a multi-language debugger, live dashboard,
  code runners, project tools and optional agent integration in one distribution.
</p>

[![Neovim 0.13+](https://img.shields.io/badge/Neovim-0.13%2B-57A143?style=for-the-badge&logo=neovim&logoColor=white)](https://neovim.io/)
[![Lua](https://img.shields.io/badge/Lua-5.1%20%2F%20LuaJIT-2C2D72?style=for-the-badge&logo=lua&logoColor=white)](https://www.lua.org/)
[![MIT License](https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge)](LICENSE)
[![Linux](https://img.shields.io/badge/Linux-supported-FCC624?style=for-the-badge&logo=linux&logoColor=black)](docs/installation.md)
[![macOS](https://img.shields.io/badge/macOS-targeted-000000?style=for-the-badge&logo=apple&logoColor=white)](docs/installation.md)
[![Windows](https://img.shields.io/badge/Windows-targeted-0078D6?style=for-the-badge&logo=windows&logoColor=white)](docs/installation.md)

<img src="docs/images/01-dashboard.png" alt="Northstar dashboard" width="92%">

</div>

Northstar is not a collection of unrelated plugin settings. It is a layered
Neovim distribution with a resolved configuration, profile-aware plugin graph,
feature lifecycle, platform preparation, health checks, shared utilities and
explicit integration boundaries. The default developer profile is a complete
engineering workstation; the core profile remains lightweight; scientific and
AI engineering profiles add their respective capabilities.

## Quick links

[Installation](docs/installation.md) ·
[Configuration](docs/configuration.md) ·
[Profiles](docs/profiles.md) ·
[Architecture](docs/architecture.md) ·
[Debugging](docs/debugging.md) ·
[Keymaps](docs/keymaps.md) ·
[Plugins](docs/plugins.md) ·
[Languages](docs/languages.md) ·
[Commands](docs/commands.md) ·
[Gallery](docs/gallery.md) ·
[Troubleshooting](docs/troubleshooting.md)

## Why Northstar

| | Northstar behavior |
|---|---|
| **Profile-driven** | `core`, `developer`, `scientific` and `ai_engineering` compose capabilities and plugin groups. |
| **Modular** | Core, configuration, plugin registry, feature modules, integrations and utilities have separate ownership. |
| **Pinned** | `lazy-lock.json` records exact plugin commits; `:Lazy restore` reproduces the tested plugin graph. |
| **Cross-platform** | Linux, macOS and Windows path, shell, terminal, process and dashboard behavior are handled explicitly. |
| **Healthy by design** | `:checkhealth northstar.core`, `:NorthstarHealth`, `:NorthstarDebugInfo` and validation scripts expose state. |
| **Safe to extend** | `northstar.user.lua` is Git-ignored, profile overrides are composable and setup tables have explicit precedence. |
| **Optional agent work** | NSOH integration is isolated behind a public boundary and defaults to confirmation for editor access. |

## Capability map

| Area | Included capabilities |
|---|---|
| **Editing** | LSP, Blink completion, LuaSnip-compatible snippets, friendly-snippets, autopairs, Conform formatting, Treesitter highlighting/indent, lazydev Lua typing. |
| **Language tooling** | Mason LSP/server management, basedpyright, ruff, lua_ls, clangd, rust_analyzer, gopls, ts_ls, bashls, clang-format, stylua, tree-sitter CLI. |
| **Debugging** | nvim-dap, dap-ui, virtual text, persistent breakpoints, breakpoint kinds, scopes, expressions, stack navigation, restart, run-to-cursor, exceptions and `.vscode/launch.json` mappings. |
| **Languages** | Python/debugpy, C/C++/Rust via codelldb, lldb-dap or GDB, Go/Delve, JavaScript/TypeScript/js-debug. |
| **Navigation** | Neo-tree, Telescope find files/live grep/buffers/help, ProjectHub, Xmap minimap, bufferline, window navigation. |
| **Git** | gitsigns hunks/blame/staging/reset, Diffview working tree/file/repository history, Neogit commit/UI, Atlas Jira/Bitbucket integration. |
| **Execution** | `<leader>x` save-and-run for Python, JavaScript, TypeScript, Go, C, C++, Rust, shell, Lua and more; ToggleTerm floating terminal. |
| **Appearance** | Tokyo Night Moon, Storm, Night and Day; transparent mode; lualine; bufferline; which-key; web-devicons; Starfall background animation. |
| **Statusline** | LazyVim-style global lualine layout: mode, branch, root, diagnostics, file icon/path, DAP/lazy updates, Git diff, progress/location and clock. |
| **Dashboard** | Live system metrics, Git state, plugin statistics, profile, quick actions, command/keymap reference, tips and Starfall. |
| **Projects** | ProjectHub roots, project switching, language/project context and Northstar project commands. |
| **Markdown** | render-markdown, Vellum preview, Markdown filetype settings and preview keymap. |
| **Scientific** | Scientific runtime discovery/reporting for Python, R and Julia when the profile enables it. |
| **Agent integration** | NSOH command/RPC/panel/patch lifecycle, selection tools, sandbox patch review, status/metrics, model switching and permission modes. |
| **Productivity** | Tuna competitive programming menu, autosave, desktop notifications, snippets, filetype settings and terminal/CLI switching. |

## Screenshots

<div align="center">

<table>
  <tr>
    <td><img src="docs/images/01-dashboard.png" alt="Dashboard"></td>
    <td><img src="docs/images/02-explorer-and-editor.png" alt="Explorer and editor"></td>
  </tr>
  <tr>
    <td><img src="docs/images/05-lsp-hover.png" alt="LSP hover"></td>
    <td><img src="docs/images/06-completion.png" alt="Completion"></td>
  </tr>
  <tr>
    <td><img src="docs/images/09-debug-python.png" alt="Python debugging"></td>
    <td><img src="docs/images/10-debug-c.png" alt="C debugging"></td>
  </tr>
  <tr>
    <td><img src="docs/images/11-debug-go.png" alt="Go debugging"></td>
    <td><img src="docs/images/12-debug-javascript.png" alt="JavaScript debugging"></td>
  </tr>
  <tr>
    <td><img src="docs/images/15-git-hunk-preview.png" alt="Git hunk preview"></td>
    <td><img src="docs/images/17-neogit.png" alt="Neogit"></td>
  </tr>
  <tr>
    <td><img src="docs/images/18-terminal.png" alt="Floating terminal"></td>
    <td><img src="docs/images/28-project-hub.png" alt="ProjectHub"></td>
  </tr>
  <tr>
    <td><img src="docs/images/25-nsoh-tools.png" alt="NSOH tools"></td>
    <td><img src="docs/images/26-nsoh-status.png" alt="NSOH status"></td>
  </tr>
</table>

</div>

The full [gallery](docs/gallery.md) includes all 29 captured views, from find
files and diagnostics through breakpoint kinds, scopes, health, Mason, Markdown,
opaque backgrounds and the Tuna menu.

<details>
<summary><b>Open the complete image gallery</b></summary>

| | | |
|---|---|---|
| ![Dashboard](docs/images/01-dashboard.png) | ![Explorer and editor](docs/images/02-explorer-and-editor.png) | ![Find files](docs/images/03-find-files.png) |
| ![Search text](docs/images/04-search-text.png) | ![LSP hover](docs/images/05-lsp-hover.png) | ![Completion](docs/images/06-completion.png) |
| ![Diagnostics](docs/images/07-diagnostics.png) | ![Which-key debugger](docs/images/08-which-key-debug.png) | ![Python debug](docs/images/09-debug-python.png) |
| ![C debug](docs/images/10-debug-c.png) | ![Go debug](docs/images/11-debug-go.png) | ![JavaScript debug](docs/images/12-debug-javascript.png) |
| ![Breakpoint kinds](docs/images/13-breakpoint-kinds.png) | ![Scopes float](docs/images/14-scopes-float.png) | ![Git hunk preview](docs/images/15-git-hunk-preview.png) |
| ![Diffview](docs/images/16-diffview.png) | ![Neogit](docs/images/17-neogit.png) | ![Floating terminal](docs/images/18-terminal.png) |
| ![Run file](docs/images/19-run-file.png) | ![Minimap](docs/images/20-minimap.png) | ![Markdown](docs/images/21-markdown.png) |
| ![Health](docs/images/22-health.png) | ![Plugin manager](docs/images/23-plugin-manager.png) | ![Mason](docs/images/24-mason.png) |
| ![NSOH tools](docs/images/25-nsoh-tools.png) | ![NSOH status](docs/images/26-nsoh-status.png) | ![Opaque background](docs/images/27-opaque-background.png) |
| ![ProjectHub](docs/images/28-project-hub.png) | ![Tuna menu](docs/images/29-tuna-menu.png) | |

</details>

## Installation

Clone the repository, enter it and run the installer for your platform:

```sh
git clone https://github.com/Izik-us/nvim-northstar.git northstar
cd northstar
./scripts/install.sh          # Linux / macOS
pwsh -File scripts/install.ps1 # Windows
```

The installer backs up an existing Neovim configuration to a timestamped
directory, copies Northstar into the Neovim configuration location and restores
the plugin commits pinned in `lazy-lock.json`.

Then start Neovim and run:

```vim
:checkhealth northstar.core
:NorthstarHealth
:NorthstarDebugInfo
```

On a first start, Mason and Treesitter may download language servers, tools,
parsers and adapters in the background. Watch `:Mason`, `:messages` and the
dashboard plugin statistics until setup settles.

For manual installation, requirements, platform locations and removal:
[Installation guide](docs/installation.md).

## Environment and dependencies

### Required

| Dependency | Purpose |
|---|---|
| **Neovim 0.13+** | Required runtime floor; Northstar checks `vim.fn.has("nvim-0.13")`. |
| **Git** | lazy.nvim bootstrap, plugin restore, Git integration, dashboard Git state and NSOH repository discovery. |
| **Network access** | First-start plugin, parser, server, formatter and adapter downloads. |
| **A C compiler** | Treesitter parser compilation and C/C++ debugging/build workflows. |
| **A Nerd Font** | Icons in lualine, bufferline, Neo-tree, which-key and other UI plugins. |
| **curl, tar, unzip** | Mason package downloads on supported platforms. |
| **ripgrep** | Telescope live grep (`<leader>fg`). |

### Optional but capability-enabling

| Dependency | Enables |
|---|---|
| Python 3 + `venv` | Python LSP/formatting/debugging, Python runner, scientific profile. |
| Node.js + npm | ts_ls, bashls, JavaScript/TypeScript debug, TypeScript runner. |
| Go | gopls, Go runner, Delve debug adapter. |
| Rust + Cargo | rust-analyzer, rustfmt, Cargo runner/debug build. |
| GCC/G++/Clang | C/C++ compile/run and native debug backend. |
| GDB 14+ or LLDB | Native C/C++/Rust debugging when selected as the backend. |
| `fd` | Faster Telescope file discovery when available. |
| `nsoh` CLI | Optional NSOH agent integration; `nsoh.command` can also name Python module invocation. |
| `d2` | Diagram rendering utilities and D2-related workflows. |
| `tree-sitter` CLI | Parser installation/build; Mason installs `tree-sitter-cli` when absent. |

The dashboard environment detector reports Git, Python, Node, npm, Cargo, Rust,
GCC/G++, Clang, clangd, D2, NSOH, PowerShell, Bash and related tool availability.
The health check also reports language-specific toolchain state.

### Platform behavior

| Platform | Behavior |
|---|---|
| Linux | Primary developed/tested environment; POSIX shell, load average and process metrics. |
| macOS | Targeted by CI/installers; POSIX shell behavior and macOS dashboard metrics. |
| Windows | `%LOCALAPPDATA%\nvim` install location, PowerShell/cmd/Git Bash terminal discovery, Git usr/bin PATH preparation, Windows memory/CPU metrics and Windows runner quoting. |

CI currently runs unit/structural tests on Ubuntu, macOS and Windows. Native
Windows/Linux/macOS CI remains necessary for shell and operating-system behavior;
the project is developed and tested primarily on Linux.

## Architecture

Northstar uses a configuration → profile → plugin registry → feature lifecycle:

```mermaid
flowchart LR
  A[init.lua] --> B[northstar.setup]
  B --> C[Configuration load]
  C --> D[Profile resolve]
  D --> E[Platform prepare]
  E --> F[Core options/autocmds/keymaps/commands]
  D --> G[Plugin registry]
  G --> H[lazy.nvim setup]
  H --> I[Enabled feature setup]
  I --> J[Dashboard / autosave / desktop]
  C --> K[northstar.user.lua]
  C --> L[setup table overrides]
```

### Layer ownership

| Layer | Responsibility |
|---|---|
| `init.lua` | Neovim entry point, Python host discovery and `require("northstar").setup()`. |
| `lua/northstar/init.lua` | Version guard, configuration load, path preparation, core setup, lazy.nvim setup and feature lifecycle. |
| `lua/northstar/config.lua` | Defaults/profile/user/setup precedence and deep merge. |
| `lua/northstar/defaults.lua` | Default profile, feature map, UI, NSOH, debugger, project, autosave and notification settings. |
| `lua/northstar/profiles/` | `core`, `developer`, `scientific` and `ai_engineering` feature contracts and inheritance. |
| `lua/northstar/core/` | Options, platform, bootstrap, keymaps, commands, diagnostics, autocmds, servers, health and transparency. |
| `lua/northstar/plugins/registry.lua` | Profile-filtered plugin specification composition; disabled capability modules are not required. |
| `lua/northstar/plugins/` | lazy.nvim specs grouped by UI, navigation, completion, LSP, formatting, debugging, Git, terminal and productivity. |
| `lua/northstar/features/` | Runtime workflows: runner, projects, Markdown, scientific discovery, themes, dashboard, autosave and debugger. |
| `lua/northstar/features/debug/` | One module per language family plus shared breakpoint, keymap, UI and executable utilities. |
| `lua/northstar/features/ai/nsoh/` | NSOH command, RPC, panel, patch and public integration boundary. |
| `lua/northstar/utils/` | Process, shell, path, desktop notification and table helpers. |
| `after/ftplugin/` | Filetype-specific options and behavior. |
| `snippets/` | VSCode-style snippets and package registration. |
| `scripts/` | Installers, doctor, structural validation and debug persistence checks. |
| `tests/` | Unit, integration, plugin graph, runner, dashboard, debug and NSOH contract tests. |

Configuration precedence is:

1. `lua/northstar/defaults.lua`
2. Selected profile feature inheritance
3. `northstar.user.lua` beside `init.lua`
4. Table passed to `require("northstar").setup({...})`

The profile resolver merges inherited feature maps. The plugin registry receives
the resolved config and only requires enabled capability modules. Feature setup
uses the same resolved feature map, keeping plugin selection and runtime
commands aligned.

For the complete architecture notes: [Architecture](docs/architecture.md).

## Profiles

| Profile | Developer plugins | Runner | NSOH | Markdown | Projects | Scientific |
|---|---:|---:|---:|---:|---:|---:|
| `core` | No | No | No | No | No | No |
| `developer` | Yes | Yes | Yes | Yes | Yes | No |
| `scientific` | Yes | Yes | Yes | Yes | Yes | Yes |
| `ai_engineering` | Yes | Yes | Yes | Yes | Yes | Yes |

`developer` is the default. `scientific` and `ai_engineering` extend
`developer`; `ai_engineering` explicitly enables NSOH and scientific discovery.
`core` retains Northstar identity, theme, dashboard and visual layer without
the developer plugin set.

Override a profile at startup:

```lua
require("northstar").setup({
  profile = "core",
  features = { runner = true, projects = false },
})
```

Full profile details: [Profiles](docs/profiles.md).

## Debugger

The debugger is assembled from one module per language family:

- `python.lua` — debugpy and Python interpreter discovery.
- `native.lua` — C/C++/Rust through codelldb, lldb-dap or GDB.
- `go.lua` — Delve.
- `javascript.lua` — vscode-js-debug for JavaScript/TypeScript.
- `breakpoints.lua` — persistent breakpoint storage.
- `keymaps.lua` — lazy-loaded DAP keys and function keys.
- `ui.lua` — dap-ui, signs, virtual text, scopes and status.
- `util.lua` — executable/build/argument helpers.

Adapters are detected and Mason installation is gated by toolchain availability.
Northstar defines adapter/configuration behavior itself; Mason's handlers are
not used to duplicate it. `.vscode/launch.json` entries are mapped to matching
filetypes. Persistent breakpoints are enabled by default.

Start with `<F5>`, toggle a breakpoint with `<F9>`, press `<leader>` and wait
for the debugger menu, or run `:NorthstarDebugInfo`. Full setup:
[Debugging guide](docs/debugging.md).

## Configuration

`northstar.user.lua` is the recommended persistent override file. It is
Git-ignored and must return a table:

```lua
return {
  profile = "developer",
  features = {
    nsoh = true,
    runner = true,
    markdown = true,
    projects = true,
    scientific = false,
  },
  ui = {
    theme = "tokyonight-moon",
    transparent = true,
  },
  projects = {
    roots = { { "~/code", 2 } },
  },
  nsoh = {
    command = { "nsoh" },
    editor_access = "confirm",
  },
  debug = {
    native_backend = "codelldb",
  },
}
```

Configuration details: [Configuration](docs/configuration.md).

## Commands and keymaps

The leader key is `Space`. Press `<leader>` and wait for which-key, or use
`<leader>?` for buffer-local mappings.

| Key | Action |
|---|---|
| `<leader>h` | Northstar dashboard |
| `<leader>e` | Toggle Neo-tree |
| `<leader>ff` | Find files |
| `<leader>fg` | Live grep |
| `<leader>x` | Save and run current file |
| `<leader>t` | Floating terminal |
| `<leader>du` | Toggle DAP UI |
| `<leader>db` | Toggle breakpoint |
| `<leader>dc` | Continue/start debugger |
| `<leader>gd` | Diff working tree |
| `<leader>gg` | Open Neogit |
| `<leader>p` | Northstar projects |
| `<leader>ss` | Toggle Starfall |
| `<leader>aa` | Apply verified NSOH patch |
| `<leader>ai` | Ask NSOH agent |

The complete mapping reference: [Keymaps](docs/keymaps.md).

## Validation and development

Run from the repository root:

```sh
nvim --headless -u NONE -l tests/run.lua
nvim --headless -u NONE -l scripts/validate.lua
nvim --headless "+luafile tests/debug/e2e.lua"
./tests/debug/persistence.sh
```

The suite covers debugger helpers, agent editor permissions, profile resolution,
plugin graph selection, runner command construction, NSOH public API contracts,
dashboard data access and integration behavior. Real debug sessions require
installed adapters/toolchains.

Formatting:

```sh
stylua lua after tests scripts
```

Contribution workflow and debug-language extension:
[Contributing](CONTRIBUTING.md).

## Documentation

| Guide | Guide |
|---|---|
| [Installation](docs/installation.md) | [Configuration](docs/configuration.md) |
| [Profiles](docs/profiles.md) | [Architecture](docs/architecture.md) |
| [Debugging](docs/debugging.md) | [Keymaps](docs/keymaps.md) |
| [Commands](docs/commands.md) | [Plugins](docs/plugins.md) |
| [Languages](docs/languages.md) | [NSOH agent](docs/nsoh.md) |
| [Dashboard](docs/dashboard.md) | [Troubleshooting](docs/troubleshooting.md) |
| [Gallery](docs/gallery.md) | [Migration status](docs/migration-status.md) |

## Security

Northstar runs ordinary Lua at startup, builds/runs project code when asked,
uses `.vscode/launch.json` entries and exposes optional NSOH editor access.
Review the security notes before enabling permissive agent access:
[Security](SECURITY.md).

## License

Northstar is MIT licensed. See [LICENSE](LICENSE).
