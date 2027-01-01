# Changelog

## Unreleased

### Changed
- Main theme is now Tokyo Night (moon); transparency keeps selection, search and diff backgrounds.

### Added
- Modular debugger for Python, C, C++, Rust, Go, JavaScript and TypeScript, with persistent breakpoints and real-session tests.
- `nsoh.editor_access` (default `confirm`) for agent requests that execute or overwrite.
- Autocommands, filetype settings, snippets, more runners and language servers, CI, installers, documentation.

### Fixed
- Dashboard load average on Linux and macOS.
- First-start errors before the Mason registry or `tree-sitter` CLI were available.
- Hardcoded personal project paths; `:NsohCli` ignoring `nsoh.command`; unreadable hover highlight.
- `:DapContinue` and related commands not loading the debugger.

- Raised the supported runtime floor to Neovim 0.13.
- Added the NORTHSTAR startup dashboard with quick launch actions, command/keymap reference, usage tips, and runtime context.
- Added pinned starfall.nvim integration with `<leader>ss` / `:StarfallToggle`.
- Established the first modular Northstar architecture from the supplied Neovim configuration.
- Preserved the existing lazy.nvim plugin specifications and lockfile.
- Extracted core options, platform preparation, health checks, LSP keymaps, runner, theme commands, and NSOH integration entry point.
- Fixed Windows dashboard memory metrics using modern libuv APIs with a CIM fallback; replaced unsupported Windows load averages with a clearly labelled live CPU-load percentage.
- Made Starfall dashboard-persistent with an explicit dashboard-safe ignore list, a state-aware watchdog, and a dashboard-local start-only keymap.

## Fixes and additions (2026-12-30)

- `:checkhealth northstar.core` and `:NorthstarHealth` now produce a report.
- Desktop notifications, floating NSOH panel, keymaps for NSOH commands and the dashboard.
- Diffview preview shows the pending patch, with or without a Git repository.
- Fixed `:NsohTerminal` taking over the edited buffer, non-ASCII truncation, indent loss, and dashboard window options leaking.

## Banner and fixes (2026-12-31)

- Redrew the dashboard banner as a 5x7 pixel font in the left column; fixed the one-column shift beside long system values.
- NSOH: `:NsohCancel` now really stops the agent (by stopping NSOH), quitting saves unapplied edits, and requests are no longer lost during prompts.
- Debug and Tuna menu keys work before their plugins have loaded.
- Terminal keys follow the runner feature; ProjectHub works with `core` + `projects`; session restore tolerates scratch buffers.
- `init.lua` no longer overrides `northstar.user.lua`.
