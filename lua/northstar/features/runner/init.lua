local M = {}
function M.setup()
-- -----------------------------------------------------------------------------
-- Cross-platform save-and-run command
-- -----------------------------------------------------------------------------
local platform = require("northstar.features.runner.platform")
local is_windows = vim.fn.has("win32") == 1
local is_powershell = platform.is_powershell(is_windows, vim.o.shell)
local shell_quote = function(value)
	return platform.quote(value, is_windows, is_powershell)
end
local with_directory = function(command, directory)
	return platform.with_directory(command, directory, is_windows, is_powershell)
end
local compile_then_run = function(compile, run)
	return platform.compile_then_run(compile, run, is_windows, is_powershell)
end

-- Interpreted languages: filetype = { program, arguments before the file }.
local simple = {
	javascript = { "node", "" },
	typescript = { "tsx", "" },
	go = { "go", "run" },
	sh = { "bash", "" },
	bash = { "bash", "" },
	lua = { "nvim", "-l" },
}

vim.keymap.set("n", "<leader>x", function()
	local path = vim.fn.expand("%:p")
	local filetype = vim.bo.filetype

	if path == "" then
		vim.notify("Give the buffer a filename before running it.", vim.log.levels.WARN)
		return
	end

	vim.cmd("write")

	if vim.fn.filereadable(path) ~= 1 then
		vim.notify("The current file could not be saved to disk.", vim.log.levels.ERROR)
		return
	end

	local directory = vim.fn.fnamemodify(path, ":p:h")
	local run_directory = directory
	local filename = vim.fn.fnamemodify(path, ":t:r")
	local command

	if filetype == "python" then
		local python = is_windows and "python" or "python3"
		if vim.fn.executable(python) ~= 1 then
			python = "python"
		end
		if vim.fn.executable(python) ~= 1 then
			vim.notify("Python was not found on PATH.", vim.log.levels.ERROR)
			return
		end
		command = python .. " " .. shell_quote(path)
	elseif filetype == "c" or filetype == "cpp" then
		local compiler = filetype == "c" and "gcc" or "g++"
		if vim.fn.executable(compiler) ~= 1 then
			vim.notify(compiler .. " was not found on PATH.", vim.log.levels.ERROR)
			return
		end

		local extension = is_windows and ".exe" or ""
		local output = filename .. extension
		local compile = compiler

		if filetype == "c" then
			compile = compile .. " -g "
		else
			compile = compile .. " -g -std=c++20 "
		end

		compile = compile .. shell_quote(path) .. " -o " .. shell_quote(output)

		local run
		if is_windows and is_powershell then
			run = "& " .. shell_quote(".\\" .. output)
		elseif is_windows then
			run = shell_quote(output)
		else
			run = "./" .. shell_quote(output)
		end

		command = compile_then_run(compile, run)
	elseif filetype == "rust" then
		local manifests = vim.fs.find("Cargo.toml", {
			path = directory,
			upward = true,
		})
		local manifest = manifests[1]

		if manifest then
			if vim.fn.executable("cargo") ~= 1 then
				vim.notify("Cargo was not found on PATH.", vim.log.levels.ERROR)
				return
			end
			run_directory = vim.fn.fnamemodify(manifest, ":p:h")
			command = "cargo run"
		else
			if vim.fn.executable("rustc") ~= 1 then
				vim.notify("rustc was not found on PATH.", vim.log.levels.ERROR)
				return
			end

			local extension = is_windows and ".exe" or ""
			local output = filename .. extension
			local compile = "rustc " .. shell_quote(path) .. " -o " .. shell_quote(output)
			local run

			if is_windows and is_powershell then
				run = "& " .. shell_quote(".\\" .. output)
			elseif is_windows then
				run = shell_quote(output)
			else
				run = "./" .. shell_quote(output)
			end

			command = compile_then_run(compile, run)
		end
	elseif simple[filetype] then
		local program, argv = simple[filetype][1], simple[filetype][2]
		if vim.fn.executable(program) ~= 1 then
			vim.notify(program .. " was not found on PATH.", vim.log.levels.ERROR)
			return
		end
		command = program .. " " .. (argv ~= "" and argv .. " " or "") .. shell_quote(path)
	else
		vim.notify("No runner configured for filetype: " .. filetype, vim.log.levels.WARN)
		return
	end

	command = with_directory(command, run_directory)
	require("toggleterm").exec(command)
end, {
	desc = "Save and run current file",
})

end
return M
