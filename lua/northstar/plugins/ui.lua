local function setup_lualine(theme)
	local transparent_theme = {
		normal = {
			a = { fg = "#c4a7e7", bg = "NONE" },
			b = { fg = "#e2e8f0", bg = "NONE" },
			c = { fg = "#94a3b8", bg = "NONE" },
		},
		insert = {
			a = { fg = "#67e8f9", bg = "NONE" },
			b = { fg = "#e2e8f0", bg = "NONE" },
			c = { fg = "#94a3b8", bg = "NONE" },
		},
		visual = {
			a = { fg = "#ffd700", bg = "NONE" },
			b = { fg = "#e2e8f0", bg = "NONE" },
			c = { fg = "#94a3b8", bg = "NONE" },
		},
		replace = {
			a = { fg = "#ff6b6b", bg = "NONE" },
			b = { fg = "#e2e8f0", bg = "NONE" },
			c = { fg = "#94a3b8", bg = "NONE" },
		},
		command = {
			a = { fg = "#a3e635", bg = "NONE" },
			b = { fg = "#e2e8f0", bg = "NONE" },
			c = { fg = "#94a3b8", bg = "NONE" },
		},
		inactive = {
			a = { fg = "#94a3b8", bg = "NONE" },
			b = { fg = "#94a3b8", bg = "NONE" },
			c = { fg = "#94a3b8", bg = "NONE" },
	 },
	}
	require("lualine").setup({
		options = { theme = transparent_theme, globalstatus = true, section_separators = "", component_separators = "|" },
	})
end

local state = require("northstar.state")
local config = state.config or require("northstar.defaults")
local ui = config.ui or {}

return {
	{
		"shaunsingh/moonlight.nvim",
		name = "moonlight",
		lazy = false,
		priority = 1000,
		init = function()
			vim.g.moonlight_italic_comments = true
			vim.g.moonlight_italic_keywords = true
			vim.g.moonlight_italic_functions = false
			vim.g.moonlight_italic_variables = false
			vim.g.moonlight_contrast = true
			vim.g.moonlight_borders = false
			vim.g.moonlight_disable_background = ui.transparent ~= false
		end,
		config = function()
			vim.cmd.colorscheme(ui.theme or "moonlight")
		end,
	},
	{
		"nvim-lualine/lualine.nvim",
		dependencies = {
			"nvim-tree/nvim-web-devicons",
			"shaunsingh/moonlight.nvim",
		},
		config = function()
			setup_lualine(ui.theme or "moonlight")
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
