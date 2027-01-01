# Debugging

Built on nvim-dap, nvim-dap-ui and nvim-dap-virtual-text. Available in every profile with `developer` enabled.

## Quick start

1. Open a source file and press `<leader>db` (or `F9`) on a line.
2. Press `<leader>dc` (or `F5`) and pick a configuration.
3. Step with `F10`, `F11`, `F12`. Inspect values in the side panel, at the end of lines, or with `<leader>de`.
4. `<leader>dt` stops the session.

![Debugging C](images/10-debug-c.png)

## Languages

| Language | Adapter | Extra requirement | Configurations |
|---|---|---|---|
| Python | debugpy | Python 3 | current file, with arguments, module, pytest file, attach |
| C / C++ | CodeLLDB, `lldb-dap` or GDB 14+ | gcc or clang | build and debug, with arguments, existing executable, attach |
| Rust | same as C | rustc or Cargo | build and debug, with arguments, existing executable, attach |
| Go | Delve | Go | package, with arguments, tests, attach |
| JavaScript | js-debug | Node | current file, with arguments, attach |
| TypeScript | js-debug + tsx | `tsx` (project or global) | as above plus a tsx launch |

Mason installs adapters for the toolchains it finds. Check with `:NorthstarDebugInfo`.

## Breakpoints

`<leader>db` toggle, `<leader>dB` condition, `<leader>dh` hit count, `<leader>dl` logpoint, `<leader>dx` clear all.
They are saved per project under `stdpath('state')/northstar/breakpoints` and restored when the file is opened.

![Breakpoint kinds](images/13-breakpoint-kinds.png)

## Building

C and C++ "build and debug" compiles **only the current file** with `-g -O0` into the cache directory. For multi-file
projects, build yourself and choose "Debug an existing executable". Rust uses `cargo build` when there is a `Cargo.toml`.
Build errors open in the quickfix list.

## Python interpreter

In order: `$VIRTUAL_ENV`, `$CONDA_PREFIX`, the project's `.venv` or `venv`, then `python3`.

## launch.json

nvim-dap reads `.vscode/launch.json`. The types `python`, `debugpy`, `cppdbg`, `codelldb`, `lldb`, `node`, `pwa-node`
and `go` are mapped to Northstar's adapters. VS Code-only options may not apply. Read a cloned project's `launch.json`
before running it: it can start any program.

## Settings

```lua
-- northstar.user.lua
return {
  debug = {
    persist_breakpoints = true,
    virtual_text = true,
    auto_open_ui = true,
    auto_close_ui = true,      -- false keeps output visible after the program exits
    install_adapters = true,
    native_backend = "codelldb", -- "codelldb" | "lldb-dap" | "gdb"
  },
}
```

## GDB note

GDB older than 16 can run a program before breakpoints are in place. Northstar pauses at `main`, lets them apply and
resumes automatically.

## Extending

Add `lua/northstar/features/debug/<name>.lua` with `setup(dap, options)`, list it in `M.languages`, and add a case to
`tests/debug/e2e.lua`.

## Tests

`nvim --headless "+luafile tests/debug/e2e.lua"` runs real sessions and skips languages without tools.
`tests/debug/persistence.sh` checks breakpoints across restarts.
