local M = {}
function M.setup()
-- -----------------------------------------------------------------------------
-- Floating terminal keymaps
-- -----------------------------------------------------------------------------
-- ToggleTerm is only installed with the runner feature.
local has_terminal = ((require("northstar.state").config or {}).features or {}).runner == true
if has_terminal then
	vim.keymap.set("n", "<leader>t", "<cmd>ToggleTerm<cr>", {
		desc = "Toggle floating terminal",
	})
end
vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], {
	desc = "Exit terminal mode",
})
vim.keymap.set("t", "<C-q>", [[<C-\><C-n>]], {
	desc = "Exit terminal mode",
})

local floating_terminal_choices = {}

local function quote_terminal_arg(value, shell_name)
	value = tostring(value)
	if shell_name:match("powershell") or shell_name:match("pwsh") then
		return "'" .. value:gsub("'", "''") .. "'"
	end
	if shell_name:match("bash") or shell_name:match("git") then
		return "'" .. value:gsub("'", "'\"'\"'") .. "'"
	end
	return '"' .. value:gsub('"', '\\"') .. '"'
end

local function terminal_command(executable, args)
	if not executable or executable == "" then
		return nil
	end
	local shell_name = (vim.o.shell or ""):lower()
	local is_powershell = shell_name:match("powershell") ~= nil or shell_name:match("pwsh") ~= nil
	local is_bash = shell_name:match("bash") ~= nil or shell_name:match("git") ~= nil
	if is_bash then
		executable = vim.fs.normalize(executable):gsub("\\", "/")
	end
	local parts = { quote_terminal_arg(executable, shell_name) }
	if is_powershell then
		table.insert(parts, 1, "&")
	end
	for _, arg in ipairs(args or {}) do
		table.insert(parts, quote_terminal_arg(arg, shell_name))
	end
	return table.concat(parts, " ")
end

local function floating_terminal_switch()
	local cwd = vim.fn.getcwd()
	local choices = {
		{ label = "Current shell", count = 1, command = nil },
	}
	local nsoh = vim.fn.exepath("nsoh")
	if nsoh ~= "" then
		table.insert(choices, {
			label = "NSOH CLI",
			count = 2,
			command = terminal_command(nsoh, { "--repo", cwd }),
		})
	elseif vim.fn.executable("python") == 1 then
		table.insert(choices, {
			label = "NSOH CLI",
			count = 2,
			command = terminal_command("python", { "-m", "nsoh", "--repo", cwd }),
		})
	end
	local programs = {
		{ label = "PowerShell", executable = "pwsh", count = 3 },
		{ label = "Windows PowerShell", executable = "powershell", count = 4 },
		{ label = "Command Prompt", executable = "cmd", count = 5 },
		{ label = "Git Bash", executable = "bash", count = 6 },
		{ label = "WSL", executable = "wsl", count = 7 },
	}
	for _, program in ipairs(programs) do
		local executable = vim.fn.exepath(program.executable)
		if executable ~= "" then
			table.insert(choices, {
				label = program.label,
				count = program.count,
				command = terminal_command(executable, {}),
			})
		end
	end

	vim.ui.select(choices, {
		prompt = "Floating terminal",
		format_item = function(choice)
			return choice.label
		end,
	}, function(choice)
		if not choice then
			return
		end
		local toggleterm = require("toggleterm")
		if floating_terminal_choices[choice.count] == choice.label then
			toggleterm.toggle(choice.count)
			return
		end
		if choice.count == 1 and choice.command == nil then
			toggleterm.toggle(1)
			floating_terminal_choices[1] = choice.label
			return
		end
		toggleterm.exec(choice.command, choice.count, nil, nil, "float")
		floating_terminal_choices[choice.count] = choice.label
	end)
end

if has_terminal then
	vim.keymap.set("n", "<leader>T", floating_terminal_switch, {
		desc = "Switch floating terminal / CLI",
	})
	vim.api.nvim_create_user_command("FloatingTerminalSwitch", floating_terminal_switch, {
		desc = "Switch between floating shells and installed CLIs",
	})
end

vim.api.nvim_create_user_command("NsohCli", function(args)
	if not has_terminal then
		vim.notify("NsohCli needs the runner feature (ToggleTerm).", vim.log.levels.WARN)
		return
	end
	local root = vim.fn.getcwd()
	local command = "nsoh --repo " .. vim.fn.shellescape(root)
	if args.args ~= "" then
		command = command .. " " .. args.args
	else
		command = command .. " --help"
	end
	require("toggleterm").exec(command)
end, {
	nargs = "*",
	complete = function()
		return {
			"init",
			"index",
			"map",
			"find",
			"reach",
			"dead",
			"impact",
			"spec-diff",
			"summarize",
			"doctor",
			"baseline",
			"chat",
			"runs",
			"apply-run",
			"demo",
			"learn",
			"rpc",
			"mcp",
			"clean",
			"models",
			"web-check",
			"run",
			"gate",
		}
	end,
	desc = "Run any NSOH CLI command in ToggleTerm",
})

vim.api.nvim_create_user_command("NsohRpc", function(args)
	local method, params = args.args:match("^%s*(%S+)%s*(.-)%s*$")
	if not method or method == "" then
		vim.notify("Usage: NsohRpc <method> [JSON params]", vim.log.levels.ERROR)
		return
	end
	local decoded = {}
	if params ~= "" then
		local ok, value = pcall(vim.json.decode, params)
		if not ok or type(value) ~= "table" then
			vim.notify("NsohRpc params must be a JSON object", vim.log.levels.ERROR)
			return
		end
		decoded = value
	end
	local nsoh = require("northstar.features.ai.nsoh.client")
	nsoh.rpc(method, decoded, function(result, err)
		if err then
			vim.notify("NSOH RPC error: " .. err, vim.log.levels.ERROR)
			return
		end
		vim.notify(vim.inspect(result), vim.log.levels.INFO, { title = "NSOH RPC" })
	end)
end, {
	nargs = "*",
	desc = "Call any NSOH RPC method with JSON params",
})

vim.api.nvim_create_user_command("NsohConfig", function()
	local path = vim.fn.getcwd() .. "/.nsoh/config.json"
	if vim.fn.filereadable(path) ~= 1 then
		vim.notify("No repository NSOH config at " .. path, vim.log.levels.WARN)
		return
	end
	vim.cmd.edit(vim.fn.fnameescape(path))
end, { desc = "Open repository NSOH config JSON" })

vim.api.nvim_create_user_command("NsohUserConfig", function()
	local base = vim.env.XDG_CONFIG_HOME
	if not base or base == "" then
		base = vim.env.APPDATA
	end
	if not base or base == "" then
		base = vim.fn.expand("~/.config")
	end
	local path = base .. "/nsoh"
	vim.fn.mkdir(path, "p")
	vim.cmd.edit(vim.fn.fnameescape(path))
end, { desc = "Open per-user NSOH config directory" })

  vim.api.nvim_create_autocmd("FileType", {
    pattern = "toggleterm",
    callback = function(event)
      vim.keymap.set("t", "<CR>", function()
        local toggle_number = vim.b[event.buf].toggle_number
        if toggle_number ~= 2 or floating_terminal_choices[2] ~= "NSOH CLI" then
          vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<CR>", true, false, true), "n", false)
          return
        end
        local line = vim.api.nvim_get_current_line()
        if line:match("/diff%s*$") or line:match("/diff%s+%S") then
          local id = line:match("/diff%s+(%S+)")
          local job = vim.b[event.buf].terminal_job_id
          if job then vim.fn.chansend(job, "\x15") end
          require("northstar.features.ai.nsoh.client").diffview(id)
          return
        end
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<CR>", true, false, true), "n", false)
      end, { buffer = event.buf, silent = true, desc = "NSOH /diff to panel + Diffview" })
    end,
  })
  vim.api.nvim_create_user_command("NorthstarHealth", function()
    if #vim.api.nvim_get_runtime_file("lua/northstar/core/health.lua", false) == 0 then
      vim.notify("Northstar has no health check to run.", vim.log.levels.WARN)
      return
    end
    vim.cmd("checkhealth northstar.core")
  end, { desc = "Run Northstar health checks" })
  vim.api.nvim_create_user_command("NorthstarProfile", function() vim.notify("Active profile: " .. tostring(require("northstar.state").config.profile)) end, { desc = "Show active Northstar profile" })
  vim.api.nvim_create_user_command("NorthstarFeatures", function() vim.notify(vim.inspect(require("northstar.state").config.features)) end, { desc = "Show Northstar feature flags" })
  vim.api.nvim_create_user_command("NorthstarReload", function() vim.notify("Restart Neovim to reload all Northstar modules safely.") end, { desc = "Show reload guidance" })

  local lsp_servers = { "lua_ls", "ruff", "clangd", "rust_analyzer" }

  vim.api.nvim_create_user_command("LspInfo", function()
    local clients = vim.lsp.get_clients({ bufnr = 0 })
    local lines = { "LSP clients for current buffer:" }
    if #clients == 0 then
      table.insert(lines, "  No active LSP clients.")
    else
      for _, client in ipairs(clients) do
        table.insert(lines, string.format("  %s (id %d)", client.name, client.id))
      end
    end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "LSP Info" })
  end, { desc = "Show active LSP clients for the current buffer" })

  vim.api.nvim_create_user_command("LspStart", function(args)
    if args.args == "" then
      vim.lsp.enable(lsp_servers)
      vim.notify("Enabled Northstar LSP servers.", vim.log.levels.INFO, { title = "LSP" })
      return
    end
    vim.lsp.enable(args.args)
    vim.notify("Enabled LSP server: " .. args.args, vim.log.levels.INFO, { title = "LSP" })
  end, {
    nargs = "?",
    complete = function()
      return lsp_servers
    end,
    desc = "Start a configured LSP server or all Northstar servers",
  })

  vim.api.nvim_create_user_command("LspStop", function(args)
    local clients = args.args == ""
      and vim.lsp.get_clients({ bufnr = 0 })
      or vim.lsp.get_clients({ name = args.args })
    if #clients == 0 then
      vim.notify("No matching LSP clients.", vim.log.levels.WARN, { title = "LSP" })
      return
    end
    for _, client in ipairs(clients) do
      client:stop()
    end
    vim.notify("Stopped " .. #clients .. " LSP client(s).", vim.log.levels.INFO, { title = "LSP" })
  end, {
    nargs = "?",
    complete = function()
      return lsp_servers
    end,
    desc = "Stop current-buffer LSP clients or a named server",
  })

  vim.api.nvim_create_user_command("LspRestart", function(args)
    local clients = args.args == ""
      and vim.lsp.get_clients({ bufnr = 0 })
      or vim.lsp.get_clients({ name = args.args })
    if #clients == 0 then
      vim.notify("No matching LSP clients.", vim.log.levels.WARN, { title = "LSP" })
      return
    end
    local names = {}
    for _, client in ipairs(clients) do
      names[client.name] = true
      client:stop()
    end
    for name in pairs(names) do
      vim.lsp.enable(name, false)
      vim.lsp.enable(name, true)
    end
    vim.notify("Restarted " .. #clients .. " LSP client(s).", vim.log.levels.INFO, { title = "LSP" })
  end, {
    nargs = "?",
    complete = function()
      return lsp_servers
    end,
    desc = "Restart current-buffer LSP clients or a named server",
  })

end
return M
