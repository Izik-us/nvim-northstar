local state = require("northstar.state")
local options = vim.tbl_deep_extend("force", vim.deepcopy(require("northstar.defaults").debug),
  (state.config or {}).debug or {})
local keymaps = require("northstar.features.debug.keymaps")

-- Restoring saved breakpoints needs nvim-dap as soon as a file is opened.
local function has_saved_breakpoints()
  local dir = vim.fs.joinpath(vim.fn.stdpath("state"), "northstar", "breakpoints")
  return options.persist_breakpoints and vim.uv.fs_stat(dir) ~= nil
end

return {
  {
    "mfussenegger/nvim-dap",
    event = has_saved_breakpoints() and { "BufReadPre" } or nil,
    cmd = {
      "DapContinue", "DapToggleBreakpoint", "DapNew", "DapStepOver", "DapStepInto", "DapStepOut",
      "DapTerminate", "DapToggleRepl", "DapShowLog", "DapUiOpen", "DapUiClose", "DapUiToggle",
      "NorthstarDebugInfo",
    },
    keys = keymaps.lazy_keys(),
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
      { "jay-babu/mason-nvim-dap.nvim", dependencies = { "mason-org/mason.nvim" } },
    },
    config = function()
      local debugger = require("northstar.features.debug")
      debugger.setup()

      require("mason-nvim-dap").setup({
        ensure_installed = options.install_adapters and #vim.api.nvim_list_uis() > 0
          and debugger.adapters_to_install() or {},
        automatic_installation = false,
        -- No handlers: Northstar defines adapters itself, so nothing is duplicated.
      })

      for command, action in pairs({ DapUiOpen = "open", DapUiClose = "close", DapUiToggle = "toggle" }) do
        vim.api.nvim_create_user_command(command, function(args)
          local layout = args.args ~= "" and tonumber(args.args) or nil
          if args.args ~= "" and not layout then
            vim.notify("DAP UI layout must be a number.", vim.log.levels.ERROR)
            return
          end
          require("dapui")[action](layout and { layout = layout } or {})
        end, { nargs = "?", desc = command })
      end
      require("northstar.core.transparency").apply_plugin_highlights()
    end,
  },
}
