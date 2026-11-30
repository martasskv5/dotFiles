local M = {}
local uv = vim.uv or vim.loop

M.config = { poll_interval = 150, advance_delay = 900 }

local ui       = require("lazyvim-tutor.ui")
local progress = require("lazyvim-tutor.progress")
local lessons  = require("lazyvim-tutor.lessons")
local st       = require("lazyvim-tutor.state")

local state = { idx = nil, timer = nil }

local function stop_timer()
  if state.timer then
    if not state.timer:is_closing() then state.timer:stop(); state.timer:close() end
    state.timer = nil
  end
end

local function close_transient_ui()
  local transient_ft = {
    ["neo-tree"] = true, ["NvimTree"] = true, ["oil"] = true,
    ["minifiles"] = true,
  }
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    -- ADDED: Safety check for invalid windows that crashed your setup
    if not vim.api.nvim_win_is_valid(win) then goto continue end
    local buf = vim.api.nvim_win_get_buf(win)
    if not vim.api.nvim_buf_is_valid(buf) then goto continue end

    local ft  = vim.bo[buf].filetype
    local is_float = vim.api.nvim_win_get_config(win).relative ~= ""
    local is_picker = ft == "fzf"
                   or ft:find("picker", 1, true)
                   or ft:find("Picker", 1, true)
                   or ft:find("Telescope", 1, true)
    local is_explorer = transient_ft[ft] or ft:find("explorer", 1, true)
    local is_term_float = vim.bo[buf].buftype == "terminal" and is_float
    if is_picker or is_explorer or is_term_float then
      pcall(vim.api.nvim_win_close, win, true)
    end
    ::continue::
  end
end

local function advance()
  stop_timer()
  ui.hide_status()
  st.active = false

  local next_idx = (state.idx or 0) + 1
  if next_idx > #lessons.all then
    vim.notify("🎉 All lessons complete!", vim.log.levels.INFO)
    return
  end
  vim.defer_fn(function()
    pcall(close_transient_ui) -- Don't let UI cleanup crash the lesson runner
    pcall(M.run_lesson, next_idx)
  end, M.config.advance_delay)
end

local function on_success(lesson)
  progress.mark_complete(lesson.id)
  ui.flash_success()
  advance()
end

function M.run_lesson(idx)
  local lesson = lessons.all[idx]
  if not lesson then return end

  state.idx = idx
  stop_timer()
  ui.hide_status()

  local buf = vim.api.nvim_create_buf(true, false)
  vim.bo[buf].bufhidden = "wipe"

  -- FIX: Prevent E37 error if you typed something in the previous lesson
  local old_buf = vim.api.nvim_get_current_buf()
  if vim.bo[old_buf].modified then
    vim.bo[old_buf].modified = false
  end

  vim.api.nvim_win_set_buf(0, buf)
  st.buf = buf

  if lesson.setup then
    local ok, err = pcall(lesson.setup, buf)
    if not ok then
      vim.notify("Lesson setup failed: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
  end

  st.reset_seen()
  st.active = true

  ui.show_status({
    string.format("Lesson %d/%d  •  %s", idx, #lessons.all, lesson.title),
    lesson.description,
    "💡 " .. (lesson.hint or "—"),
  })

  state.timer = uv.new_timer()
  state.timer:start(M.config.poll_interval, M.config.poll_interval, vim.schedule_wrap(function()
    if not st.active or not st.buf or not vim.api.nvim_buf_is_valid(st.buf) then return end
    st.scan_all()
    local ok, done = pcall(lesson.validate, st.buf)
    if ok and done then on_success(lesson) end
  end))
end

function M.skip()
  if not state.idx then return end
  ui.flash_success()
  advance()
end

function M.menu()
  local done_count = 0
  local items = { "▶ Start from beginning", "↻ Reset progress" }
  for _, l in ipairs(lessons.all) do
    local done = progress.is_complete(l.id)
    if done then done_count = done_count + 1 end
    table.insert(items, string.format("[%s] %s — %s", done and "✓" or " ", l.category, l.title))
  end
  vim.ui.select(items, {
    prompt = string.format("LazyVim Tutor  (%d/%d complete)", done_count, #lessons.all),
  }, function(_, i)
    if not i then return end
    if i == 1 then M.run_lesson(1)
    elseif i == 2 then progress.reset(); M.menu()
    else M.run_lesson(i - 2) end
  end)
end

function M.setup()
  st.install_tracking()
  vim.api.nvim_create_user_command("LVT",      function() M.menu() end,  {})
  vim.api.nvim_create_user_command("LVTNext",  function()
    if state.idx and state.idx < #lessons.all then M.run_lesson(state.idx + 1) end
  end, {})
  vim.api.nvim_create_user_command("LVTSkip",  function() M.skip() end, {})
  vim.api.nvim_create_user_command("LVTReset", function()
    progress.reset(); vim.notify("Progress reset")
  end, {})
  vim.api.nvim_create_user_command("LVTQuit", function()
    stop_timer(); ui.hide_status(); st.active = false
  end, {})
  vim.api.nvim_create_user_command("LVTDebug", function()
    print("Windows:", vim.inspect(vim.api.nvim_list_wins()))
    print("Seen:", vim.inspect(st.seen))
  end, {})
end

return M
