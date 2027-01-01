#!/usr/bin/env sh
# Install Northstar into ${XDG_CONFIG_HOME:-~/.config}/nvim, backing up what is there.
# Run from a clone: ./scripts/install.sh
set -eu
src=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
dest="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

command -v git >/dev/null || { echo "git is required" >&2; exit 1; }
command -v nvim >/dev/null || { echo "Neovim 0.13+ is required" >&2; exit 1; }
nvim --headless -u NONE -c 'lua os.exit(vim.fn.has("nvim-0.13") == 1 and 0 or 1)' -c 'q' \
  || { echo "Neovim 0.13 or newer is required" >&2; exit 1; }

if [ "$src" != "$dest" ]; then
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    echo "Existing configuration moved to $backup"
  fi
  mkdir -p "$(dirname "$dest")"
  cp -R "$src" "$dest"
fi
nvim --headless "+Lazy! restore" +qa
echo "Done. Start nvim, then run :checkhealth northstar.core"
