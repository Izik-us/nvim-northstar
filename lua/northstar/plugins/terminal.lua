return {
	{
		"akinsho/toggleterm.nvim",
		version = "*",
		opts = {
			direction = "float",
			float_opts = {
				border = "curved",
				width = function()
					return math.floor(vim.o.columns * 0.88)
				end,
				height = function()
					return math.floor(vim.o.lines * 0.82)
				end,
			},
			start_in_insert = true,
			persist_size = true,
			close_on_exit = true,
			persist_mode = false,
		},
		config = function(_, opts)
			require("toggleterm").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
	},
}
