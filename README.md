# Northstar

NORTHSTAR is a full-featured, modular Neovim distribution built around a fast engineering workflow, a futuristic startup dashboard, ambient starfall, and first-class NSOH integration. It currently targets **Neovim 0.13+**.

## Status

The native startup dashboard identifies the distro as NORTHSTAR and displays locally collected host, CPU, memory, uptime, disk, project, Git, recent-file, and plugin-runtime information. It refreshes while open and exposes quick launch actions. Values that the operating system does not expose are marked unavailable rather than fabricated. See [Dashboard](docs/dashboard.md). `:NorthstarDashboard` reopens it at any time.

## Installation

Back up your existing Neovim configuration, then clone this repository into your Neovim config directory. On Windows this is normally `%LOCALAPPDATA%\nvim`; on Linux/macOS it is normally `~/.config/nvim`. Start Neovim and allow lazy.nvim to install plugins.

## Requirements

- Neovim 0.13+
- Git
- Network access for first-time plugin installation
- Optional language tools: Python, clang/gcc, Rust, language servers, formatters and debuggers
- Optional NSOH CLI (`nsoh` on PATH)

Run `:NorthstarHealth` after startup. Persistent overrides live in
`northstar.user.lua` beside `init.lua`; see [Configuration](docs/configuration.md)
for precedence and examples.

## Profiles

Northstar provides `core`, `developer`, `scientific`, and `ai_engineering`
profiles. Profile selection controls both feature initialisation and the
plugin graph passed to lazy.nvim. See [Profiles](docs/profiles.md).

## Starfall

Starfall.nvim is pinned in the distro and starts automatically during Neovim startup. The NORTHSTAR dashboard is intentionally eligible for the animation. Press `<leader>ss` or run `:StarfallToggle` to toggle ambient twinkling stars, falling stars, and golden shooting stars in eligible windows.
