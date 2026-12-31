# Keymaps

Leader is Space. Existing mappings are preserved in plugin specifications and `core/keymaps.lua`. Key groups include Find (`<leader>f`), Git (`<leader>g`), Code (`<leader>c`), Debug (`<leader>d`), NSOH (`<leader>a`), and buffers (`<leader>b`).

## Northstar and NSOH (leader is Space)

| Key | Action |
| --- | --- |
| `<leader>h` | Dashboard |
| `<leader>C…` | Tuna (moved from `<leader>t`, which opens the terminal) |
| `<leader>ai` / `<leader>aI` (visual) | Ask / ask about selection |
| `<leader>ar` `<leader>ac` | Verified run / cancel |
| `<leader>as` `<leader>at` | Status / tools |
| `<leader>av` `<leader>ao` | Toggle panel / split or float |
| `<leader>aS` `<leader>aq` `<leader>aR` | Start / stop / restart |
| `<leader>am` `<leader>aM` `<leader>aT` | Mode / model / terminal |
| `<leader>ap` `<leader>aP` `<leader>ad` | Patch / patch list / Diffview |
| `<leader>aa` `<leader>au` | Apply / discard |
| `<leader>af` `<leader>ae` `<leader>aw` | Find / reach / impact |
| `<leader>aC` `<leader>aU` | Repository / user config |
| `<leader>al` `<leader>ag` | CLI / raw RPC (type arguments) |
| `<leader>aN` | Test desktop notification |

## Options

Pass these to `require("northstar").setup` in `init.lua`:

```lua
nsoh = { panel_style = "float" },                      -- default "split"
notifications = { enabled = true, when = "always" },   -- default "unfocused"
```

Desktop notifications cover prompts and completions from `:NsohAsk` and `:NsohRun`, not prompts typed inside the terminal REPL.
