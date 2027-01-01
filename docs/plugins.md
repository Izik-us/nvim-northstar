# Plugins

Versions are pinned in `lazy-lock.json`. Specs live in `lua/northstar/plugins/`.

| Area | Plugins |
|---|---|
| Manager | lazy.nvim |
| Appearance | tokyonight (moon), lualine, bufferline, web-devicons, mini.icons, starfall, which-key |
| Navigation | telescope, fzf-lua, neo-tree, projecthub, xmap, plenary, nui, snacks |
| Completion and snippets | blink.cmp, friendly-snippets, nvim-autopairs |
| Language tooling | nvim-lspconfig, mason, mason-lspconfig, mason-tool-installer, lazydev, conform, nvim-treesitter |
| Debugging | nvim-dap, nvim-dap-ui, nvim-dap-virtual-text, nvim-nio, mason-nvim-dap |
| Git | gitsigns, diffview, codediff, neogit, atlas (Jira/Bitbucket; needs your own credentials) |
| Markdown | render-markdown, vellum |
| Terminal and practice | toggleterm, tuna (competitive programming) |

## Adding a plugin

1. Add its spec to the matching module.
2. Gate feature-specific specs in `plugins/registry.lua` and add a registry test.
3. Install through lazy.nvim and commit the lockfile change.
