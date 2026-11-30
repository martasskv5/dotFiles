local M = {}
local path = vim.fn.stdpath("state") .. "/lazyvim_tutor_progress.json"

function M.load()
  local f = io.open(path, "r")
  if not f then return { completed = {} } end
  local data = f:read("*a"); f:close()
  local ok, decoded = pcall(vim.json.decode, data)
  if ok and type(decoded) == "table" and type(decoded.completed) == "table" then
    return decoded
  end
  return { completed = {} }
end

function M.save(data)
  local f = io.open(path, "w")
  if not f then return end
  f:write(vim.json.encode(data)); f:close()
end

function M.mark_complete(id)
  local d = M.load(); d.completed[id] = os.time(); M.save(d)
end

function M.is_complete(id)
  return M.load().completed[id] ~= nil
end

function M.reset()
  os.remove(path)
end

return M
