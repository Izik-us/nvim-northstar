local onedrive_desktop = vim.env.ONEDRIVE and vim.fs.joinpath(vim.env.ONEDRIVE, "Desktop") or vim.fn.expand("~/OneDrive/Desktop")

return {
	{
		"nvim-neo-tree/neo-tree.nvim",
		branch = "v3.x",
		cmd = { "Neotree" },
		keys = {
			{ "<leader>e", "<cmd>Neotree toggle<cr>", desc = "Toggle file explorer" },
		},
		dependencies = {
			"nvim-lua/plenary.nvim",
			"MunifTanjim/nui.nvim",
			"nvim-tree/nvim-web-devicons",
		},
		opts = {
			close_if_last_window = true,
			filesystem = {
				follow_current_file = { enabled = true },
				use_libuv_file_watcher = true,
			},
		},
		config = function(_, opts)
			require("neo-tree").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
	},
	{
		"nvim-telescope/telescope.nvim",
		cmd = "Telescope",
		dependencies = { "nvim-lua/plenary.nvim" },
		keys = {
			{ "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files" },
			{ "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Search text in project" },
			{ "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Find buffers" },
			{ "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Search help" },
		},
		opts = {},
		config = function(_, opts)
			require("telescope").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
	},
	{
		"emrearmagan/atlas.nvim",
		cmd = "Atlas",
		dependencies = {
			"nvim-tree/nvim-web-devicons",
			"esmuellert/codediff.nvim",
			"folke/snacks.nvim",
			"ibhagwan/fzf-lua",
		},
		opts = {
			ui = {
				picker = "auto",
			},
		},
	},
	{
		"phantumblade/projecthub.nvim",
		cmd = {
			"ProjectHub",
			"PH",
			"ProjectHubLang",
			"PHLang",
			"PHl",
			"ProjectHubSound",
			"PHSound",
			"ProjectHubStars",
			"PHStars",
			"PHStarsDemo",
			"PHStarsCheck",
			"PHStarsRehearse",
			"ProjectHubNotify",
			"PHNotify",
		},
		dependencies = {
			"nvim-neo-tree/neo-tree.nvim",
			"MeanderingProgrammer/render-markdown.nvim",
			"folke/snacks.nvim",
			"echasnovski/mini.icons",
		},
		opts = {
			language = "en",
			git = {
				command = vim.fn.exepath("git") ~= "" and vim.fn.exepath("git") or nil,
			},
			roots = vim.fn.isdirectory(onedrive_desktop) == 1 and {
				{ onedrive_desktop, 1 },
			} or {},
			extra = {
				vim.fn.expand("~/.config/nvim"),
				onedrive_desktop,
			},
			sound = {
				enabled = true,
				volume = 0.5,
			},
		},
		config = function(_, opts)
			require("projecthub").setup(opts)
			require("northstar.core.transparency").apply_plugin_highlights()
		end,
	},
	{
		"ivantokar/xmap.nvim",
		cmd = {
			"XmapToggle",
			"XmapOpen",
			"XmapClose",
			"XmapRefresh",
			"XmapFocus",
			"XmapDiagnose",
			"XmapSymbols",
		},
		keys = {
			{ "<leader>mm", "<cmd>XmapToggle<cr>", desc = "Toggle Xmap minimap" },
			{ "<leader>mf", "<cmd>XmapFocus<cr>", desc = "Focus Xmap minimap" },
			{ "<leader>ms", "<cmd>XmapSymbols<cr>", desc = "Xmap symbol filter" },
		},
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
		},
		opts = {
			width = 40,
			side = "right",
			auto_open = false,
			treesitter = {
				enable = true,
				highlight_scopes = true,
			},
		},
	},
}
