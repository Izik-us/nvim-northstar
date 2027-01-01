# Migration status

## Preserved in the initial extraction
- Neovim 0.13+ guard and Windows PATH preparation for Git for Windows and D2.
- Original editor options and leader keys.
- All 22 lazy.nvim plugin declarations, grouped by responsibility.
- Original lazy-lock.json.
- LSP setup and LSP keymaps, diagnostic configuration, split navigation.
- Floating terminal switching and NSOH CLI/RPC/config commands.
- Moonlight colorscheme integration and Lualine theme synchronization.
- Cross-platform Python, C, C++, and Rust save-and-run workflow.
- Original NSOH JSON-lines client, including its existing command/keymap and patch safety behavior.

## Deliberately staged, not yet complete
- NSOH internals remain in the preserved `client.lua`; the sibling rpc/panel/patches modules are compatibility facades, not independent implementations yet. Splitting them safely requires RPC and patch lifecycle regression tests.
- Profiles are defined but the activation/merge resolver is not yet wired into plugin filtering.
- User-local config loading and a real install/update manager remain to be implemented.
- Automated unit/integration/platform tests are only smoke-test scaffolding at this stage.
- macOS/Linux/Windows runtime validation has not been performed in this environment.
