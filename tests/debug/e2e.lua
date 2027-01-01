-- Real debug sessions through Northstar's own adapter definitions.
--   nvim --headless "+luafile tests/debug/e2e.lua"
-- Languages whose adapter is missing are reported as SKIP.
require("lazy").load({ plugins = { "nvim-dap" } })
local dap = require("dap")
local debugger = require("northstar.features.debug")
local work = vim.fn.tempname()
local only = vim.env.NORTHSTAR_E2E_ONLY

local cases = {
  { name = "python", file = "main.py", line = 3, config = "Python: current file",
    ready = function() return require("northstar.features.debug.python").available() end,
    source = { "def add(a, b):", "    total = a + b", "    return total", "", "print(add(2, 3))" } },
  { name = "c", file = "main.c", line = 3, config = "Build and debug current file", native = true,
    source = { "#include <stdio.h>", "static int add(int a, int b) { int total = a + b;", "  return total; }",
      "int main(void) { printf(\"%d\\n\", add(2, 3)); return 0; }" } },
  { name = "cpp", file = "main.cpp", line = 3, config = "Build and debug current file", native = true,
    source = { "#include <cstdio>", "static int add(int a, int b) { int total = a + b;", "  return total; }",
      "int main() { std::printf(\"%d\\n\", add(2, 3)); return 0; }" } },
  { name = "rust", file = "main.rs", line = 3, config = "Rust: build and debug", native = true, needs = "rustc",
    source = { "fn add(a: i32, b: i32) -> i32 {", "    let total = a + b;", "    println!(\"sum {}\", total);", "    total }",
      "fn main() { println!(\"{}\", add(2, 3)); }" } },
  { name = "go", file = "main.go", line = 7, config = "Go: debug package", needs = "go",
    ready = function() return require("northstar.features.debug.go").available() end,
    source = { "package main", "", "import \"fmt\"", "", "func add(a, b int) int {", "\ttotal := a + b",
      "\treturn total", "}", "", "func main() { fmt.Println(add(2, 3)) }" } },
  { name = "javascript", file = "main.js", line = 3, config = "Node: current file", needs = "node",
    ready = function() return require("northstar.features.debug.javascript").available() end,
    source = { "function add(a, b) {", "  const total = a + b;", "  return total;", "}", "console.log(add(2, 3));" } },
  { name = "typescript", file = "main.ts", line = 3, config = "TypeScript: current file (tsx)", needs = "tsx",
    ready = function() return require("northstar.features.debug.javascript").available() end,
    source = { "function add(a: number, b: number): number {", "  const total: number = a + b;", "  console.log(total);", "  return total;",
      "}", "console.log(add(2, 3));" } },
}

local failed = 0
local function report(status, name, detail)
  io.stdout:write(string.format("%-4s %-22s %s\n", status, name, detail or ""))
  if status == "FAIL" then failed = failed + 1 end
end

local function run(case, label)
  local dir = vim.fs.joinpath(work, label)
  vim.fn.mkdir(dir, "p")
  local path = vim.fs.joinpath(dir, case.file)
  vim.fn.writefile(case.source, path)
  vim.cmd.cd(dir)
  vim.cmd.edit(path)
  local filetype = vim.bo.filetype
  vim.api.nvim_win_set_cursor(0, { case.line, 0 })
  dap.clear_breakpoints()
  dap.set_breakpoint()

  local stopped, terminated
  -- Accept the stop at our line; an adapter may pause elsewhere on the way.
  local seen_line
  dap.listeners.after.event_stopped.e2e = function(session, body)
    session:request("stackTrace", { threadId = body.threadId, levels = 1 }, function(e, response)
      seen_line = not e and response.stackFrames[1] and response.stackFrames[1].line
      if seen_line == case.line then stopped = { session = session, body = body } end
    end)
  end
  dap.listeners.after.event_terminated.e2e = function() terminated = true end

  local config
  for _, candidate in ipairs(dap.configurations[filetype] or {}) do
    if candidate.name == case.config then config = candidate end
  end
  if not config then return report("FAIL", label, "no configuration " .. case.config) end
  dap.run(config)
  if not vim.wait(90000, function() return stopped ~= nil or terminated end, 50) or not stopped then
    dap.terminate()
    return report("FAIL", label, "never stopped at the breakpoint (last line " .. tostring(seen_line) .. ")")
  end

  local session = stopped.session
  local value, line, err
  local done = false
  session:request("stackTrace", { threadId = stopped.body.threadId }, function(e, response)
    if e then err, done = e.message, true return end
    local frame = response.stackFrames[1]
    line = frame.line
    session:request("evaluate", { expression = "total", frameId = frame.id, context = "watch" }, function(e2, result)
      err = e2 and e2.message
      value = result and result.result
      done = true
    end)
  end)
  vim.wait(20000, function() return done end, 50)
  if line == case.line and tostring(value):find("5") then
    report("PASS", label, ("stopped at line %d, total = %s"):format(line, value))
  else
    report("FAIL", label, ("line=%s total=%s %s"):format(tostring(line), tostring(value), err or ""))
  end
  dap.continue()
  vim.wait(20000, function() return terminated end, 50)
  if dap.session() then dap.terminate() end
  vim.wait(5000, function() return dap.session() == nil end, 50)
  pcall(vim.cmd, "silent! %bwipeout!")
end

for _, case in ipairs(cases) do
  if not only or only == case.name then
    if case.needs and vim.fn.executable(case.needs) ~= 1 then
      report("SKIP", case.name, case.needs .. " not found")
    elseif case.native then
      -- Exercise every native backend present, not just the preferred one.
      local native = require("northstar.features.debug.native")
      local original = native.backend
      local tried = {}
      for _, wanted in ipairs({ "codelldb", "lldb-dap", "gdb" }) do
        if original(wanted) == wanted then
          tried[#tried + 1] = wanted
          native.backend = function() return original(wanted) end
          local ok, err = pcall(run, case, case.name .. "-" .. wanted)
          if not ok then report("FAIL", case.name .. "-" .. wanted, tostring(err)) end
        end
      end
      native.backend = original
      if #tried == 0 then report("SKIP", case.name, "no native debugger") end
    elseif case.ready and not case.ready() then
      report("SKIP", case.name, "adapter not installed")
    else
      local ok, err = pcall(run, case, case.name)
      if not ok then report("FAIL", case.name, tostring(err)) end
    end
  end
end
io.stdout:write(failed == 0 and "debug e2e: no failures\n" or ("debug e2e: " .. failed .. " failure(s)\n"))
vim.cmd(failed == 0 and "qa!" or "cq!")
