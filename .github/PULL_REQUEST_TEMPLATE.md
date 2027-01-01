## Summary

Describe the behavior or documentation change.

## Motivation

Why is this change needed?

## Validation

- [ ] `nvim --headless -u NONE -l tests/run.lua`
- [ ] `nvim --headless -u NONE -l scripts/validate.lua`
- [ ] `nvim --headless "+luafile tests/debug/e2e.lua"` (when debugger behavior changed)
- [ ] `./tests/debug/persistence.sh` (when breakpoint persistence changed)
- [ ] StyLua formatting applied

## Compatibility

- Profiles/features affected:
- Platforms tested:
- Plugin lockfile changes:
- Breaking changes:

## Screenshots or recordings

Add screenshots for UI, dashboard, theme or workflow changes.
