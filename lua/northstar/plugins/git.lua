return {
	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			on_attach = function(bufnr)
				local gs = require("gitsigns")
				local map = function(mode, lhs, rhs, desc)
					vim.keymap.set(mode, lhs, rhs, {
						buffer = bufnr,
						desc = desc,
					})
				end

				for lhs, direction in pairs({ ["]c"] = "next", ["[c"] = "prev" }) do
					map("n", lhs, function()
						if vim.wo.diff then
							vim.cmd.normal({ lhs, bang = true })
						else
							gs.nav_hunk(direction)
						end
					end, "Git hunk: " .. direction)
				end

				map("n", "<leader>gp", gs.preview_hunk, "Preview Git hunk")
				map("n", "<leader>gs", gs.stage_hunk, "Stage Git hunk")
				map("n", "<leader>gr", gs.reset_hunk, "Reset Git hunk")
				map("n", "<leader>gb", gs.toggle_current_line_blame, "Toggle line blame")
			end,
		},
	},
	{
		"dlyongemallo/diffview.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
		keys = {
			{ "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Diff working tree" },
			{ "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "History of this file" },
			{ "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "History of repository" },
			{ "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close diff view" },
		},
		opts = {},
	},
	{
		"NeogitOrg/neogit",
		cmd = "Neogit",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"dlyongemallo/diffview.nvim",
			"nvim-telescope/telescope.nvim",
		},
		keys = {
			{ "<leader>gg", "<cmd>Neogit<cr>", desc = "Open Neogit" },
			{ "<leader>gc", "<cmd>Neogit commit<cr>", desc = "Git commit" },
		},
		opts = {
			integrations = { diffview = true, telescope = true },
		},
	},
}
