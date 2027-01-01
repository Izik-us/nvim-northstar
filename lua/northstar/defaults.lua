return {
  profile = "developer",
  features = {
    developer = true,
    nsoh = true,
    runner = true,
    themes = true,
    markdown = true,
    scientific = false,
    projects = true,
  },
  ui = { theme = "tokyonight-moon", transparent = true },
  nsoh = {
    command = { "nsoh" },
    keymaps = true,
    selection_limit = 1500,
    require_saved_buffer = true,
    panel_width = 0.24,
    panel_style = "split",
    float_width = 0.8,
    float_height = 0.75,
    -- What the agent may do inside your editor (run commands, Lua, shells,
    -- overwrite buffers): "confirm", "allow" or "deny".
    editor_access = "confirm",
  },
  debug = {
    persist_breakpoints = true,
    virtual_text = true,
    auto_open_ui = true,
    auto_close_ui = true,
    install_adapters = true,
    native_backend = "codelldb", -- "codelldb", "lldb-dap" or "gdb"
  },
  projects = { roots = {} }, -- e.g. { { "~/code", 2 } }
  autosave = { enabled = true, delay = 1000 },
  notifications = { enabled = true, when = "unfocused" },
}
