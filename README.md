# Northstar

A modular Neovim distribution for engineering work: a multi-language debugger, LSP, completion, Git, a live dashboard and optional [NSOH](https://github.com/Izik-us/nsoh-harness) agent integration. Requires **Neovim 0.13+**.

![Dashboard](docs/images/01-dashboard.png)

![Debugging Python](docs/images/09-debug-python.png)

## Features

- **Theme:** [Tokyo Night](https://github.com/folke/tokyonight.nvim) moon, transparent by default.
- **Debugger** for Python, C, C++, Rust, Go, JavaScript and TypeScript, with persistent breakpoints and `.vscode/launch.json` support.
- **Editing:** LSP, completion, formatting, Treesitter, snippets.
- **Navigation:** Telescope, Neo-tree, buffers, ProjectHub, minimap.
- **Git:** gitsigns, Diffview, Neogit.
- **Running code:** `<leader>x` runs the current file; floating terminal.
- **Profiles:** `core`, `developer`, `scientific`, `ai_engineering`.

See the [gallery](docs/gallery.md) for every screen.

## Install

```sh
git clone <your-repository-url> northstar && cd northstar
./scripts/install.sh          # Linux / macOS
pwsh -File scripts/install.ps1   # Windows
```

An existing configuration is moved to a timestamped backup. Details and requirements: [installation](docs/installation.md).

Then run `nvim` and `:checkhealth northstar.core`.

## Documentation

| | |
|---|---|
| [Installation](docs/installation.md) | [Debugging](docs/debugging.md) |
| [Configuration](docs/configuration.md) | [Keymaps](docs/keymaps.md) |
| [Profiles](docs/profiles.md) | [Commands](docs/commands.md) |
| [Plugins](docs/plugins.md) | [Languages](docs/languages.md) |
| [NSOH agent](docs/nsoh.md) | [Dashboard](docs/dashboard.md) |
| [Architecture](docs/architecture.md) | [Troubleshooting](docs/troubleshooting.md) |

## Platform status

Developed and tested on Linux. macOS and Windows are targeted by the CI workflow and installers but have not yet been verified.

## License

MIT. See [LICENSE](LICENSE), [CONTRIBUTING](CONTRIBUTING.md) and [SECURITY](SECURITY.md).
