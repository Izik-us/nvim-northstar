# Language support

| Language | LSP | Format | Debug | `<leader>x` |
|---|---|---|---|---|
| Python | ruff, basedpyright | ruff | yes | yes |
| C / C++ | clangd | clang-format | yes | yes |
| Rust | rust-analyzer | rustfmt | yes | yes |
| Lua | lua_ls | stylua | no | yes |
| Go | gopls | gofmt | yes | yes |
| JavaScript / TypeScript | ts_ls | language server only | yes | yes (TypeScript needs `tsx`) |
| Shell | bashls | language server only | no | yes |

Servers needing Go or Node are only installed where those exist. A current `gopls` also needs a recent Go.
Java and other languages can be added through `:Mason` and `lua/northstar/core/servers.lua`.
