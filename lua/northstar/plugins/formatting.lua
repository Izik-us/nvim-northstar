return {
	{
		"stevearc/conform.nvim",
		event = { "BufWritePre" },
		cmd = { "ConformInfo" },
		keys = {
			{
				"<leader>cf",
				function()
					require("conform").format({
						async = true,
						lsp_format = "fallback",
					})
				end,
				mode = "n",
				desc = "Format buffer",
			},
		},
		opts = {
			formatters_by_ft = {
				lua = { "stylua" },
				python = { "ruff_format" },
				c = { "clang_format" },
				cpp = { "clang_format" },
				rust = { "rustfmt", lsp_format = "fallback" },
			},
			-- Manual saves format; autosaves leave your text as you typed it.
			format_on_save = function(bufnr)
				if vim.b[bufnr].northstar_autosaving then
					return nil
				end
				return { timeout_ms = 1000, lsp_format = "fallback" }
			end,
			notify_on_error = true,
			log_level = vim.log.levels.ERROR,
		},
	},
}
