return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			local parsers = {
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
				"go",
				"gomod",
			}
			local function install()
				if vim.fn.executable("tree-sitter") == 1 then
					require("nvim-treesitter").install(parsers)
					return true
				end
			end
			if not install() then
				-- Mason installs the CLI in the background on first start.
				vim.api.nvim_create_autocmd("User", {
					pattern = "MasonToolsUpdateCompleted",
					once = true,
					callback = vim.schedule_wrap(install),
				})
			end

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
