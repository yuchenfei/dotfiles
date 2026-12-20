-- One marker per Sidekick-created block, shared by Neovim, Rex actions and the title listener.
local M = {}
local dir = os.getenv("HOME") .. "/.cache/sidekick-rex/"

function M.tool(id)
  local file = io.open(dir .. id, "r")
  if not file then return end
  local tool = file:read("*l")
  file:close()
  return tool
end

function M.forget(id)
  os.remove(dir .. id)
end

function M.sync(sid, id, title)
  local tool = M.tool(id)
  if not tool then return end
  if title == nil then
    local ok, res = pcall(rex.call, "com.superlogical.terminal.title", { session_id = sid, block_id = id })
    if not ok or not res then return end
    title = res.title
  end
  title = (title or ""):gsub("%c", " "):match("^%s*(.-)%s*$")
  if title == "" then title = tool end
  -- Rex limits labels to 128 characters; its Lua runtime has no utf8 library.
  local count = 0
  for pos in title:gmatch("()[^\128-\191]") do
    count = count + 1
    if count > 128 then
      title = title:sub(1, pos - 1)
      break
    end
  end
  pcall(rex.session.set_block_label, { session_id = sid, block_id = id, label = title })
end

return M
