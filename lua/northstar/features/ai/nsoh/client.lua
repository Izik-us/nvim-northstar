-- NSOH Neovim client. Thin, cross-platform JSON-lines RPC client for `nsoh rpc`.
-- Requires Neovim 0.10+; designed for the NSOH 0.4+ JSON-lines RPC contract.
local M = {}

local defaults = {
	command = { "nsoh" }, -- also accepts { "python", "-m", "nsoh" }
	repo = nil, -- nil = discover the nearest .git root, then cwd
	model = nil, -- nil = use the repository's .nsoh/config.json default
	num_ctx = nil,
	keymaps = true,
	selection_limit = 1500, -- RPC currently truncates editor selections to 1500 chars
	require_saved_buffer = true,
	panel_width = 0.86,
	panel_height = 0.78,
	panel_style = "split", -- "split" or "float"
	float_width = 0.8,
	float_height = 0.75,
	tui_command = nil,
}

local config = vim.deepcopy(defaults)
local state = {
	job = nil,
	root = nil,
	next_id = 1,
	pending = {},
	stdout_partial = "",
	stderr_partial = "",
	panel_buf = nil,
	panel_win = nil,
	busy = false,
	restart_requested = false,
	last_metrics = nil,
	terminal_buf = nil,
	terminal_win = nil,
	preview_dirs = {},
	queued = {},
	stopping = {},
}

local function notify(message, level)
	vim.notify("NSOH: " .. tostring(message), level or vim.log.levels.INFO, { title = "NSOH" })
end

local function valid_buf(buf)
	return buf and vim.api.nvim_buf_is_valid(buf)
end

local function valid_win(win)
	return win and vim.api.nvim_win_is_valid(win)
end

local function current_root(buf)
	if config.repo and config.repo ~= "" then
		return vim.fn.fnamemodify(config.repo, ":p")
	end
	local source = buf or vim.api.nvim_get_current_buf()
	if vim.api.nvim_buf_is_valid(source) and vim.bo[source].buftype ~= "" and state.root then
		return state.root
	end
	-- Prefer the actual NSOH/Git repository root over a nested package manifest.
	-- Monorepos often contain several pyproject.toml or Cargo.toml files.
	local root = vim.fs.root(source, ".nsoh") or vim.fs.root(source, ".git")
	if not root then
		root = vim.fs.root(source, { "pyproject.toml", "Cargo.toml" })
	end
	return vim.fn.fnamemodify(root or vim.fn.getcwd(), ":p")
end

local function relative_to_root(path, root)
	local full = vim.fs.normalize(vim.fn.fnamemodify(path, ":p")):gsub("\\", "/")
	local base = vim.fs.normalize(vim.fn.fnamemodify(root, ":p")):gsub("\\", "/"):gsub("/+$", "")
	local left, right = full, base
	if vim.fn.has("win32") == 1 then
		left, right = left:lower(), right:lower()
	end
	if left == right then
		return "."
	end
	local prefix = right .. "/"
	if left:sub(1, #prefix) == prefix then
		return full:sub(#base + 2):gsub("\\", "/")
	end
	return full:gsub("\\", "/")
end

local function truncate_utf8(text, limit)
	if #text <= limit then
		return text
	end
	return text:sub(1, limit + vim.str_utf_start(text, limit + 1))
end

local function desktop(title, body)
	require("northstar.utils.desktop").notify(title, body)
end

-- Run fn in the user's code window, even while the NSOH panel has focus.
local function in_code_window(fn)
	if vim.api.nvim_get_current_win() ~= state.panel_win then
		return fn()
	end
	local target = state.code_win
	if not valid_win(target) or target == state.panel_win then
		target = nil
		for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
			if win ~= state.panel_win and vim.api.nvim_win_get_config(win).relative == "" then
				target = win
				break
			end
		end
	end
	if not target then
		return fn()
	end
	return vim.api.nvim_win_call(target, fn)
end

local function float_config()
	local columns, lines = vim.o.columns, vim.o.lines
	local width = math.max(30, math.floor(columns * config.float_width))
	local height = math.max(8, math.floor(lines * config.float_height))
	return {
		relative = "editor",
		width = width,
		height = height,
		col = math.max(0, math.floor((columns - width) / 2)),
		row = math.max(0, math.floor((lines - height) / 2) - 1),
		border = "rounded",
		title = " NSOH ",
		title_pos = "center",
	}
end

local function split_lines(value)
	return vim.split(tostring(value or ""), "\n", { plain = true })
end

local function ensure_panel(title)
	if not valid_buf(state.panel_buf) then
		state.panel_buf = vim.api.nvim_create_buf(false, true)
		vim.bo[state.panel_buf].buftype = "nofile"
		vim.bo[state.panel_buf].bufhidden = "hide"
		vim.bo[state.panel_buf].swapfile = false
		vim.bo[state.panel_buf].filetype = "markdown"
		vim.keymap.set("n", "q", function()
			if valid_win(state.panel_win) then
				pcall(vim.api.nvim_win_close, state.panel_win, true)
			end
		end, { buffer = state.panel_buf, silent = true, desc = "Close NSOH panel" })
	end

	if valid_win(state.panel_win) and vim.api.nvim_win_get_tabpage(state.panel_win) ~= vim.api.nvim_get_current_tabpage() then
		pcall(vim.api.nvim_win_close, state.panel_win, true)
	end

	if not valid_win(state.panel_win) then
		state.code_win = vim.api.nvim_get_current_win()
		if config.panel_style == "float" then
			-- A float covers the code, so focus it; q closes it.
			state.panel_win = vim.api.nvim_open_win(state.panel_buf, true, float_config())
		else
			local fraction = math.min(config.panel_width or 0.4, 0.6)
			state.panel_win = vim.api.nvim_open_win(state.panel_buf, false, {
				split = "right",
				win = -1,
				width = math.max(30, math.floor(vim.o.columns * fraction)),
			})
		end
		vim.wo[state.panel_win].wrap = true
	elseif vim.api.nvim_win_get_buf(state.panel_win) ~= state.panel_buf then
		vim.api.nvim_win_set_buf(state.panel_win, state.panel_buf)
	end
	vim.wo[state.panel_win].winbar = " " .. (title or "NSOH")

	return state.panel_buf
end

local function clear_panel(title, filetype)
	local buf = ensure_panel(title)
	state.draft_start = nil
	vim.bo[buf].modifiable = true
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})
	vim.bo[buf].filetype = filetype or "markdown"
	return buf
end

local function append_panel(value)
	local buf = valid_buf(state.panel_buf) and state.panel_buf or ensure_panel("NSOH")
	local lines = split_lines(value)
	vim.bo[buf].modifiable = true
	if state.draft_start then
		vim.api.nvim_buf_set_lines(buf, state.draft_start, state.draft_start, false, lines)
		state.draft_start = state.draft_start + #lines
	else
		vim.api.nvim_buf_set_lines(buf, -1, -1, false, lines)
	end
	vim.bo[buf].modifiable = false
	if valid_win(state.panel_win) then
		vim.api.nvim_win_set_cursor(state.panel_win, { vim.api.nvim_buf_line_count(buf), 0 })
	end
end

local function drop_draft()
	local buf = state.panel_buf
	if state.draft_start and valid_buf(buf) then
		vim.bo[buf].modifiable = true
		vim.api.nvim_buf_set_lines(buf, state.draft_start, -1, false, {})
		vim.bo[buf].modifiable = false
	end
	state.draft_start = nil
end

local function append_answer(text)
	local buf = state.panel_buf
	if not valid_buf(buf) then
		return
	end
	vim.bo[buf].modifiable = true
	if not state.draft_start then
		state.draft_start = vim.api.nvim_buf_line_count(buf)
		vim.api.nvim_buf_set_lines(buf, -1, -1, false, { "", "## Agent response (streaming)", "", "" })
	end
	local last = vim.api.nvim_buf_get_lines(buf, -2, -1, false)[1] or ""
	vim.api.nvim_buf_set_lines(buf, -2, -1, false, split_lines(last .. text))
	vim.bo[buf].modifiable = false
	if valid_win(state.panel_win) then
		vim.api.nvim_win_set_cursor(state.panel_win, { vim.api.nvim_buf_line_count(buf), 0 })
	end
end

local function show_document(title, content, filetype)
	local buf = clear_panel(title, filetype)
	local lines = split_lines(content)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	if valid_win(state.panel_win) then
		vim.api.nvim_win_set_cursor(state.panel_win, { 1, 0 })
	end
end

local function reject_pending(message)
	local callbacks = state.pending
	state.pending = {}
	for _, callback in pairs(callbacks) do
		if callback then
			callback(nil, message or "NSOH RPC process stopped")
		end
	end
end

local request

local visual_selection

local function resolve_buffer(params)
	params = params or {}
	local buffer = tonumber(params.buffer) or 0
	if buffer ~= 0 then
		if valid_buf(buffer) then
			return buffer
		end
		return nil, "invalid buffer " .. tostring(buffer)
	end
	if params.path and params.path ~= "" then
		local path = vim.fs.normalize(vim.fn.fnamemodify(params.path, ":p"))
		local found = vim.fn.bufnr(path)
		if found >= 0 then
			return found
		end
		local created = vim.api.nvim_create_buf(true, false)
		vim.api.nvim_buf_set_name(created, path)
		return created
	end
	return vim.api.nvim_get_current_buf()
end

local function editor_dispatch(method, params)
	params = params or {}
	if method == "context" then
		local buffer = vim.api.nvim_get_current_buf()
		local win = vim.api.nvim_get_current_win()
		local cursor = vim.api.nvim_win_get_cursor(win)
		local path = vim.api.nvim_buf_get_name(buffer)
		return {
			buffer = buffer,
			window = win,
			tab = vim.api.nvim_get_current_tabpage(),
			file = path,
			filetype = vim.bo[buffer].filetype,
			buftype = vim.bo[buffer].buftype,
			modified = vim.bo[buffer].modified,
			mode = vim.fn.mode(),
			cursor = { line = cursor[1], column = cursor[2] },
			line = vim.api.nvim_get_current_line(),
			selection = visual_selection(),
			diagnostics = vim.diagnostic.get(buffer),
			cwd = vim.fn.getcwd(),
			server = vim.v.servername,
		}
	elseif method == "buffers" then
		local out = {}
		for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
			if valid_buf(buffer) then
				table.insert(out, {
					buffer = buffer,
					file = vim.api.nvim_buf_get_name(buffer),
					filetype = vim.bo[buffer].filetype,
					buftype = vim.bo[buffer].buftype,
					modified = vim.bo[buffer].modified,
					loaded = vim.api.nvim_buf_is_loaded(buffer),
					listed = vim.bo[buffer].buflisted,
				})
			end
		end
		return out
	elseif method == "read_buffer" then
		local buffer, err = resolve_buffer(params)
		if not buffer then
			error(err)
		end
		local start = math.max(0, tonumber(params.start) or 0)
		local finish_line = tonumber(params["end"])
		if not finish_line then
			finish_line = vim.api.nvim_buf_line_count(buffer)
		end
		return {
			buffer = buffer,
			file = vim.api.nvim_buf_get_name(buffer),
			lines = vim.api.nvim_buf_get_lines(buffer, start, finish_line, false),
		}
	elseif method == "write_buffer" then
		local buffer, err = resolve_buffer(params)
		if not buffer then
			error(err)
		end
		local content = tostring(params.content or "")
		vim.api.nvim_buf_set_lines(buffer, 0, -1, false, split_lines(content))
		return { buffer = buffer, file = vim.api.nvim_buf_get_name(buffer), modified = vim.bo[buffer].modified }
	elseif method == "selection" then
		return { selection = visual_selection() }
	elseif method == "diagnostics" then
		local buffer, err = resolve_buffer(params)
		if not buffer then
			error(err)
		end
		return { buffer = buffer, diagnostics = vim.diagnostic.get(buffer) }
	elseif method == "workspace" then
		local windows, tabs = {}, {}
		for _, win in ipairs(vim.api.nvim_list_wins()) do
			table.insert(windows, {
				window = win,
				buffer = vim.api.nvim_win_get_buf(win),
				tab = vim.api.nvim_win_get_tabpage(win),
				current = win == vim.api.nvim_get_current_win(),
			})
		end
		for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
			table.insert(tabs, {
				tab = tab,
				current = tab == vim.api.nvim_get_current_tabpage(),
				windows = vim.api.nvim_tabpage_list_wins(tab),
			})
		end
		return {
			cwd = vim.fn.getcwd(),
			root = vim.fs.root(0, ".git") or vim.fs.root(0, ".nsoh") or "",
			server = vim.v.servername,
			windows = windows,
			tabs = tabs,
		}
	elseif method == "lsp" then
		local buffer = vim.api.nvim_get_current_buf()
		local method_name = tostring(params.method or "")
		if method_name == "" then
			error("LSP method is required")
		end
		local timeout = math.max(1, tonumber(params.timeout) or 5) * 1000
		local lsp_params = params.params
		if not lsp_params then
			local uri = vim.uri_from_bufnr(buffer)
			local cursor = vim.api.nvim_win_get_cursor(0)
			if method_name == "textDocument/documentSymbol" or method_name == "textDocument/diagnostic" then
				lsp_params = { textDocument = { uri = uri } }
			elseif method_name:sub(1, 13) == "textDocument/" then
				lsp_params = {
					textDocument = { uri = uri },
					position = { line = cursor[1] - 1, character = cursor[2] },
				}
			else
				lsp_params = {}
			end
		end
		local result = vim.lsp.buf_request_sync(buffer, method_name, lsp_params, timeout)
		return { buffer = buffer, method = method_name, result = result }
	elseif method == "command" then
		local command = tostring(params.command or "")
		if command == "" then
			error("Neovim command is required")
		end
		vim.cmd(command)
		return { command = command }
	elseif method == "lua" then
		local code = tostring(params.code or "")
		if code == "" then
			error("Lua source is required")
		end
		local chunk, load_err = loadstring(code)
		if not chunk then
			error(load_err)
		end
		local ok, value = pcall(chunk)
		if not ok then
			error(value)
		end
		if not pcall(vim.json.encode, value) then
			return { value = tostring(value), serializable = false }
		end
		return { value = value }
	elseif method == "open_file" then
		local path = tostring(params.path or "")
		if path == "" then
			error("file path is required")
		end
		vim.cmd("edit " .. vim.fn.fnameescape(vim.fn.fnamemodify(path, ":p")))
		if params.line then
			vim.api.nvim_win_set_cursor(0, {
				math.max(1, tonumber(params.line) or 1),
				math.max(0, tonumber(params.column) or 0),
			})
		end
		return { file = vim.api.nvim_buf_get_name(0), buffer = vim.api.nvim_get_current_buf() }
	elseif method == "terminal" then
		local count = tonumber(params.count) or 1
		local toggleterm = require("toggleterm")
		if params.command and params.command ~= "" then
			toggleterm.exec(tostring(params.command), count, nil, nil, "float")
		else
			toggleterm.toggle(count)
		end
		return { count = count, command = params.command or "" }
	elseif method == "diffview" then
		local mode = tostring(params.mode or "open")
		if mode == "file-history" then
			vim.cmd("DiffviewFileHistory " .. vim.fn.fnameescape(tostring(params.path or "%")))
		elseif mode == "repo-history" then
			vim.cmd("DiffviewFileHistory")
		else
			vim.cmd("DiffviewOpen " .. tostring(params.args or ""))
		end
		return { mode = mode }
	else
		error("unknown Neovim editor method " .. tostring(method))
	end
end

local function on_event(event, data)
	data = data or {}
	if event == "answer" then
		append_answer(tostring(data.text or ""))
	elseif event == "answer_reset" then
		drop_draft()
	elseif event == "step" then
		local mark = data.ok and "✓" or "✗"
		append_panel(
			string.format(
				"[%s] %s %s  %s",
				tostring(data.n or "?"),
				mark,
				tostring(data.tool or "tool"),
				tostring(data.summary or "")
			)
		)
	elseif event == "log" then
		append_panel(tostring(data.msg or ""))
	elseif event == "metrics" then
		state.last_metrics = data
		local tps = tonumber(data.tps) or 0
		local pct = tonumber(data.ctx_pct) or 0
		append_panel(
			string.format("[metrics] %s · %.1f tok/s · context %.1f%%", tostring(data.model or "model"), tps, pct)
		)
	elseif event == "permission" then
		local choices = {
			"y  once",
			"a  always allow " .. tostring(data.rule or ""),
			"A  allow everything",
			"n  no",
			"N  never " .. tostring(data.rule or ""),
		}
		desktop("NSOH needs permission", tostring(data.kind or "") .. " " .. tostring(data.cmd or ""))
		vim.ui.select(choices, { prompt = "NSOH permission: " .. tostring(data.kind or "") .. " " .. tostring(data.cmd or "") }, function(choice)
			local value = choice and choice:sub(1, 1) or "n"
			request("interactive_reply", { request_id = data.request_id, value = value }, function() end)
		end)
	elseif event == "ask_user" then
		local options = data.options or {}
		desktop("NSOH has a question", data.question or "NSOH is waiting for your answer")
			if #options == 0 then
				vim.ui.input({ prompt = tostring(data.question or "NSOH asks") .. ": " }, function(value)
					request("interactive_reply", {
						request_id = data.request_id,
						value = value or "",
					}, function() end)
				end)
				return
			end
		local choices = {}
		for _, option in ipairs(options) do
			table.insert(choices, option)
		end
		table.insert(choices, "Type a custom answer")
		vim.ui.select(choices, { prompt = tostring(data.question or "NSOH asks") }, function(choice)
			if choice == "Type a custom answer" then
				vim.ui.input({ prompt = "Answer: " }, function(value)
					request("interactive_reply", { request_id = data.request_id, value = value or "" }, function() end)
				end)
			else
				request("interactive_reply", { request_id = data.request_id, value = choice or "" }, function() end)
			end
		end)
	elseif event == "keep_going" then
		desktop("NSOH is paused", "Keep going? It is waiting for a step count.")
		vim.ui.input({ prompt = "Keep going? Enter steps, 0 to stop: " }, function(value)
			local steps = tonumber(value)
			request("interactive_reply", { request_id = data.request_id, value = steps or 0 }, function() end)
		end)
	elseif event == "editor_request" then
		local ok, result = pcall(in_code_window, function()
			return editor_dispatch(data.method, data.params)
		end)
		local value = ok and { ok = true, result = result } or { ok = false, error = tostring(result) }
		request("editor_reply", { request_id = data.request_id, value = value }, function() end)
	end
end

local function process_line(line)
	if line == "" then
		return
	end
	local ok, message = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
	if not ok or type(message) ~= "table" then
		append_panel("[protocol] " .. line)
		return
	end
	if message.event then
		on_event(message.event, message.data)
		return
	end
	local callback = state.pending[message.id]
	if callback then
		state.pending[message.id] = nil
		if message.error then
			callback(nil, message.error.message or vim.inspect(message.error))
		else
			callback(message.result or {})
		end
	end
end

-- jobstart streams an array of newline-separated chunks. All but the final
-- element are complete lines; the final element may be an incomplete fragment.
local function consume_stream(which, data)
	if not data or #data == 0 then
		return
	end
	local partial_key = which .. "_partial"
	for index = 1, #data - 1 do
		local line = state[partial_key] .. data[index]
		state[partial_key] = ""
		if which == "stdout" then
			process_line(line)
		elseif line ~= "" then
			-- Never open the panel just because something wrote to stderr.
			if valid_buf(state.panel_buf) then
				append_panel("[stderr] " .. line)
			else
				notify(line, vim.log.levels.WARN)
			end
		end
	end
	state[partial_key] = state[partial_key] .. (data[#data] or "")
end

local function build_command(root)
	local command = config.command
	if type(command) == "string" then
		command = { command }
	else
		command = vim.deepcopy(command)
	end
	if type(command) ~= "table" or #command == 0 or type(command[1]) ~= "string" then
		return nil, "command must be a non-empty string or argv list"
	end

	local executable = vim.fn.exepath(command[1])
	if executable ~= "" then
		command[1] = executable
	elseif vim.fn.executable(command[1]) ~= 1 then
		return nil,
			"cannot find '" .. command[1] .. "' on PATH; install NSOH or set command = { 'python', '-m', 'nsoh' }"
	end

	vim.list_extend(command, { "--repo", root })
	if config.model and config.model ~= "" then
		vim.list_extend(command, { "--model", tostring(config.model) })
	end
	if config.num_ctx and tonumber(config.num_ctx) then
		vim.list_extend(command, { "--num-ctx", tostring(config.num_ctx) })
	end
	table.insert(command, "rpc")
	return command
end

function M.start()
	local root = current_root(0)
	if state.job and state.root == root then
		return true
	end
	if state.job and state.root ~= root then
		notify(
			"already connected to " .. tostring(state.root) .. "; run :NsohRestart after the current session has closed",
			vim.log.levels.WARN
		)
		return false
	end

	local command, err = build_command(root)
	if not command then
		notify(err, vim.log.levels.ERROR)
		return false
	end

	state.stdout_partial = ""
	state.stderr_partial = ""
	state.root = root
	state.restart_requested = false
	local job_id
	job_id = vim.fn.jobstart(command, {
		cwd = root,
		stdout_buffered = false,
		stderr_buffered = false,
		on_stdout = function(_, data)
			consume_stream("stdout", data)
		end,
		on_stderr = function(_, data)
			consume_stream("stderr", data)
		end,
		on_exit = function(_, code)
			local intended = state.stopping[job_id]
			state.stopping[job_id] = nil
			if state.job ~= job_id then
				return
			end
			state.job = nil
			state.busy = false
			reject_pending(intended and "stopped by you" or "NSOH RPC exited with code " .. tostring(code))
			if code ~= 0 and not intended then
				notify("RPC process exited with code " .. tostring(code), vim.log.levels.ERROR)
			end
			if state.restart_requested then
				state.restart_requested = false
				vim.schedule(M.start)
			end
		end,
	})

	if job_id <= 0 then
		state.root = nil
		notify("failed to start `nsoh rpc` (jobstart returned " .. tostring(job_id) .. ")", vim.log.levels.ERROR)
		return false
	end
	state.job = job_id
	-- Sent now, not scheduled, so it reaches NSOH ahead of the first task.
	local busy = state.busy
	state.busy = false
	request("status", {}, function(result, err)
		if err then
			if not state.stopping[job_id] then
				notify("RPC process started but handshake failed: " .. err, vim.log.levels.ERROR)
			end
			return
		end
		notify("connected to " .. tostring(result.repo or root))
	end)
	state.busy = busy
	return true
end

local during_task = { ask = true, run = true, interactive_reply = true, editor_reply = true }

local function flush_queued()
	local queued = state.queued
	state.queued = {}
	for _, item in ipairs(queued) do
		request(item[1], item[2], item[3])
	end
end

request = function(method, params, callback)
	if state.busy and state.job and not during_task[method] then
		table.insert(state.queued, { method, params, callback })
		notify(method .. " queued until the running task finishes")
		return
	end
	if not state.job and not M.start() then
		if callback then
			callback(nil, "could not start NSOH")
		end
		return
	end
	local id = state.next_id
	state.next_id = state.next_id + 1
	state.pending[id] = callback or function() end
	local payload = vim.json.encode({ id = id, method = method, params = params or {} }) .. "\n"
	local sent = vim.fn.chansend(state.job, payload)
	if sent <= 0 then
		local cb = state.pending[id]
		state.pending[id] = nil
		if cb then
			cb(nil, "failed to write request to NSOH RPC stdin")
		end
	end
end

visual_selection = function()
	local mode = vim.fn.mode()
	local first, last, region_type
	if mode == "v" or mode == "V" or mode == "\22" then
		first, last, region_type = vim.fn.getpos("v"), vim.fn.getpos("."), mode
	else
		first, last, region_type = vim.fn.getpos("'<"), vim.fn.getpos("'>"), vim.fn.visualmode()
	end

	if vim.fn.exists("*getregion") == 1 and first[2] > 0 and last[2] > 0 then
		local ok, region = pcall(vim.fn.getregion, first, last, { type = region_type })
		if ok and type(region) == "table" then
			return table.concat(region, "\n")
		end
	end

	if first[2] == 0 or last[2] == 0 then
		return ""
	end
	local start_row, end_row = first[2] - 1, last[2] - 1
	local start_col, end_col = math.max(0, first[3] - 1), math.max(0, last[3])
	if start_row > end_row or (start_row == end_row and start_col > end_col) then
		start_row, end_row = end_row, start_row
		start_col, end_col = end_col, start_col
	end
	local lines = vim.api.nvim_buf_get_text(0, start_row, start_col, end_row, end_col, {})
	return table.concat(lines, "\n")
end

local function check_saved_buffer()
	local buf = vim.api.nvim_get_current_buf()
	if config.require_saved_buffer and vim.api.nvim_buf_get_name(buf) ~= "" and vim.bo[buf].modified then
		notify(
			"the active buffer has unsaved changes; write it first so NSOH indexes the same source you see",
			vim.log.levels.WARN
		)
		return false
	end
	return true
end

local function editor_context(use_selection)
	local buf = vim.api.nvim_get_current_buf()
	local path = vim.api.nvim_buf_get_name(buf)
	local root = state.root or current_root(buf)
	local editor = {
		file = path ~= "" and relative_to_root(path, root) or "",
		language = vim.bo[buf].filetype,
		selection = "",
		diagnostics = {},
	}
	if path ~= "" and vim.bo[buf].buftype == "" then
		editor.line = vim.api.nvim_win_get_cursor(0)[1]
		editor.line_text = truncate_utf8(vim.trim(vim.api.nvim_get_current_line()), 200)
	end

	if use_selection then
		local selection = visual_selection()
		if #selection > config.selection_limit then
			selection = truncate_utf8(selection, config.selection_limit)
			notify("selection truncated to " .. config.selection_limit .. " bytes", vim.log.levels.WARN)
		end
		editor.selection = selection
	end

	local diagnostics = vim.diagnostic.get(buf)
	table.sort(diagnostics, function(a, b)
		return (a.lnum or 0) < (b.lnum or 0)
	end)
	for index, diagnostic in ipairs(diagnostics) do
		if index > 8 then
			break
		end
		table.insert(editor.diagnostics, {
			line = (diagnostic.lnum or 0) + 1,
			message = diagnostic.message or "",
		})
	end
	return editor
end

local function ask_input(prompt, callback)
	vim.ui.input({ prompt = prompt }, function(value)
		if value and value:gsub("%s+", "") ~= "" then
			callback(value)
		end
	end)
end

function M.ask(task, use_selection)
	local editor = in_code_window(function()
		return editor_context(use_selection == true)
	end)

	local function submit(value)
		if state.busy then
			notify("an agent request is already running", vim.log.levels.WARN)
			return
		end
		if not in_code_window(check_saved_buffer) then
			return
		end
		if not M.start() then
			return
		end
		state.busy = true
		clear_panel("NSOH · Agent", "markdown")
		append_panel("# Task\n\n" .. value .. "\n\n## Live execution")
		vim.wo[state.panel_win].winbar = " NSOH · Agent · running (:NsohCancel stops NSOH)"
		local params = { task = value, editor = editor }
		request("ask", params, function(result, err)
			state.busy = false
			vim.schedule(flush_queued)
			if valid_win(state.panel_win) then
				vim.wo[state.panel_win].winbar = " NSOH · Agent"
			end
			if err then
				append_panel("\n## RPC error\n\n" .. err)
				notify(err, vim.log.levels.ERROR)
				return
			end
			drop_draft() -- the final answer replaces the streamed draft
			desktop("NSOH agent finished", value)
			notify("agent finished (" .. tostring(result.stopped or "unknown") .. ")")
			append_panel("\n## Agent response\n\n" .. tostring(result.answer or "(no answer)") .. "\n")
			append_panel(
				string.format(
					"\n**Stopped:** %s · **Steps:** %s · **OK:** %s",
					tostring(result.stopped or "unknown"),
					tostring(result.steps or 0),
					tostring(result.ok)
				)
			)
			if result.patch and result.patch ~= "" then
				append_panel(
					"\n**Verified sandbox edits are available. Review with `:NsohPatch`, then apply with `:NsohApply`.**"
				)
			end
		end)
	end

	if task and task ~= "" then
		submit(task)
	else
		ask_input("NSOH task: ", submit)
	end
end

local function kill_job()
	state.stopping[state.job] = true
	state.queued = {}
	vim.fn.jobstop(state.job)
end

function M.cancel()
	if not (state.busy and state.job) then
		notify("nothing is running", vim.log.levels.WARN)
		return
	end
	local answer = vim.fn.confirm(
		"NSOH cannot cancel a single task. Stop the NSOH process?\nUnapplied edits from this session will be lost.",
		"&Stop\n&Keep running",
		2
	)
	if answer == 1 and state.job then
		kill_job()
		notify("stopped; the next NSOH command reconnects")
	end
end

function M.run(goal)
	local function submit(value)
		if state.busy then
			notify("an agent request is already running", vim.log.levels.WARN)
			return
		end
		if not in_code_window(check_saved_buffer) then
			return
		end
		if not M.start() then
			return
		end
		state.busy = true
		clear_panel("NSOH · Verified Run", "markdown")
		append_panel("# Goal\n\n" .. value .. "\n\n## Pipeline progress")
		request("run", { goal = value }, function(result, err)
			state.busy = false
			vim.schedule(flush_queued)
			if err then
				append_panel("\n## RPC error\n\n" .. err)
				notify(err, vim.log.levels.ERROR)
				return
			end
			desktop("NSOH run finished", value)
			append_panel("\n## Report\n\n" .. tostring(result.report or "(no report)"))
			if result.patch and result.patch ~= "" then
				append_panel("\n## Verified patch\n\n```diff\n" .. result.patch .. "\n```")
				-- The full /run pipeline writes a persistent run entry, not the live
				-- AgentLoop workspace patch. Resolve its ID through the shared patch
				-- registry so review/apply always targets the correct producer.
				request("patches", {}, function(patch_result, patch_err)
					if patch_err then
						append_panel("\nPatch was saved, but its registry ID could not be resolved: " .. patch_err)
						append_panel("Use `:NsohPatches` to locate it, then `:NsohPatch <id>` and `:NsohApply <id>`. ")
						return
					end
					-- RunReport.patch_path is authoritative: multiple completed runs can
					-- have identical goals, so matching only by goal can select an older
					-- patch. The registry ID is the parent directory of patch.diff.
					local expected_id
					if result.patch_path and result.patch_path ~= "" then
						expected_id = vim.fn.fnamemodify(result.patch_path, ":h:t")
					end
					local run_entry
					for _, entry in ipairs(patch_result.patches or {}) do
						if
							entry.kind == "run"
							and not entry.applied
							and ((expected_id and entry.id == expected_id) or (not expected_id and entry.goal == value))
						then
							run_entry = entry
							break
						end
					end
					if run_entry then
						append_panel("\n**Saved run patch ID:** `" .. tostring(run_entry.id) .. "`")
						append_panel(
							"Review with `:NsohPatch "
								.. tostring(run_entry.id)
								.. "`; apply with `:NsohApply "
								.. tostring(run_entry.id)
								.. "`."
						)
					else
						append_panel(
							"\nNo pending, apply-eligible run entry matched this result. Review the report and patch path above; the client will not apply an unregistered diff."
						)
					end
				end)
			end
			if result.patch_path and result.patch_path ~= "" then
				append_panel("\nPatch file: " .. result.patch_path)
			end
		end)
	end

	if goal and goal ~= "" then
		submit(goal)
	else
		ask_input("NSOH verified goal: ", submit)
	end
end

function M.panel()
	if not valid_buf(state.panel_buf) then
		notify("there is no NSOH output panel yet; run :NsohStatus or :NsohAsk first", vim.log.levels.INFO)
		return
	end
	if valid_win(state.panel_win) and vim.api.nvim_get_current_win() == state.panel_win then
		vim.api.nvim_win_close(state.panel_win, true)
		return
	end
	ensure_panel("NSOH · Output")
	if valid_win(state.panel_win) then
		vim.api.nvim_set_current_win(state.panel_win)
	end
end

function M.toggle_float()
	config.panel_style = config.panel_style == "float" and "split" or "float"
	if valid_win(state.panel_win) then
		local buf = vim.api.nvim_win_get_buf(state.panel_win)
		vim.api.nvim_win_close(state.panel_win, true)
		ensure_panel("NSOH")
		vim.api.nvim_win_set_buf(state.panel_win, buf)
	end
	notify("panel style: " .. config.panel_style)
end

function M.mode(value)
			local function submit(mode)
				request("set_mode", { mode = mode }, function(result, err)
					if err then
						notify(err, vim.log.levels.ERROR)
					else
						notify("mode: " .. tostring(result.mode))
					end
				end)
			end
			if value and value ~= "" then
				submit(value)
			else
				vim.ui.select({ "ask", "auto", "plan" }, { prompt = "NSOH permission mode" }, function(choice)
					if choice then
						submit(choice)
					end
				end)
			end
end

function M.model(value)
			local function switch_model(model)
				request("model", { model = model }, function(result, err)
					if err then
						notify(err, vim.log.levels.ERROR)
					else
						notify("model: " .. tostring(result.model))
					end
				end)
			end
			if value and value ~= "" then
				switch_model(value)
				return
			end
			request("status", {}, function(status, status_err)
				if status_err then
					notify(status_err, vim.log.levels.ERROR)
					return
				end
				request("detect_models", {
					provider = status.provider,
					url = status.url,
				}, function(result, err)
					if err then
						notify(err, vim.log.levels.ERROR)
						return
					end
					local names = {}
					for _, entry in ipairs(result.models or {}) do
						table.insert(names, entry.name or entry)
					end
					if #names == 0 then
						ask_input("Model name: ", switch_model)
						return
					end
					vim.ui.select(names, { prompt = "NSOH model" }, function(choice)
						if choice then
							switch_model(choice)
						end
					end)
				end)
			end)
end

function M.terminal()
			local root = current_root(0)
			if valid_buf(state.terminal_buf) then
				ensure_panel("NSOH · Terminal")
				vim.api.nvim_win_set_buf(state.panel_win, state.terminal_buf)
				state.terminal_win = state.panel_win
				vim.api.nvim_set_current_win(state.terminal_win)
				vim.cmd("startinsert")
				return
			end
			local command = config.command
			if type(command) == "string" then
				command = { command }
			else
				command = vim.deepcopy(command)
			end
			if type(command) ~= "table" or #command == 0 then
				notify("terminal command is invalid", vim.log.levels.ERROR)
				return
			end
			vim.list_extend(command, { "--repo", root })
			state.terminal_buf = vim.api.nvim_create_buf(false, true)
			vim.bo[state.terminal_buf].bufhidden = "hide"
			ensure_panel("NSOH · Terminal")
			vim.api.nvim_win_set_buf(state.panel_win, state.terminal_buf)
			state.terminal_win = state.panel_win
			vim.api.nvim_set_current_win(state.terminal_win)
			vim.fn.jobstart(command, {
				term = true,
				cwd = root,
				on_exit = function()
					state.terminal_buf = nil
					state.terminal_win = nil
				end,
			})
			vim.keymap.set("t", "<C-q>", function()
				if valid_win(state.terminal_win) then
					pcall(vim.api.nvim_win_close, state.terminal_win, true)
				end
			end, { buffer = state.terminal_buf, silent = true, desc = "Close NSOH terminal panel" })
			vim.cmd("startinsert")
end

function M.status()
	request("status", {}, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		local text = table.concat({
			"# NSOH status",
			"",
			"Repository: " .. tostring(result.repo),
			"Model: " .. tostring(result.model),
			"Files: " .. tostring(result.files) .. " · Symbols: " .. tostring(result.symbols),
			"Model state: " .. vim.inspect(result.model_state),
			"Metrics: " .. tostring(result.metrics),
			"Memory: " .. vim.inspect(result.memory),
			"Sandbox commits: " .. tostring(result.commits),
		}, "\n")
		show_document("NSOH · Status", text, "markdown")
	end)
end

function M.patch(id, callback)
	local method = (id and id ~= "") and "patch_diff" or "patch"
	request(method, id and id ~= "" and { id = id } or {}, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		local title = (id and id ~= "") and ("NSOH · Patch " .. id) or "NSOH · Agent Patch"
		local patch = result.patch or ""
		show_document(title, patch ~= "" and patch or "(no pending sandbox patch)", "diff")
		if callback then
			callback(result.patch or "")
		end
	end)
end

local function run_git(args)
	local output = vim.fn.system(vim.list_extend({ "git" }, args))
	if vim.v.shell_error ~= 0 then
		return nil, output
	end
	return output, nil
end

local function write_text_file(path, text)
	vim.fn.writefile(vim.split(text or "", "\n", { plain = true }), path)
end

-- Files named by a unified diff, rejecting anything outside the project.
local function patch_paths(patch)
	local paths = {}
	for _, line in ipairs(split_lines(patch)) do
		local path = line:match("^%-%-%- a/([^\t\r]+)")
			or line:match("^%+%+%+ b/([^\t\r]+)")
			or line:match("^diff %-%-git a/(.-) b/")
			or line:match("^rename from ([^\r]+)")
			or line:match("^copy from ([^\r]+)")
		if path then
			local wrapped = "/" .. path:gsub("\\", "/") .. "/"
			if not path:match("^[/\\]") and not path:match("^%a:") and not wrapped:find("/../", 1, true) then
				paths[path] = true
			end
		end
	end
	return vim.tbl_keys(paths)
end

-- Copy only the files the patch touches into a throwaway repository, commit
-- them as the baseline, then apply the patch so Diffview can compare.
local function build_preview(source, patch)
	if vim.fn.executable("git") ~= 1 then
		return nil, "git is required for the Diffview preview"
	end
	local preview = vim.fs.normalize(vim.fn.tempname() .. "-nsoh-preview")
	vim.fn.mkdir(preview, "p")
	table.insert(state.preview_dirs, preview)

	for _, path in ipairs(patch_paths(patch)) do
		local from = vim.fs.joinpath(source, path)
		if vim.fn.filereadable(from) == 1 then
			local to = vim.fs.joinpath(preview, path)
			vim.fn.mkdir(vim.fs.dirname(to), "p")
			local ok, err = vim.uv.fs_copyfile(from, to)
			if not ok then
				return nil, "could not copy " .. path .. ": " .. tostring(err)
			end
		end
	end

	local patch_file = vim.fn.tempname() .. ".patch"
	write_text_file(patch_file, patch)
	local steps = {
		{ "init", "--quiet" },
		{ "add", "-A", "-f" },
		{ "commit", "--quiet", "--no-verify", "--allow-empty", "-m", "NSOH preview baseline" },
		{ "apply", "--whitespace=nowarn", patch_file },
	}
	for _, step in ipairs(steps) do
		local args = {
			"-C", preview, "-c", "core.autocrlf=false", "-c", "commit.gpgsign=false",
			"-c", "user.name=NSOH", "-c", "user.email=nsoh@local",
		}
		local output, err = run_git(vim.list_extend(args, step))
		if not output then
			vim.fn.delete(patch_file)
			return nil, "git " .. step[1] .. " failed: " .. tostring(err)
		end
	end
	vim.fn.delete(patch_file)
	return preview
end

function M.diffview(id)
	local method = (id and id ~= "") and "patch_diff" or "patch"
	local params = id and id ~= "" and { id = id } or {}
	request(method, params, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		local patch = result.patch or ""
		if patch == "" then
			notify("no NSOH patch available", vim.log.levels.WARN)
			return
		end
		local title = (id and id ~= "") and ("NSOH · Patch " .. id) or "NSOH · Agent Patch"
		show_document(title, patch, "diff")
		local preview, preview_err = build_preview(state.root or current_root(0), patch)
		if not preview then
			notify(preview_err, vim.log.levels.ERROR)
			return
		end
		vim.cmd("DiffviewOpen -C" .. vim.fn.fnameescape(preview))
		notify("pending NSOH patch opened in Diffview")
	end)
end

function M.patches()
	request("patches", {}, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		local entries = result.patches or {}
		if #entries == 0 then
			notify("no saved patches", vim.log.levels.INFO)
			return
		end
		vim.ui.select(entries, {
			prompt = "NSOH patches",
			format_item = function(entry)
				return string.format(
					"%s · %s · %s · %s",
					tostring(entry.id),
					tostring(entry.kind),
					entry.applied and "applied" or "pending",
					tostring(entry.goal or "")
				)
			end,
		}, function(entry)
			if entry then
				M.patch(entry.id)
			end
		end)
	end)
end

function M.apply(id)
	local target = (id and id ~= "") and ("patch " .. id) or "the agent's pending verified edits"
	local answer = vim.fn.confirm("Apply " .. target .. " to the working tree?", "&Apply\n&Cancel", 2)
	if answer ~= 1 then
		return
	end
	local method = (id and id ~= "") and "patch_apply" or "apply"
	request(method, id and id ~= "" and { id = id } or {}, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		if result.ok then
			notify(result.message or "verified edits applied")
			vim.cmd("checktime") -- reload buffers changed on disk
		else
			notify(result.message or "patch was not applied", vim.log.levels.WARN)
		end
		append_panel("\n[apply] " .. tostring(result.message or vim.inspect(result)))
	end)
end

function M.undo()
	local answer = vim.fn.confirm(
		"Discard the active agent sandbox edits? Saved /run patches are retained.",
		"&Discard\n&Cancel",
		2
	)
	if answer ~= 1 then
		return
	end
	request("undo", {}, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		notify(
			result.ok and "sandbox edits discarded" or "undo did not complete",
			result.ok and vim.log.levels.INFO or vim.log.levels.WARN
		)
	end)
end

local function structural_query(method, key, prompt, value)
	local function submit(input)
		request(method, { [key] = input }, function(result, err)
			if err then
				notify(err, vim.log.levels.ERROR)
				return
			end
			show_document("NSOH · " .. method, result.output or vim.inspect(result), "markdown")
		end)
	end
	if value and value ~= "" then
		submit(value)
	else
		ask_input(prompt, submit)
	end
end

function M.find(query)
	structural_query("find", "query", "Search NSOH index: ", query)
end
function M.reach(symbol)
	structural_query("reach", "symbol", "Symbol reachability: ", symbol)
end
function M.impact(symbol)
	structural_query("impact", "symbol", "Symbol impact: ", symbol)
end

local tool_groups = {
	{
		"Explore code",
		"search_code read_symbol list_symbols read_file grep find_callers find_callees impact reach repo_map overview retrieve list_dir find_files git_log",
	},
	{ "Edit and run", "edit write_file run_tests python_eval shell spec_check" },
	{ "Notebooks", "read_notebook execute_notebook create_notebook add_notebook_cell edit_notebook_cell" },
	{
		"Other languages",
		"language_symbols language_dependencies language_diagnostics format_language execute_language",
	},
	{
		"Memory and reasoning",
		"remember recall recall_step graph_add_node graph_attach_evidence graph_update_status graph_get_state graph_get_node",
	},
	{ "Web", "web_search web_fetch web_follow" },
	{ "Help", "ask_user tool_help" },
}

-- Turn the server's "name(args) — description" strings into a readable document.
local function format_tools(specs)
	local tools, total = {}, 0
	for _, spec in ipairs(specs) do
		local name, args, description = tostring(spec):match("^([%w_]+)%((.-)%) — (.*)$")
		if not name then
			name, args, description = tostring(spec), "", ""
		end
		tools[name] = { args = args, description = description }
		total = total + 1
	end

	local lines = {
		"# NSOH tools (" .. total .. ")",
		"",
		"`j`/`k` scroll · `/` search · `q` close · `?` marks an optional argument",
	}
	local function section(title, names)
		local found = vim.tbl_filter(function(name)
			return tools[name] ~= nil
		end, names)
		if #found == 0 then
			return
		end
		vim.list_extend(lines, { "", "## " .. title })
		for _, name in ipairs(found) do
			local tool = tools[name]
			vim.list_extend(lines, { "", "### " .. name })
			if tool.description ~= "" then
				vim.list_extend(lines, split_lines(tool.description))
			end
			if tool.args ~= "" then
				vim.list_extend(lines, { "", "*Arguments:* `" .. tool.args:gsub("\n", " ") .. "`" })
			end
			tools[name] = nil
		end
	end

	for _, group in ipairs(tool_groups) do
		section(group[1], vim.split(group[2], " "))
	end
	local rest = vim.tbl_keys(tools) -- tools added to NSOH later still show up
	table.sort(rest)
	section("Other", rest)
	return table.concat(lines, "\n")
end

function M.tools()
	request("tools", {}, function(result, err)
		if err then
			notify(err, vim.log.levels.ERROR)
			return
		end
		show_document("NSOH · Tools", format_tools(result.tools or {}), "markdown")
		if valid_win(state.panel_win) then
			vim.api.nvim_set_current_win(state.panel_win) -- so it can be scrolled straight away
			vim.wo[state.panel_win].linebreak = true
			vim.wo[state.panel_win].breakindent = true
		end
	end)
end

function M.rpc(method, params, callback)
	if type(method) ~= "string" or method == "" then
		if callback then callback(nil, "RPC method is required") end
		return
	end
	request(method, params or {}, callback)
end

function M.stop()
	if not state.job then
		notify("not connected", vim.log.levels.WARN)
		return
	end
	if state.busy then
		M.cancel()
		return
	end
	request("shutdown", {}, function(_, err)
		if err then
			notify(err, vim.log.levels.WARN)
		end
	end)
end

function M.restart()
	if not state.job then
		M.start()
		return
	end
	if state.busy then
		M.cancel()
		return
	end
	state.restart_requested = true
	request("shutdown", {}, function(_, err)
		if err then
			state.restart_requested = false
			notify(err, vim.log.levels.ERROR)
		end
	end)
end

function M.setup(options)
	config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), options or {})
	if type(config.command) == "string" then
		config.command = { config.command }
	end

	vim.api.nvim_create_user_command("NsohStart", M.start, { desc = "Start the NSOH RPC client" })
	vim.api.nvim_create_user_command("NsohAsk", function(args)
		M.ask(args.args, args.bang)
	end, { nargs = "*", bang = true, range = true, desc = "Ask the NSOH agent (! includes visual selection)" })
	vim.api.nvim_create_user_command("NsohRun", function(args)
		M.run(args.args)
	end, { nargs = "*", desc = "Run a full NSOH plan/verify pipeline" })
	vim.api.nvim_create_user_command("NsohStatus", M.status, { desc = "Show NSOH status and metrics" })
	vim.api.nvim_create_user_command("NsohMode", function(args)
		M.mode(args.args)
	end, { nargs = "?", desc = "Set NSOH permission mode" })
	vim.api.nvim_create_user_command("NsohModel", function(args)
		M.model(args.args)
	end, { nargs = "?", desc = "Switch the NSOH model" })
	vim.api.nvim_create_user_command("NsohTerminal", M.terminal, { desc = "Open the full NSOH terminal REPL in the panel" })
	vim.api.nvim_create_user_command("NsohDiffview", function(args)
		M.diffview(args.args)
	end, { nargs = "?", desc = "Preview a pending NSOH patch in Diffview" })
	vim.api.nvim_create_user_command("NsohPanel", M.panel, { desc = "Open, focus or close the NSOH output panel" })
	vim.api.nvim_create_user_command("NsohFloat", M.toggle_float, { desc = "Switch the NSOH panel between split and float" })
	vim.api.nvim_create_user_command("NsohPatch", function(args)
		M.patch(args.args)
	end, { nargs = "?", desc = "Review pending NSOH patch or a patch ID" })
	vim.api.nvim_create_user_command("NsohPatches", M.patches, { desc = "List saved NSOH patches" })
	vim.api.nvim_create_user_command("NsohApply", function(args)
		M.apply(args.args)
	end, { nargs = "?", desc = "Apply a verified NSOH patch after confirmation" })
	vim.api.nvim_create_user_command("NsohUndo", M.undo, { desc = "Discard pending NSOH sandbox edits" })
	vim.api.nvim_create_user_command("NsohFind", function(args)
		M.find(args.args)
	end, { nargs = "*", desc = "Search NSOH's structural index" })
	vim.api.nvim_create_user_command("NsohReach", function(args)
		M.reach(args.args)
	end, { nargs = "*", desc = "Inspect symbol reachability" })
	vim.api.nvim_create_user_command("NsohImpact", function(args)
		M.impact(args.args)
	end, { nargs = "*", desc = "Inspect symbol impact" })
	vim.api.nvim_create_user_command("NsohTools", M.tools, { desc = "List NSOH tools" })
	vim.api.nvim_create_user_command("NsohCancel", M.cancel, { desc = "Cancel the running NSOH agent request" })
	vim.api.nvim_create_user_command("NsohStop", M.stop, { desc = "Shut down NSOH RPC" })
	vim.api.nvim_create_user_command("NsohRestart", M.restart, { desc = "Restart NSOH RPC" })

	if config.keymaps then
		vim.keymap.set("n", "<leader>ai", function()
			M.ask()
		end, { desc = "NSOH: Ask agent" })
		vim.keymap.set("n", "<leader>ac", M.cancel, { desc = "NSOH: Cancel request" })
		vim.keymap.set("x", "<leader>aI", function()
			M.ask(nil, true)
		end, { desc = "NSOH: Ask about selection" })
		vim.keymap.set("n", "<leader>ar", function()
			M.run()
		end, { desc = "NSOH: Run verified task" })
		vim.keymap.set("n", "<leader>as", M.status, { desc = "NSOH: Status and metrics" })
		vim.keymap.set("n", "<leader>ap", M.patch, { desc = "NSOH: Review sandbox patch" })
		vim.keymap.set("n", "<leader>aa", M.apply, { desc = "NSOH: Apply verified patch" })
		vim.keymap.set("n", "<leader>at", M.tools, { desc = "NSOH: List agent tools" })
		vim.keymap.set("n", "<leader>av", M.panel, { desc = "NSOH: Toggle output panel" })

		local extra = {
			{ "o", "NsohFloat", "Split / floating panel" },
			{ "S", "NsohStart", "Start" },
			{ "q", "NsohStop", "Stop" },
			{ "R", "NsohRestart", "Restart" },
			{ "m", "NsohMode", "Permission mode" },
			{ "M", "NsohModel", "Switch model" },
			{ "T", "NsohTerminal", "Terminal REPL" },
			{ "d", "NsohDiffview", "Diffview patch" },
			{ "P", "NsohPatches", "List patches" },
			{ "u", "NsohUndo", "Discard sandbox edits" },
			{ "f", "NsohFind", "Find in index" },
			{ "e", "NsohReach", "Symbol reachability" },
			{ "w", "NsohImpact", "Symbol impact (what it affects)" },
			{ "C", "NsohConfig", "Repository config" },
			{ "U", "NsohUserConfig", "User config directory" },
			{ "N", "NorthstarNotifyTest", "Test desktop notification" },
		}
		for _, map in ipairs(extra) do
			vim.keymap.set("n", "<leader>a" .. map[1], "<cmd>" .. map[2] .. "<cr>", { desc = "NSOH: " .. map[3] })
		end
		-- These two need arguments, so they leave the command line open.
		vim.keymap.set("n", "<leader>al", ":NsohCli ", { desc = "NSOH: CLI command" })
		vim.keymap.set("n", "<leader>ag", ":NsohRpc ", { desc = "NSOH: Raw RPC call" })
	end

	vim.api.nvim_create_autocmd("VimLeavePre", {
		callback = function()
			if state.job then
				state.stopping[state.job] = true
				if not state.busy then
					vim.fn.chanclose(state.job, "stdin")
					vim.fn.jobwait({ state.job }, 5000)
				end
			end
			for _, dir in ipairs(state.preview_dirs) do
				vim.fn.delete(dir, "rf")
			end
		end,
	})

	return M
end

return M
