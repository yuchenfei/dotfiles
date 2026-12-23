local M = {}
local api = vim.api
local root = vim.fn.expand('~/Knowledge')
-- Cancelled/read-only proposals never call back. Bound outstanding requests.
local pending = {}
local serial = 0
local alias

-- Share one socket alias across requests, including those sent to a reused Pi session.
local function callback(socket)
  if alias then return alias end
  local dir = vim.fn.expand('~/.cache/nvim-notes')
  local key = vim.fn.sha256(socket .. vim.uv.hrtime()):sub(1, 8)
  local path = dir .. '/' .. key
  local ok = pcall(vim.fn.mkdir, dir, 'p', 448)
  if not ok or not vim.uv.fs_symlink(socket, path) then return socket end
  alias = key
  api.nvim_create_autocmd('VimLeavePre', {
    once = true,
    callback = function() vim.uv.fs_unlink(path) end,
  })
  return key
end

function M.request(target, selected)
  local msg = '/skill:organize ' .. target
  local socket = vim.v.servername
  if not socket:match('^/[%w_./%-]+$') then
    vim.notify('No compatible Neovim socket; sync moved notes manually', vim.log.levels.WARN)
    return msg
  end
  serial = serial + 1
  pending[serial - 64] = nil
  pending[serial] = selected or target
  return msg .. ' --nvim ' .. callback(socket) .. '#' .. serial
end

local function note(rel)
  assert(
    rel:match('%.md$') and not rel:match('^/') and not rel:find('%.%.') and not rel:find('%c'),
    'Invalid note path'
  )
  local path = root .. '/' .. rel
  assert(vim.fs.normalize(path) == path, 'Non-canonical note path')
  return path
end

local function loaded(path)
  local buf = vim.fn.bufnr(path)
  if buf > 0 and api.nvim_buf_is_loaded(buf) and api.nvim_buf_get_name(buf) == path then return buf end
end

local function clean(buf)
  if not vim.bo[buf].modified then return true end
  vim.notify('Local edits kept; review before saving: ' .. api.nvim_buf_get_name(buf), vim.log.levels.WARN)
  return false
end

local function move(buf, path)
  if not clean(buf) then return end
  local wins = vim.fn.win_findbuf(buf)
  if #wins > 0 then
    local dest = vim.fn.bufadd(path)
    vim.fn.bufload(dest)
    if not api.nvim_buf_is_loaded(dest) or not clean(dest) then return end
    vim.bo[dest].buflisted = true
    for _, win in ipairs(wins) do
      if api.nvim_win_get_buf(win) == buf and clean(buf) then api.nvim_win_set_buf(win, dest) end
    end
  end
  if api.nvim_buf_is_valid(buf) and #vim.fn.win_findbuf(buf) == 0 and clean(buf) then
    api.nvim_buf_delete(buf, { force = false })
  end
end

function M.apply(id, changes)
  local target = assert(pending[id], 'Unknown or completed organize request')
  local moves, refresh = {}, {}
  for _, change in ipairs(changes) do
    local from, to = change:match('^([^=]+)=(.+)$')
    local dest = note(to or change)
    assert(vim.uv.fs_realpath(dest) == dest and vim.fn.filereadable(dest) == 1, 'Missing or external note: ' .. dest)
    refresh[dest] = true
    if from then
      local selected = type(target) == 'table' and vim.tbl_contains(target, from)
      assert(selected or from == target or (target == 'inbox' and from:match('^inbox/[^/]+%.md$')), 'Unexpected source')
      local old = note(from)
      local stat, _, code = vim.uv.fs_lstat(old)
      assert(not stat and code == 'ENOENT', 'Source not removed: ' .. old)
      moves[old] = dest
    end
  end
  pending[id] = nil
  for path in pairs(refresh) do
    local buf = loaded(path)
    if buf and clean(buf) then vim.cmd.checktime(buf) end
  end
  for old, dest in pairs(moves) do
    local buf = loaded(old)
    if buf then move(buf, dest) end
  end
  return true
end

return M
