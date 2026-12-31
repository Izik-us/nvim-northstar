# Configuration

Northstar configuration is resolved in this order (later entries win):

1. Distribution defaults in `lua/northstar/defaults.lua`.
2. The selected profile in `lua/northstar/profiles/`.
3. Persistent user overrides in `stdpath("config")/northstar.user.lua`.
4. The table passed to `require("northstar").setup({...})`.

The user file is Lua and must return a table. It is not overwritten by Northstar.

## Persistent user configuration

Create `northstar.user.lua` beside your `init.lua`:

```lua
return {
  profile = "developer",
  features = {
    nsoh = true,
    runner = true,
    markdown = true,
    scientific = false,
    projects = true,
  },
  ui = {
    theme = "moonlight",
    transparent = true,
  },
  nsoh = {
    command = { "nsoh" },
    panel_style = "float",
  },
}
```

You can locate the file from Neovim with:

```vim
:lua print(require("northstar.config").user_config_path())
```

## Feature overrides

Feature overrides are merged after the profile. For example, a minimal core profile can selectively enable the runner:

```lua
require("northstar").setup({
  profile = "core",
  features = { runner = true },
})
```

Explicit setup arguments override the persistent user file. Restart Neovim after changing the configuration.

## Supported UI settings

`ui.theme` currently supports `moonlight`. `ui.transparent` must be a boolean.

## Autosave

Modified files are saved one second after you stop editing and when you leave the buffer or window. `u` still undoes, and the undone text is saved too. Files changed on disk by another program are never overwritten. Autosave does not run the formatter; `:w` on a changed buffer or `<leader>cf` does.

Toggle it with `<leader>ua` or `:NorthstarAutosave`. To change the default, add this to `northstar.user.lua`:

```lua
return { autosave = { enabled = false, delay = 2000 } }
```
