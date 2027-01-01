# Troubleshooting

Start with `:checkhealth northstar.core`, `:messages` and `:Lazy`.

| Symptom | Fix |
|---|---|
| Icons show as boxes | Use a Nerd Font in your terminal |
| Parser build errors on start | Install a C compiler; `:MasonInstall tree-sitter-cli`. Large parsers can run out of memory on small machines |
| A server or adapter is missing | `:Mason`, then `:MasonLog` |
| `gopls` fails to install | Update Go |
| Debugger says no adapter | `:NorthstarDebugInfo`; see [debugging](debugging.md) |
| Breakpoint shows `○` | The line has no code, or the program was built without `-g` |
| Debug log | `:DapShowLog` |
| Minimap refuses a file | xmap has no provider for it (including Python) |
| `<leader>x` on C/C++ leaves a binary | The runner compiles next to the source file |
| NSOH unavailable | Put `nsoh` on `PATH` or set `nsoh.command` |
