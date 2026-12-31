# Profiles

Profiles compose Northstar capabilities. Profile selection controls both feature setup and the plugin specifications passed to lazy.nvim.

| Profile | Developer plugin set | Runner | NSOH | Markdown | Projects | Scientific |
|---|---:|---:|---:|---:|---:|---:|
| `core` | No | No | No | No | No | No |
| `developer` | Yes | Yes | Yes | Yes | Yes | No |
| `scientific` | Yes | Yes | Yes | Yes | Yes | Yes |
| `ai_engineering` | Yes | Yes | Yes | Yes | Yes | Yes |

`scientific` and `ai_engineering` extend `developer`. The AI engineering profile enables NSOH explicitly as part of its feature contract.

The core profile retains the Northstar identity, theme, dashboard and Starfall visual layer, but does not register the developer plugin groups.

Feature overrides are applied after profile inheritance:

```lua
require("northstar").setup({
  profile = "core",
  features = { runner = true, projects = false },
})
```

## Feature ownership

- `developer`: completion, LSP, formatting, debugging, Git, navigation and productivity plugin groups.
- `runner`: ToggleTerm and the save-and-run command.
- `nsoh`: NSOH client, RPC commands and patch workflow.
- `markdown`: Vellum and Markdown preview command.
- `projects`: ProjectHub and the Northstar project command.
- `scientific`: detection and reporting of installed scientific runtimes.
- `themes`: Moonlight theme and transparency controls.
