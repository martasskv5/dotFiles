local M = {}
local ns = vim.api.nvim_create_namespace("lvt")
local win, buf

local function dims(lines)
  local w = 0
  for _, l in ipairs(lines) do w = math.max(w, vim.fn.strdisplaywidth(l)) end
  return math.min(w + 4, vim.o.columns - 4), #lines
end

local function win_cfg(width, height, border_title)
  local cfg = {
    relative = "editor",
    width    = width,
    height   = height,
    anchor   = "SE",
    row      = vim.o.lines - 3,
    col      = vim.o.columns - 2,
    style    = "minimal",
    border   = "rounded",
    focusable = false,
  }
  if border_title then
    cfg.title = border_title
    cfg.title_pos = "center"
  end
  return cfg
end

function M.show_status(lines)
  local w, h = dims(lines)
  if win and vim.api.nvim_win_is_valid(win) then
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_win_set_config(win, win_cfg(w, h))
  else
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    win = vim.api.nvim_open_win(buf, false, win_cfg(w, h))
    vim.wo[win].winblend = 8
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  vim.api.nvim_buf_add_highlight(buf, ns, "Title",   0, 0, -1)
  if #lines >= 3 then
    vim.api.nvim_buf_add_highlight(buf, ns, "Comment", #lines - 1, 0, -1)
  end
end

function M.flash_success()
  if not (win and vim.api.nvim_win_is_valid(win)) then return end
  local h = vim.api.nvim_win_get_height(win)
  local w = vim.api.nvim_win_get_width(win)
  vim.api.nvim_win_set_config(win, win_cfg(w, h, " ✅ "))
end

function M.hide_status()
  if win and vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_close(win, true)
  end
  win, buf = nil, nil
end

return M
