local has = function(name) return vim.fn.executable(name) == 1 end

local mason_tools = {
	"clang-format",
	"stylua",
}
-- nvim-treesitter's main branch compiles parsers with the tree-sitter CLI.
if not has("tree-sitter") then
	table.insert(mason_tools, "tree-sitter-cli")
end

local function mason_tools_info()
	local mr = require("mason-registry")
	local lines = { "Mason tool installer", "Expected tools:" }
	for _, name in ipairs(mason_tools) do
		local status = "unknown"
		local ok, installed = pcall(function()
			return mr.get_package(name):is_installed()
		end)
		if ok then
			status = installed and "installed" or "not installed"
		end
		table.insert(lines, string.format("  %s: %s", name, status))
	end
	vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Mason Tools" })
end

local function mason_tools_clean_sync()
	local installer = require("mason-tool-installer")
	local mr = require("mason-registry")
	local expected = {}
	for _, name in ipairs(mason_tools) do
		expected[name] = true
	end

	installer.clean()
	local complete = vim.wait(30000, function()
		for _, name in ipairs(mr.get_all_package_names()) do
			if mr.is_installed(name) and not expected[name] then
				return false
			end
		end
		return true
	end, 100)
	if not complete then
		vim.notify("MasonToolsCleanSync timed out while uninstalling extra tools.", vim.log.levels.ERROR, {
			title = "Mason Tools",
		})
		return
	end
	vim.notify("Mason tool clean completed.", vim.log.levels.INFO, { title = "Mason Tools" })
end

return {
	{
		"neovim/nvim-lspconfig",
		lazy = false,
		dependencies = {
			{ "mason-org/mason.nvim", opts = {} },
			"mason-org/mason-lspconfig.nvim",
			{
				"WhoIsSethDaniel/mason-tool-installer.nvim",
				dependencies = { "mason-org/mason.nvim" },
				opts = {
					ensure_installed = mason_tools,
					run_on_start = true,
				},
			},
			"saghen/blink.cmp",
		},
		config = function()
			local capabilities = require("blink.cmp").get_lsp_capabilities()

			-- Apply Blink's completion capabilities to every LSP server.
			vim.lsp.config("*", {
				capabilities = capabilities,
			})

			-- Neovim's Lua runtime and plugin modules.
			vim.lsp.config("lua_ls", {
				settings = {
					Lua = {
						runtime = {
							version = "LuaJIT",
						},
						diagnostics = {
							globals = { "vim" },
						},
						workspace = {
							checkThirdParty = false,
							library = {
								vim.env.VIMRUNTIME,
								"${3rd}/luv/library",
							},
						},
						telemetry = {
							enable = false,
						},
					},
				},
			})

			-- basedpyright's default is very strict; match Pyright's usual level.
			vim.lsp.config("basedpyright", {
				settings = { basedpyright = { analysis = { typeCheckingMode = "standard" } } },
			})

			-- Background indexing and richer completion for C/C++ projects.
			-- clangd still needs compile_commands.json (or equivalent include flags)
			-- to resolve project-specific headers correctly.
			vim.lsp.config("clangd", {
				cmd = {
					"clangd",
					"--background-index",
					"--clang-tidy",
					"--completion-style=detailed",
				},
			})

			local servers = require("northstar.core.servers").list()

			-- Set up Mason-LSPconfig after the local LSP configuration is defined.
			-- We explicitly enable the servers below rather than relying on the
			-- automatic-enable side effect.
			-- On a first start the Mason registry is not downloaded yet, and server
			-- names cannot be resolved until it is.
			require("mason-registry").refresh(vim.schedule_wrap(function()
				require("mason-lspconfig").setup({
					ensure_installed = #vim.api.nvim_list_uis() > 0 and servers or {},
					automatic_enable = false,
				})
			end))

			vim.lsp.enable(servers)

			vim.api.nvim_create_user_command("MasonToolsInfo", mason_tools_info, {
				desc = "Show Mason tool installer expected tools and installed status",
			})
			vim.api.nvim_create_user_command("MasonToolsCleanSync", mason_tools_clean_sync, {
				desc = "Block until Mason tool clean removes extra installed tools",
			})
		end,
	},
}
