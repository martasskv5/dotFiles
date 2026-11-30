local M = {}

-- Get the actual leader key (usually Space)
local function get_leader()
  local l = vim.g.mapleader or "\\"
  if l == " " then return "Space" end
  return l
end

-- Format raw Vim notation into human-readable text
function M.fmt(str)
  if not str then return "" end
  local leader = get_leader()

  str = str:gsub("<[lL]eader>", leader)
  str = str:gsub("<[cC]%-(.-)>", function(c) return "Ctrl+" .. c:upper() end)
  str = str:gsub("<[sS]%-(.-)>", function(c) return "Shift+" .. c:upper() end)
  str = str:gsub("<[aA]%-(.-)>", function(c) return "Alt+" .. c:upper() end)

  str = str:gsub("<CR>", "Enter")
  str = str:gsub("<Space>", "Space")
  str = str:gsub("<Esc>", "Esc")
  str = str:gsub("<Tab>", "Tab")

  return str
end

-- Search actual LazyVim keymaps for a matching description
function M.get_action(action_desc, default_key)
  local maps = vim.api.nvim_get_keymap("n")
  for _, m in ipairs(maps) do
    if m.desc and m.desc:lower():find(action_desc:lower(), 1, true) then
      if type(m.lhs) == "string" then
        return M.fmt(m.lhs)
      end
    end
  end
  -- Fallback to the default if not found in config
  return M.fmt(default_key)
end

return M
