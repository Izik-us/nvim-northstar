# Northstar Dashboard

Northstar uses a native Lua dashboard rather than a third-party dashboard renderer. This keeps startup actions, session handling, profile information, and the NSOH integration under Northstar's control without introducing another UI dependency.

## Live information

The dashboard reads host and operating-system details, CPU model and logical-core count, system load averages when the platform exposes them, physical memory totals/free memory, system uptime, the current working volume's disk capacity, recent files from Neovim's `v:oldfiles`, the current project root, Git branch/worktree state, and lazy.nvim plugin/startup statistics.

Some operating systems do not expose load averages through libuv. Those fields explicitly say they are unavailable rather than displaying invented values. Weather and thermal readings are intentionally omitted: they require separate data providers and are not inferred from unrelated system metrics.

The dashboard refreshes its system and project snapshot every 15 seconds while it remains the current buffer. Disk and Git information are queried locally. No telemetry is transmitted.

## Starfall

Starfall is configured and started automatically during Neovim startup. The dashboard's `northstar-dashboard` filetype is deliberately not excluded from Starfall's ignore list. Its buffer remains a protected, ephemeral normal buffer because Starfall intentionally ignores non-normal buffer types. Use `<leader>ss` or `:StarfallToggle` to toggle the effect.

## Actions

- `e`: create a new buffer
- `f`: find files with Telescope
- `g`: search project text with Telescope
- `r`: browse recent files with Telescope
- `c`: edit Northstar's `init.lua`
- `L`: open lazy.nvim
- `p`: open ProjectHub
- `h`: run Northstar health checks
- `s`: restore the saved Northstar session
- `q`: quit Neovim

Run `:NorthstarDashboard` to reopen the dashboard.


### Windows system metrics

Windows does not expose the POSIX 1/5/15-minute load-average metric. Northstar therefore displays an instantaneous `CPU LOAD` percentage from the Windows `Win32_Processor.LoadPercentage` counter instead of presenting a fabricated load average. Physical memory uses libuv's `get_total_memory()` / `get_free_memory()` APIs, with a Windows CIM fallback to `Win32_OperatingSystem` when those APIs are unavailable.

While the Northstar dashboard is visible, a lightweight watchdog reasserts `:StarfallStart` every second. The dashboard-local `<leader>ss` mapping also starts rather than toggles the animation, so the effect cannot be toggled off from the dashboard. Other buffers retain the normal Starfall toggle behavior.
