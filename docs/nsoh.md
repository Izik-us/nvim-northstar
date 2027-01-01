# NSOH agent

[NSOH](https://github.com/Izik-us/nsoh-harness) is a separate coding-agent CLI. Northstar talks to it over JSON-RPC.
Install it, put `nsoh` on `PATH` (or set `nsoh.command`) and configure a model as its own documentation describes.

Start with `<leader>aS` or `:NsohStart`, ask with `<leader>ai`, review with `<leader>ap`, apply with `<leader>aa`.
All keys are in [keymaps](keymaps.md). Disable with `features = { nsoh = false }`.

![NSOH tools](images/25-nsoh-tools.png)

## What the agent may do in your editor

`nsoh.editor_access` covers requests to run Ex commands, Lua or shell commands, or to overwrite a buffer:
`"confirm"` (default) asks each time, `"deny"` blocks, `"allow"` trusts the model completely.
Code the model reads can try to steer it, so keep `"confirm"` for untrusted repositories.

## Symbols and languages

Harness behaviour, observed in one test of about 25 files (commit `f9609a0` plus local changes):

- `list_symbols`, `language_symbols` and `read_symbol` are agent tools that cover languages beyond Python.
  Many languages need grammars first: `nsoh-ts-install <language>`.
- Find (`<leader>af`) returns only Python results unless the harness has the `find-non-python` patch.
- Reach and impact (`<leader>ae`, `<leader>aw`) should be treated as Python features.
