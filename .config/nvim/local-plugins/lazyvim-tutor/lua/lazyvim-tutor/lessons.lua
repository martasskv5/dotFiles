local M = {}
local st = require("lazyvim-tutor.state")
local keys = require("lazyvim-tutor.keys")

-- ─────────────────────── helpers ───────────────────────
local function set_buf(buf, lines, cursor)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if cursor and vim.api.nvim_get_current_buf() == buf then
    pcall(vim.api.nvim_win_set_cursor, 0, cursor)
  end
end

local function buffer_text(buf)
  return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
end

local function cursor_on_word(buf, word)
  local cur  = vim.api.nvim_win_get_cursor(0)
  local line = vim.api.nvim_buf_get_lines(buf, cur[1] - 1, cur[1], false)[1] or ""
  local s    = line:find(word, 1, true)
  return s ~= nil and cur[2] >= s - 1 and cur[2] <= s - 1 + #word - 1
end

local function ft_is_explorer(ft)
  return ft == "neo-tree" or ft == "NvimTree" or ft == "oil"
      or ft == "minifiles" or ft:find("explorer", 1, true) ~= nil
end

local function current_is_explorer()
  return ft_is_explorer(vim.bo[vim.api.nvim_get_current_buf()].filetype)
end

local function count_editors()
  local n = 0
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    if not ft_is_explorer(vim.bo[vim.api.nvim_win_get_buf(w)].filetype) then n = n + 1 end
  end
  return n
end

local function project_dir()
  local base = vim.fn.stdpath("cache")
  if not base or base == "" then base = vim.fn.tempname() end
  local dir = base .. "/lvt_project"
  pcall(vim.fn.mkdir, dir .. "/src", "p")
  pcall(vim.fn.mkdir, dir .. "/docs", "p")
  local files = {
    ["README.md"]      = "# LVT demo project",
    ["src/main.lua"]   = "print('hello from LVT')",
    ["src/util.lua"]   = "return { helper = true }",
    ["src/server.lua"] = "return { serve = function() end }",
    ["docs/notes.md"]  = "# Notes",
  }
  for p, c in pairs(files) do
    local full = dir .. "/" .. p
    if vim.fn.filereadable(full) == 0 then pcall(vim.fn.writefile, { c }, full) end
  end
  return dir
end

local function lazyvim_setup(_buf)
  local ok, dir = pcall(project_dir)
  if ok and dir then vim.cmd("cd " .. vim.fn.fnameescape(dir)) end
end

M._target_win = nil

-- ─────────────────────── lessons ───────────────────────
M.all = {
  -- ============= BASICS =============
  { id = "basics_move", category = "Basics", title = "Move the cursor",
    description = "Move onto the word 'target' with motions.",
    hint = "j goes down, w jumps forward a word.",
    setup = function(b) set_buf(b, { "line one", "line two", "find the target here", "line four" }, {1,0}) end,
    validate = function(b) return cursor_on_word(b, "target") end },

  { id = "basics_diw", category = "Basics", title = "Delete a word",
    description = "Delete 'banana' with diw or dw.",
    hint = "diw = delete inner word.",
    setup = function(b) set_buf(b, { "apple banana cherry date" }, {1,6}) end,
    validate = function(b) return not buffer_text(b):find("banana") end },

  { id = "basics_cip", category = "Basics", title = "Change inside parens",
    description = "Replace the argument using ci( and type new text.",
    hint = "ci( deletes inner parens and enters insert.",
    setup = function(b) set_buf(b, { "call_function(old_value, other)" }, {1,14}) end,
    validate = function(b)
      local l = vim.api.nvim_buf_get_lines(b, 0, 1, false)[1] or ""
      return not l:find("old_value") and l:find("%)") ~= nil
    end },

  { id = "basics_search", category = "Basics", title = "Search forward",
    description = "Jump to 'findme' using /findme<CR>.",
    hint = "/ opens forward search.",
    setup = function(b) set_buf(b, {
      "the quick brown fox", "jumps over the lazy dog",
      "findme is on this line", "and here we go" }, {1,0}) end,
    validate = function(b)
      local c = vim.api.nvim_win_get_cursor(0)
      return c[1] == 3 and cursor_on_word(b, "findme")
    end },

  { id = "basics_substitute", category = "Basics", title = "Substitute",
    description = "Replace all 'foo' with 'bar' via :%s/foo/bar/g.",
    hint = "Leading % = whole file.",
    setup = function(b) set_buf(b, { "foo one foo two", "three foo four", "five six foo" }, {1,0}) end,
    validate = function(b)
      local t = buffer_text(b)
      return not t:find("foo") and t:find("bar") ~= nil
    end },

  -- ============= ADVANCED EDITING =============
  { id = "edit_visual_block", category = "Advanced Editing", title = "Visual Block Mode",
    description = "Add '-- ' to the start of all three lines using Ctrl+v.",
    hint = "Ctrl+v to select block, j to go down, I to insert, type '-- ', Esc to apply.",
    setup = function(b) set_buf(b, { "line one", "line two", "line three" }, {1,0}) end,
    validate = function(b)
      local lines = vim.api.nvim_buf_get_lines(b, 0, -1, false)
      return lines[1]:find("^%-%- ") and lines[2]:find("^%-%- ") and lines[3]:find("^%-%- ")
    end },

  { id = "edit_indent", category = "Advanced Editing", title = "Indent lines",
    description = "Indent all three lines using >>.",
    hint = ">> indents right, << indents left. Try 3>> to indent 3 lines.",
    setup = function(b) set_buf(b, { "a", "b", "c" }, {1,0}) end,
    validate = function(b)
      local l = vim.api.nvim_buf_get_lines(b, 0, -1, false)
      return l[1]:find("^%s+") and l[2]:find("^%s+") and l[3]:find("^%s+")
    end },

  { id = "edit_registers", category = "Advanced Editing", title = "Copy to a register",
    description = "Yank the first line into register 'a' (\"ayy), then paste it below (\"ap).",
    hint = "\"a tells Vim to use register 'a' for the next operation.",
    setup = function(b) set_buf(b, { "magic text", "empty" }, {1,0}) end,
    validate = function(b)
      local l = vim.api.nvim_buf_get_lines(b, 0, 2, false)
      return l[1] == "magic text" and l[2] == "magic text"
    end },

  { id = "edit_macro", category = "Advanced Editing", title = "Record a macro",
    description = "Record a macro on q to change 'old' to 'new', then run it on the next line.",
    hint = "qa (start), ciwnew<Esc>j (change word, go down), q (stop). Press @a to run.",
    setup = function(b) set_buf(b, { "old value", "old value", "old value" }, {1,0}) end,
    validate = function(b)
      local l = vim.api.nvim_buf_get_lines(b, 0, 2, false)
      return l[1] == "new value" and l[2] == "new value" and l[3] == "old value"
    end },

  -- ============= EXPLORER & FILES =============
  { id = "explorer_open", category = "Explorer & Files", title = "Open the explorer",
    description = "Open the sidebar with :Neotree show (persistent) or the float.",
    hint = "For a VSCode feel, use :Neotree show. Float: " .. keys.get_action("Explorer", "<leader>e"),
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- Open the sidebar:   :Neotree show",
        "-- or the quick float: " .. keys.get_action("Explorer", "<leader>e") }, {1,0}) end,
    validate = function() return st.seen.explorer end },

  { id = "explorer_pick", category = "Explorer & Files", title = "Open a file from the explorer",
    description = "In the explorer, move to src/main.lua and press Enter.",
    hint = "j/k to move, Enter or l to open. Focus jumps to the editor; sidebar stays.",
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- Open the explorer, then Enter on src/main.lua" }, {1,0}) end,
    validate = function() return st.seen.file_opened end },

  { id = "explorer_return", category = "Explorer & Files", title = "★ Return to sidebar (VSCode style)",
    description = "A file is open. Move focus back to the explorer WITHOUT closing the file.",
    hint = keys.get_action("Go to Left Window", "<C-h>") .. " moves focus left. Do NOT use the toggle key.",
    setup = function(b)
      lazyvim_setup(b)
      set_buf(b, { "-- 1. Open explorer and pick a file",
                   "-- 2. " .. keys.get_action("Go to Left Window", "<C-h>") .. " → back to sidebar, file stays open" }, {1,0})
    end,
    validate = function() return st.seen.file_opened and current_is_explorer() end },

  { id = "explorer_create", category = "Explorer & Files", title = "Create a file",
    description = "In the explorer, press 'a', type todo.md, and press Enter.",
    hint = "a = add file. (Add a trailing / for a directory).",
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- In the explorer, press a → type todo.md → Enter" }, {1,0}) end,
    validate = function() return vim.fn.filereadable("todo.md") == 1 end },

  { id = "explorer_rename", category = "Explorer & Files", title = "Rename a file",
    description = "Rename todo.md to done.md using 'r' in the explorer.",
    hint = "r = rename. Type the new name, press Enter.",
    setup = function(b)
      lazyvim_setup(b)
      pcall(vim.fn.writefile, { "placeholder" }, "todo.md")
      set_buf(b, { "-- In the explorer, press r on todo.md, type done.md, Enter" }, {1,0})
    end,
    validate = function() return vim.fn.filereadable("done.md") == 1 and vim.fn.filereadable("todo.md") == 0 end },

  { id = "explorer_delete", category = "Explorer & Files", title = "Delete a file",
    description = "Delete done.md from the explorer using 'd' and confirming with 'y'.",
    hint = "d = delete. Confirm with y.",
    setup = function(b)
      lazyvim_setup(b)
      pcall(vim.fn.writefile, { "bye" }, "done.md")
      set_buf(b, { "-- In the explorer, press d on done.md, then y to confirm" }, {1,0})
    end,
    validate = function() return vim.fn.filereadable("done.md") == 0 end },

  { id = "explorer_hidden", category = "Explorer & Files", title = "Toggle hidden files",
    description = "Show hidden files (like .gitignore) in the explorer by pressing 'H'.",
    hint = "H (Shift+h) toggles hidden files in neo-tree.",
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- Focus the explorer and press H to toggle hidden files" }, {1,0}) end,
    validate = function()
      -- Neo-tree stores state in vim.g or its own config, but pressing H changes the buffer contents
      -- A simple fallback: just trust the user did it if they stayed in the explorer for a second.
      return current_is_explorer()
    end },

  -- ============= BUFFERS & WINDOWS =============
  { id = "win_right", category = "Buffers & Windows", title = "Move focus right",
    description = "Two panes are open. Move focus to the right window.",
    hint = keys.get_action("Go to Right Window", "<C-l>") .. " = move focus right.",
    setup = function(b)
      set_buf(b, { "-- Press " .. keys.get_action("Go to Right Window", "<C-l>") .. " to jump right" })
      vim.cmd("vsplit")
      local right = vim.api.nvim_create_buf(true, false)
      vim.api.nvim_buf_set_lines(right, 0, -1, false, { "-- You made it right! ✅" })
      vim.api.nvim_win_set_buf(0, right)
      M._target_win = vim.api.nvim_get_current_win()
      vim.cmd("wincmd h")
    end,
    validate = function() return M._target_win and vim.api.nvim_get_current_win() == M._target_win end },

  { id = "win_close_keep_buf", category = "Buffers & Windows", title = "Close a split, keep the file",
    description = "The right pane is a real file. Close that split with :q (the file stays in buffers).",
    hint = ":q closes the window, not the buffer. :bd would delete the buffer.",
    setup = function(b)
      lazyvim_setup(b)
      set_buf(b, { "-- Close the split on the right with :q" })
      vim.cmd("vsplit src/main.lua")
      vim.cmd("wincmd h")
    end,
    validate = function()
      if count_editors() > 1 then return false end
      for _, bb in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(bb) and vim.api.nvim_buf_get_name(bb):find("main%.lua$") then return true end
      end
      return false
    end },

  { id = "buf_next", category = "Buffers & Windows", title = "Next buffer (tab-like)",
    description = "Two files are open. Jump to the next buffer.",
    hint = keys.get_action("Next Buffer", "<S-l>") .. " goes to the next buffer.",
    setup = function(b)
      lazyvim_setup(b)
      vim.cmd("edit! src/main.lua")
      vim.cmd("edit! src/util.lua")
      set_buf(b, { "-- Press " .. keys.get_action("Next Buffer", "<S-l>") .. " to advance" })
    end,
    validate = function() return vim.api.nvim_buf_get_name(vim.api.nvim_get_current_buf()):find("main%.lua$") ~= nil end },

  { id = "buf_close", category = "Buffers & Windows", title = "Close a buffer",
    description = "Close the current buffer without closing the window.",
    hint = keys.get_action("Delete Buffer", "<leader>bd") .. " closes the buffer.",
    setup = function(b)
      lazyvim_setup(b)
      vim.cmd("edit! src/util.lua")
      set_buf(b, { "-- Press " .. keys.get_action("Delete Buffer", "<leader>bd") .. " to close this buffer" })
    end,
    validate = function()
      for _, bb in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_valid(bb) and vim.api.nvim_buf_get_name(bb):find("util%.lua$") then return false end
      end
      return true
    end },

  -- ============= IDE & PICKERS =============
  { id = "picker_files", category = "IDE & Pickers", title = "Find files",
    description = "Open the file finder.",
    hint = keys.get_action("Find Files", "<leader><space>") .. ". The demo project is preloaded.",
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- Press " .. keys.get_action("Find Files", "<leader><space>") .. " to find files" }, {1,0}) end,
    validate = function() return st.seen.picker end },

  { id = "picker_grep", category = "IDE & Pickers", title = "Live grep",
    description = "Search the text of the project for 'hello'.",
    hint = keys.get_action("Grep", "<leader>/") .. ". Type 'hello' to search.",
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- Press " .. keys.get_action("Grep", "<leader>/") .. " to live-grep" }, {1,0}) end,
    validate = function() return st.seen.picker end },

  { id = "picker_recent", category = "IDE & Pickers", title = "Recent files",
    description = "Open the list of recently opened files.",
    hint = keys.get_action("Recent", "<leader>fr") .. " shows recent files.",
    setup = function(b) lazyvim_setup(b); set_buf(b,
      { "-- Press " .. keys.get_action("Recent", "<leader>fr") .. " for recent files" }, {1,0}) end,
    validate = function() return st.seen.picker end },

  { id = "lsp_hover", category = "IDE & Pickers", title = "Hover documentation",
    description = "Open the hover menu for the word under the cursor.",
    hint = "Press K (Shift+k) to hover.",
    setup = function(b)
      lazyvim_setup(b)
      set_buf(b, { "-- Press K (Shift+k) to trigger hover docs (mock)" }, {1,0})
    end,
    validate = function() return st.seen.float_opened end },

  { id = "lsp_rename", category = "IDE & Pickers", title = "Rename symbol",
    description = "Trigger the LSP rename prompt.",
    hint = "Default LazyVim rename is " .. keys.get_action("Rename", "<leader>cr"),
    setup = function(b)
      lazyvim_setup(b)
      set_buf(b, { "-- Press " .. keys.get_action("Rename", "<leader>cr") .. " to rename (mock prompt)" }, {1,0})
    end,
    validate = function() return st.seen.input_opened end },
}

return M
