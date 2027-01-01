# Contributing

1. Keep changes small and modular; one plugin group or feature per module.
2. Add a test for behaviour changes.
3. Run before opening a pull request:

```sh
nvim --headless -u NONE -l tests/run.lua
nvim --headless -u NONE -l scripts/validate.lua
nvim --headless "+luafile tests/debug/e2e.lua"   # needs debuggers installed
```

4. Format Lua with StyLua. Commit `lazy-lock.json` changes with the plugin change that caused them.

To add a debug language, create `lua/northstar/features/debug/<name>.lua` with `setup(dap, options)`
and `available()`, add it to `M.languages` in `init.lua`, and add a case to `tests/debug/e2e.lua`.
