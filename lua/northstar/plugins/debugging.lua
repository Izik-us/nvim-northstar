return {
	{
		"mfussenegger/nvim-dap",
		cmd = { "DapUiOpen", "DapUiClose", "DapUiToggle" },
		-- Without these the debug keys would not exist until a DapUi command ran.
		keys = {
			{ "<leader>db", desc = "Toggle breakpoint" },
			{ "<leader>dB", desc = "Conditional breakpoint" },
			{ "<leader>dc", desc = "Start / continue debugging" },
			{ "<leader>do", desc = "Step over" },
			{ "<leader>di", desc = "Step into" },
			{ "<leader>dO", desc = "Step out" },
			{ "<leader>dt", desc = "Terminate debugging" },
			{ "<leader>du", desc = "Toggle debug UI" },
		},
		dependencies = {
			"rcarriga/nvim-dap-ui",
			"nvim-neotest/nvim-nio",
			{
				"jay-babu/mason-nvim-dap.nvim",
				dependencies = { "mason-org/mason.nvim" },
			},
		},
		config = function()
			local dap = require("dap")
			local dapui = require("dapui")

			dapui.setup()
			require("northstar.core.transparency").apply_plugin_highlights()

			-- Install and configure the Mason-provided debug adapters.
			-- "python" maps to debugpy; "codelldb" provides LLDB debugging.
			require("mason-nvim-dap").setup({
				ensure_installed = { "python", "codelldb" },
				handlers = {},
			})

			dap.listeners.after.event_initialized["dapui_config"] = function()
				dapui.open()
			end

			dap.listeners.before.event_terminated["dapui_config"] = function()
				dapui.close()
			end

			dap.listeners.before.event_exited["dapui_config"] = function()
				dapui.close()
			end

			local function layout_arg(args)
				if args.args == "" then
					return nil
				end
				local layout = tonumber(args.args)
				if not layout then
					vim.notify("DAP UI layout must be a number.", vim.log.levels.ERROR, { title = "DAP UI" })
					return false
				end
				return layout
			end

			local function dapui_command(action)
				return function(args)
					local layout = layout_arg(args)
					if layout == false then
						return
					end
					dapui[action](layout and { layout = layout } or {})
				end
			end

			vim.api.nvim_create_user_command("DapUiOpen", dapui_command("open"), {
				nargs = "?",
				force = true,
				desc = "Open DAP UI layouts",
			})
			vim.api.nvim_create_user_command("DapUiClose", dapui_command("close"), {
				nargs = "?",
				force = true,
				desc = "Close DAP UI layouts",
			})
			vim.api.nvim_create_user_command("DapUiToggle", dapui_command("toggle"), {
				nargs = "?",
				force = true,
				desc = "Toggle DAP UI layouts",
			})

			-- Debug keymaps
			vim.keymap.set("n", "<leader>db", dap.toggle_breakpoint, {
				desc = "Toggle breakpoint",
			})
			vim.keymap.set("n", "<leader>dB", function()
				dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
			end, { desc = "Conditional breakpoint" })
			vim.keymap.set("n", "<leader>dc", dap.continue, {
				desc = "Start / continue debugging",
			})
			vim.keymap.set("n", "<leader>do", dap.step_over, {
				desc = "Step over",
			})
			vim.keymap.set("n", "<leader>di", dap.step_into, {
				desc = "Step into",
			})
			vim.keymap.set("n", "<leader>dO", dap.step_out, {
				desc = "Step out",
			})
			vim.keymap.set("n", "<leader>dt", dap.terminate, {
				desc = "Terminate debugging",
			})
			vim.keymap.set("n", "<leader>du", dapui.toggle, {
				desc = "Toggle debug UI",
			})
		end,
	},
}
