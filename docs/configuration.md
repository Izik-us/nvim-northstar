# Configuration

Later entries win:

1. `lua/northstar/defaults.lua`
2. The selected profile
3. `northstar.user.lua` beside `init.lua`
4. A table passed to `require("northstar").setup({...})`

`northstar.user.lua` is ignored by Git and must return a table. Restart after changing it.

```lua
return {
  profile = "developer",
  features = { nsoh = true, runner = true, markdown = true, projects = true, scientific = false },
  ui = { theme = "tokyonight-moon", transparent = true },
  projects = { roots = { { "~/code", 2 } } },  -- { folder, search depth }
  autosave = { enabled = true, delay = 1000 },
  notifications = { enabled = true, when = "unfocused" },
  nsoh = { command = { "nsoh" }, panel_style = "split", editor_access = "confirm" },
  debug = { native_backend = "codelldb" },     -- see debugging.md
}
```

## Autosave

On by default: modified files are saved after a pause and when you leave the buffer. Undo still works. Files changed
on disk by another program are not overwritten. Autosave does not format. Toggle with `<leader>ua`.

## Appearance

The theme is [Tokyo Night](https://github.com/folke/tokyonight.nvim), moon variant. `:NorthstarTheme` switches to `tokyonight-storm`, `-night` or `-day`. `:NorthstarTransparent` toggles transparency; `<leader>ss` toggles the starfield.

## Per-language settings and snippets

Edit `after/ftplugin/<filetype>.lua` and `snippets/<language>.json` (register new files in `snippets/package.json`).
