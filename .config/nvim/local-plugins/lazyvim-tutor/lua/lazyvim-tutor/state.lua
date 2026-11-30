local M = {}

M.active = false
M.buf = nil
M.seen = {
  explorer = false,
  picker = false,
  terminal = false,
  file_opened = false,
  float_opened = false, -- NEW: For LSP Hover
  input_opened = false, -- NEW: For LSP Rename
}

function M.reset_seen()
  M.seen = {
    explorer = false, picker = false, terminal = false,
    file_opened = false, float_opened = false, input_opened = false
  }
end

local function is_explorer_ft(ft)
  return ft == "neo-tree" or ft == "NvimTree" or ft == "oil"
      or ft == "minifiles" or ft:find("explorer", 1, true)
end

local function is_picker_ft(ft)
  return ft == "fzf" or ft:find("picker", 1, true)
      or ft:find("Picker", 1, true) or ft:find("Telescope", 1, true)
end

function M.classify(buf)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  local ft = vim.bo[buf].filetype
  local bt = vim.bo[buf].buftype

  if is_explorer_ft(ft) then M.seen.explorer = true end
  if is_picker_ft(ft)   then M.seen.picker   = true end
  if bt == "terminal"   then M.seen.terminal = true end

  local name = vim.api.nvim_buf_get_name(buf)
  if M.seen.explorer and name ~= "" and bt == "" then
    M.seen.file_opened = true
  end
end

function M.scan_all()
  for _, w in ipairs(vim.api.nvim_list_wins()) do
    M.classify(vim.api.nvim_win_get_buf(w))
    -- Check for floating windows (LSP hovers, LazyVim notifications, etc.)
    local cfg = vim.api.nvim_win_get_config(w)
    if cfg.relative ~= "" and cfg.focusable == true then
      M.seen.float_opened = true
    end
  end
end

function M.install_tracking()
  local group = vim.api.nvim_create_augroup("LVTTracking", { clear = true })

  vim.api.nvim_create_autocmd({ "BufWinEnter", "BufEnter", "WinNew", "FileType" }, {
    group = group,
    callback = function(ev)
      if not M.active then return end
      local buf = ev.buf
      if not buf or buf == 0 then buf = vim.api.nvim_win_get_buf(0) end
      M.classify(buf)
    end,
  })

  -- Hook vim.ui.input to detect LSP Rename
  local orig_input = vim.ui.input
  vim.ui.input = function(opts, on_confirm)
    if M.active then M.seen.input_opened = true end
    return orig_input(opts, on_confirm)
  end
end

return M
