return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").install({
				"python",
				"c",
				"cpp",
				"rust",
				"lua",
				"toml",
				"json",
				"yaml",
				"bash",
				"javascript",
				"typescript",
				"tsx",
				"markdown",
				"markdown_inline",
				"diff",
				"gitcommit",
			})

			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
				callback = function(event)
					if not pcall(vim.treesitter.start, event.buf) then
						return
					end
					-- Keep the built-in indent when the language has no indent query.
					local lang = vim.treesitter.language.get_lang(vim.bo[event.buf].filetype)
					-- Markdown's query flattens typed indentation, so it is excluded.
					if lang and lang ~= "markdown" and vim.treesitter.query.get(lang, "indents") then
						vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
					end
				end,
			})
		end,
	},
}
