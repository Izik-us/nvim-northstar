# Installation

## Requirements

| Needed | Why |
|---|---|
| Neovim 0.13+ | Minimum supported version |
| Git | Plugin installation |
| A C compiler | Building Treesitter parsers, debugging C/C++ |
| A Nerd Font | Icons |
| `curl`, `tar`, `unzip` | Mason downloads |
| `ripgrep` | Text search (`<leader>fg`) |
| Network access | First start |

Optional, each enabling its own support: Python 3 (with `venv`), Node.js, Go, Rust, GDB 14+ or LLDB, `fd`, and the `nsoh` CLI.
The `tree-sitter` CLI is installed through Mason if it is not on `PATH`.

## Steps

Run `scripts/install.sh` (Linux/macOS) or `scripts/install.ps1` (Windows) from a clone. It backs up any existing
configuration, copies Northstar into place and restores the plugin versions pinned in `lazy-lock.json`.

To do it by hand: back up your config directory (`~/.config/nvim` or `%LOCALAPPDATA%\nvim`), clone into it and start `nvim`.

## First start

Language servers, formatters and debug adapters download in the background. Watch `:Mason` and `:messages`.
When it settles, run `:checkhealth northstar.core` and `:NorthstarDebugInfo`.

## Updating and removing

Update with `git pull`, then `:Lazy restore`. To remove, delete the config directory plus the `nvim` folders
under your data, state and cache directories (`:echo stdpath('data')`).
