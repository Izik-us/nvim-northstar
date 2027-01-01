#!/usr/bin/env sh
# Breakpoints must survive restarts. Run from anywhere with Northstar installed.
set -eu
work=$(mktemp -d); cd "$work"; export XDG_STATE_HOME="$work/state"
printf 'a\nb\nc\nd\ne\n' > f.txt
nvim --headless f.txt "+lua require('lazy').load({plugins={'nvim-dap'}}); vim.wait(500); vim.api.nvim_win_set_cursor(0,{4,0}); require('dap').set_breakpoint('x'); require('northstar.features.debug.breakpoints').save()" +qa
check='+lua vim.wait(1500); local b=vim.api.nvim_get_current_buf(); local l=require("dap.breakpoints").get(b)[b]; assert(l and l[1].line==4 and l[1].condition=="x", "breakpoint not restored")'
# twice from the command line, then once through :edit
for run in 1 2; do out=$(nvim --headless f.txt "$check" +qa 2>&1); [ -z "$out" ] || { echo "$out"; exit 1; }; done
out=$(nvim --headless "+edit f.txt" "$check" +qa 2>&1); [ -z "$out" ] || { echo "$out"; exit 1; }
rm -rf "$work"; echo "breakpoint persistence: ok"
