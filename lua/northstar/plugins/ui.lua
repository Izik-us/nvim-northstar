-- Statusline colours come from the active Tokyo Night palette, without a
-- background so transparent terminals stay transparent.
local function lualine_theme()
	local style = require("northstar.features.themes").style()
	local c = require("tokyonight.colors").setup({ style = style })
	local theme = {}
	for mode, accent in pairs({
		normal = c.blue, insert = c.green, visual = c.magenta, replace = c.red,
		command = c.yellow, terminal = c.teal, inactive = c.comment,
	}) do
		theme[mode] = {
			a = { fg = accent, bg = "NONE", gui = "bold" },
			b = { fg = c.fg_dark, bg = "NONE" },
			c = { fg = c.comment, bg = "NONE" },
		}
	end
	return theme
end

local function root_dir()
	local cwd = vim.fn.getcwd()
	local root = vim.fs.root(0, { ".git", "package.json", "pyproject.toml", "go.mod", "Cargo.toml", "Makefile" }) or cwd
	local name = vim.fs.basename(root)
	if root == cwd then return nil end
	return "󱉭 " .. name
end

local function pretty_path()
	local path = vim.fn.expand("%:p")
	if path == "" then return "" end
	local cwd = vim.fn.getcwd()
	local root = vim.fs.root(0, { ".git", "package.json", "pyproject.toml", "go.mod", "Cargo.toml", "Makefile" }) or cwd
	local norm = path:gsub("\\", "/")
	local norm_cwd = cwd:gsub("\\", "/")
	local norm_root = root:gsub("\\", "/")
	if norm:sub(1, #norm_cwd) == norm_cwd then
		path = path:sub(#cwd + 2)
	elseif norm:sub(1, #norm_root) == norm_root then
		path = path:sub(#root + 2)
	end
	local parts = vim.split(path:gsub("\\", "/"), "/", { trimempty = true })
	if #parts > 3 then
		parts = { parts[1], "…", unpack(parts, #parts - 1, #parts) }
	end
	local value = table.concat(parts, "/")
	if vim.bo.modified then value = value .. " ●" end
	if vim.bo.readonly then value = "󰌾 " .. value end
	return value
end

local function setup_lualine()
	require("lualine").setup({
		options = {
			theme = lualine_theme(),
			globalstatus = true,
			disabled_filetypes = { statusline = { "dashboard", "alpha", "ministarter", "northstar-dashboard" } },
		},
		sections = {
			lualine_a = { "mode" },
			lualine_b = { "branch" },
			lualine_c = {
				{
					function() return root_dir() or "" end,
					cond = function() return root_dir() ~= nil end,
					color = { fg = "#bb9af7" },
				},
				{
					"diagnostics",
					symbols = { error = " ", warn = " ", info = " ", hint = " " },
			},
				{
					"filetype",
					icon_only = true,
					separator = "",
					padding = { left = 1, right = 0 },
				},
				{ pretty_path },
			},
			lualine_x = {
				{ function() return require("northstar.features.debug.ui").status() end },
				{
					function() return require("lazy.status").updates() end,
					cond = function() return require("lazy.status").has_updates() end,
					color = { fg = "#ff9e64" },
				},
				{
					"diff",
					symbols = { added = " ", modified = " ", removed = " " },
					source = function()
						local status = vim.b.gitsigns_status_dict
						if status then
							return { added = status.added, modified = status.changed, removed = status.removed }
						end
					end,
				},
			},
			lualine_y = {
				{ "progress", separator = " ", padding = { left = 1, right = 0 } },
				{ "location", padding = { left = 0, right = 1 } },
			},
			lualine_z = {
				function() return " " .. os.date("%R") end,
			},
		},
		extensions = { "neo-tree", "lazy", "fzf" },
	})
end

local state = require("northstar.state")
local config = state.config or require("northstar.defaults")
local ui = config.ui or {}

return {
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("northstar.features.themes").load(ui.theme, ui.transparent ~= false)
		end,
	},
	{
		"nvim-lualine/lualine.nvim",
		event = "VeryLazy",
		init = function()
			vim.g.lualine_laststatus = vim.o.laststatus
			if vim.fn.argc(-1) > 0 then
				vim.o.statusline = " "
			else
				vim.o.laststatus = 0
			end
		end,
		dependencies = {
			"nvim-tree/nvim-web-devicons",
			"folke/tokyonight.nvim",
		},
		config = function()
			vim.o.laststatus = vim.g.lualine_laststatus or 3
			vim.o.showmode = false
			setup_lualine()
		end,
	},
	{
		"akinsho/bufferline.nvim",
		version = "*",
		event = "VeryLazy",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = function()
			-- Close the buffer but keep the window, and never discard unsaved changes.
			local function close_buffer()
				local current = vim.api.nvim_get_current_buf()
				if vim.bo[current].modified then
					vim.notify("Save the file before closing it.", vim.log.levels.WARN)
					return
				end
				if #vim.fn.getbufinfo({ buflisted = 1 }) > 1 then
					vim.cmd("BufferLineCyclePrev")
				else
					vim.cmd("enew")
				end
				if vim.api.nvim_buf_is_valid(current) and current ~= vim.api.nvim_get_current_buf() then
					vim.cmd("bdelete " .. current)
				end
			end

			local keys = {
				{ "<S-h>", "<cmd>BufferLineCyclePrev<cr>", desc = "Previous buffer" },
				{ "<S-l>", "<cmd>BufferLineCycleNext<cr>", desc = "Next buffer" },
				{ "<leader>bd", close_buffer, desc = "Close buffer" },
				{ "<leader>bo", "<cmd>BufferLineCloseOthers<cr>", desc = "Close other buffers" },
				{ "<leader>bp", "<cmd>BufferLinePick<cr>", desc = "Pick buffer" },
			}

			for i = 1, 9 do
				table.insert(keys, {
					"<leader>" .. i,
					function()
						require("bufferline").go_to(i, true)
					end,
					desc = "Go to buffer " .. i,
				})
			end

			return keys
		end,
		opts = {
			options = {
				numbers = "ordinal",
				diagnostics = "nvim_lsp",
				close_command = "bdelete %d",
				right_mouse_command = "bdelete %d",
				offsets = {
					{
						filetype = "neo-tree",
						text = "File Explorer",
						highlight = "Directory",
						separator = true,
					},
				},
			},
		},
		config = function(_, opts)
			require("bufferline").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
	},
	{
		"RedEye-Developers/starfall.nvim",
		lazy = false,
		priority = 900,
		config = function()
			-- Keep Starfall's upstream exclusions, but do not exclude
			-- Northstar's distinct `northstar-dashboard` filetype.
			require("starfall").setup({
				density = 18,
				falling_stars = 2,
				shooting_stars = 1,
				fps = 10,
				-- Explicitly retain the useful upstream exclusions while allowing
				-- Northstar's own dashboard to remain an animation surface.
				ignore_filetypes = {
					"TelescopePrompt", "TelescopeResults", "NvimTree", "neo-tree",
					"lazy", "mason", "help", "alpha", "starter", "notify",
					"noice", "trouble", "qf", "fugitive",
				},
			})
			vim.keymap.set("n", "<leader>ss", "<cmd>StarfallToggle<cr>", {
				desc = "Toggle starfall",
			})
			-- Start once during startup; the dashboard is opened later in the
			-- same startup path and is eligible for the effect.
			vim.schedule(function()
				if vim.fn.exists(":StarfallStart") == 2 and not require("starfall.engine").is_active() then
					pcall(vim.cmd, "StarfallStart")
				end
			end)
		end,
	},
}
