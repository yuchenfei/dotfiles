-- ~/.config/rex/auto-session-name.lua
-- 临时配置：Rex 1.0.1 尚未启用 init.lua 中的 rex.on 事件监听
-- （`rex config check` 提示：Handlers in init.lua run from a later version of Rex）。
-- 当前通过 `rex do --all` + launchd 常驻运行；待后续版本支持 init.lua 的 rex.on 后，
-- 可直接 require 到 init.lua 并移除 rex.nix 中对应的 launchd agent。

local HOME = os.getenv("HOME") or ""

-- 手动目录映射（支持精确匹配与子目录前缀匹配，按路径长度降序优先）
---@type table<string, string>
local DIR_MAPPINGS = {
  ["~/Knowledge"] = "knowledge",
  ["~/.dotfiles"] = "config",
}

-- 多 window 的 session 默认跳过自动改名，避免覆盖多项目共享会话
local SKIP_MULTI_WINDOW = true

local function normalize_path(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end
  if HOME ~= "" then
    if path == "~" then
      path = HOME
    elseif path:sub(1, 2) == "~/" then
      path = HOME .. path:sub(2)
    end
  end
  if #path > 1 then
    path = path:gsub("/+$", "")
  end
  return path
end

local function decode_pwd(raw)
  if type(raw) ~= "string" or raw == "" then
    return nil
  end
  local path = raw
  if path:sub(1, 7) == "file://" then
    path = path:gsub("^file://[^/]*", "")
    path = path:gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
  end
  return normalize_path(path)
end

---@type { prefix: string, label: string }[]
local sorted_mappings = {}
for raw_path, label in pairs(DIR_MAPPINGS) do
  local norm = normalize_path(raw_path)
  if norm and label ~= "" then
    table.insert(sorted_mappings, { prefix = norm, label = label })
  end
end
table.sort(sorted_mappings, function(a, b)
  return #a.prefix > #b.prefix
end)

local function is_git_root(dir)
  local head = io.open(dir .. "/.git/HEAD", "r")
  if head then
    head:close()
    return true
  end
  local dotgit = io.open(dir .. "/.git", "r")
  if dotgit then
    local first_line = dotgit:read("*l")
    dotgit:close()
    if type(first_line) == "string" and first_line:sub(1, 7) == "gitdir:" then
      return true
    end
  end
  return false
end

local function find_git_project_name(path)
  local dir = path
  while dir and dir ~= "" and dir ~= "/" and dir ~= HOME do
    if is_git_root(dir) then
      return dir:match("([^/]+)$")
    end
    local parent = dir:match("^(.*)/[^/]+$")
    if not parent or parent == dir then
      break
    end
    dir = parent
  end
  return nil
end

local function resolve_session_name(raw_pwd)
  local path = decode_pwd(raw_pwd)
  if not path then
    return nil
  end
  for _, entry in ipairs(sorted_mappings) do
    local prefix = entry.prefix
    if path == prefix or path:sub(1, #prefix + 1) == prefix .. "/" then
      return entry.label
    end
  end
  return find_git_project_name(path)
end

local function should_skip_for_view(view, block_id)
  if not view then
    return true
  end
  local windows = view.windows or {}
  if SKIP_MULTI_WINDOW and #windows > 1 then
    return true
  end
  if not block_id then
    return false
  end
  for _, win in ipairs(windows) do
    for _, layer in ipairs(win.layers or {}) do
      for _, blk in ipairs(layer.blocks or {}) do
        if blk.block_id == block_id then
          if layer.kind == "floating" then
            return true
          end
          if type(blk.label) == "string" and blk.label:sub(1, 6) == "popup:" then
            return true
          end
          return false
        end
      end
    end
  end
  return false
end

local sidekick = dofile(HOME .. "/.config/rex/sidekick.lua")

rex.on("terminal.title_changed", function(ctx, ev)
  local sid, bid = ctx.session_id or ev.session_id, ctx.block_id or ev.block_id
  if sid and bid then sidekick.sync(sid, bid, ev.title) end
end)

rex.on("block_closed", function(ctx, ev)
  local bid = ev.block_id or ctx.block_id
  if bid then sidekick.forget(bid) end
end)

---@class AutoNameSessionState
---@field label string
---@field locked boolean
---@field pending_label? string

---@type table<string, AutoNameSessionState>
local sessions = {}

-- 启动时记录已有 session 并默认锁定，避免改动当前已命名会话
local list_res = rex.call("session.list", {})
if list_res and list_res.sessions then
  for _, s in ipairs(list_res.sessions) do
    sessions[s.session_id] = {
      label = s.label,
      locked = true,
    }
  end
end

rex.on("session_created", function(_, ev)
  if ev.session and ev.session.session_id then
    sessions[ev.session.session_id] = {
      label = ev.session.label or "",
      locked = false,
    }
  end
end)

rex.on("session_destroyed", function(_, ev)
  if ev.session_id then
    sessions[ev.session_id] = nil
  end
end)

rex.on("session_label_changed", function(ctx, ev)
  local sid = ctx.session_id or ev.session_id
  if not sid then
    return
  end
  local st = sessions[sid]
  if not st then
    sessions[sid] = { label = ev.label, locked = true }
    return
  end
  if st.pending_label and st.pending_label == ev.label then
    st.pending_label = nil
    st.label = ev.label
    return
  end
  -- 非本脚本发起的改名视为手动命名，后续不再覆盖
  st.pending_label = nil
  st.label = ev.label
  st.locked = true
end)

rex.on("terminal.pwd_changed", function(ctx, ev)
  local sid = ctx.session_id or ev.session_id
  local bid = ctx.block_id or ev.block_id
  if not sid or not ev.pwd then
    return
  end

  local st = sessions[sid]
  if not st then
    st = { label = "", locked = false }
    sessions[sid] = st
  end
  if st.locked then
    return
  end

  local target = resolve_session_name(ev.pwd)
  if not target or st.label == target then
    return
  end

  local ok_view, view = pcall(rex.session.view, { session_id = sid })
  if not ok_view or should_skip_for_view(view, bid) then
    return
  end

  st.pending_label = target
  local ok_set = pcall(rex.session.set_label, {
    session_id = sid,
    label = target,
  })
  if ok_set then
    st.label = target
  else
    st.pending_label = nil
  end
end)
