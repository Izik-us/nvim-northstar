return {
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			preset = "modern",
			spec = {
				{ "<leader>c", group = "Code" },
				{ "<leader>d", group = "Debug" },
				{ "<leader>f", group = "Find" },
				{ "<leader>g", group = "Git" },
				{ "<leader>a", group = "NSOH" },
				{ "<leader>b", group = "Buffers" },
			},
		},
		config = function(_, opts)
			require("which-key").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
		keys = {
			{
				"<leader>?",
				function()
					require("which-key").show({ global = false })
				end,
				desc = "Buffer-local keymaps",
			},
		},
	},
	{
		"FrancescoDerme/tuna.nvim",
		cmd = "Tuna",
		keys = { { "<leader>Cm", desc = "Tuna menu" } },
		dependencies = {
			"akinsho/toggleterm.nvim",
			"nvim-lualine/lualine.nvim",
			"folke/which-key.nvim",
		},
		opts = {
			keymaps = {
				preset = "<leader>C",
			},
		},
		config = function(_, opts)
			require("tuna").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
	},
}
