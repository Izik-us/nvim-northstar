-- Small editor behaviours every file type benefits from.
local M = {}

function M.setup()
  local group = vim.api.nvim_create_augroup("NorthstarCore", { clear = true })
  local function on(events, opts)
    opts.group = group
    vim.api.nvim_create_autocmd(events, opts)
  end

  -- Some themes make the hover target unreadable; draw it like a selection.
  local function readable_hover() vim.api.nvim_set_hl(0, "LspReferenceTarget", { link = "Visual" }) end
  on("ColorScheme", { callback = vim.schedule_wrap(readable_hover) })
  on("VimEnter", { callback = vim.schedule_wrap(readable_hover) })

  on("TextYankPost", { desc = "Highlight yanked text", callback = function() vim.hl.on_yank() end })

  on("BufReadPost", {
    desc = "Return to the last cursor position",
    callback = function(event)
      if vim.bo[event.buf].filetype:match("^git") then return end
      local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
      if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(event.buf) then
        pcall(vim.api.nvim_win_set_cursor, 0, mark)
      end
    end,
  })

  on({ "FocusGained", "TermClose", "TermLeave" }, {
    desc = "Reload files changed outside Neovim",
    callback = function()
      if vim.fn.getcmdwintype() == "" then vim.cmd("silent! checktime") end
    end,
  })

  on("VimResized", { desc = "Keep splits even", command = "tabdo wincmd =" })

  on("BufWritePre", {
    desc = "Create missing parent directories",
    callback = function(event)
      if event.match:match("^%w%w+:[\\/][\\/]") then return end
      vim.fn.mkdir(vim.fn.fnamemodify(event.match, ":p:h"), "p")
    end,
  })

  on("FileType", {
    desc = "Close helper windows with q",
    pattern = { "help", "qf", "checkhealth", "man", "dap-float" },
    callback = function(event)
      vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true, desc = "Close window" })
    end,
  })
end

return M
