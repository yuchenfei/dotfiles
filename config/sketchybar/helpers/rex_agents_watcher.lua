-- Event-driven watcher for Rex agent program_status across all sessions.
-- Run via: rex do --all --autostart=false "$CONFIG_DIR/helpers/rex_agents_watcher.lua"

local STATE_FILE = os.getenv("REX_AGENTS_STATE_FILE") or "/tmp/rex-agents.tsv"
local TMP_FILE = STATE_FILE .. ".tmp"

-- Cross-block display / sort priority (attention-needing panes first).
local STATE_RANK = {
  blocked = 1,
  error = 2,
  done = 3,
  working = 4,
  idle = 5,
}

-- Intra-block fallback priority when no root record exists: active states beat terminal ones.
local RECORD_RANK = {
  blocked = 1,
  working = 2,
  error = 3,
  done = 4,
  idle = 5,
}

local sessions = {}
local blocks = {}
local last_payload = nil

local function sanitize(s)
  if type(s) ~= "string" then
    return ""
  end
  return (s:gsub("[\t\r\n]+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function normalize_state(state)
  return STATE_RANK[state] and state or "idle"
end

local function is_newer(a, b)
  local ta = type(a.updated_at) == "string" and a.updated_at or ""
  local tb = type(b.updated_at) == "string" and b.updated_at or ""
  if ta ~= tb then
    return ta > tb
  end
  return (a.id or "") < (b.id or "")
end

local function pick_latest_by_state(records, target_state)
  local chosen = nil
  for _, rec in pairs(records) do
    if normalize_state(rec.state) == target_state then
      if not chosen or is_newer(rec, chosen) then
        chosen = rec
      end
    end
  end
  return chosen
end

local function best_record(records)
  local root = records[""]
  if root then
    local root_state = normalize_state(root.state)
    if root_state == "blocked" then
      return STATE_RANK.blocked, root
    end
    local blocked_child = pick_latest_by_state(records, "blocked")
    if blocked_child then
      return STATE_RANK.blocked, blocked_child
    end
    if root_state == "working" then
      return STATE_RANK.working, root
    end
    local working_child = pick_latest_by_state(records, "working")
    if working_child then
      return STATE_RANK.working, working_child
    end
    return STATE_RANK[root_state], root
  end

  local best_rec_rank = nil
  local best = nil
  for _, rec in pairs(records) do
    local state = normalize_state(rec.state)
    local rec_rank = RECORD_RANK[state] or 5
    if not best_rec_rank or rec_rank < best_rec_rank or (rec_rank == best_rec_rank and is_newer(rec, best)) then
      best_rec_rank = rec_rank
      best = rec
    end
  end
  if not best then
    return nil, nil
  end
  return STATE_RANK[normalize_state(best.state)], best
end

local function find_block_meta(sid, bid)
  local ok_view, view = pcall(rex.session.view, { session_id = sid })
  if not ok_view or type(view) ~= "table" then
    return nil
  end
  for _, win in ipairs(view.windows or {}) do
    for _, layer in ipairs(win.layers or {}) do
      for _, blk in ipairs(layer.blocks or {}) do
        if blk.block_id == bid then
          return {
            window_id = win.window_id or "",
            layer_id = layer.layer_id or "",
            layer_kind = layer.kind or "",
            layer_state = layer.state or "",
          }
        end
      end
    end
  end
  return nil
end

local function emit_snapshot()
  local counts = { blocked = 0, error = 0, done = 0, working = 0, idle = 0 }
  local agents = {}

  for bid, entry in pairs(blocks) do
    local rank, rec = best_record(entry.records)
    if rank and rec then
      local state = STATE_RANK[rec.state] and rec.state or "idle"
      counts[state] = counts[state] + 1
      local slabel = sessions[entry.session_id]
      if not slabel or slabel == "" then
        slabel = entry.session_id:sub(1, 16)
      end
      agents[#agents + 1] = {
        rank = rank,
        state = state,
        session_label = sanitize(slabel),
        app = sanitize(rec.effective_app or rec.app or "agent"),
        msg = sanitize(rec.msg or ""),
        session_id = entry.session_id or "",
        window_id = entry.window_id or "",
        block_id = bid,
        layer_id = entry.layer_id or "",
        layer_kind = entry.layer_kind or "",
        layer_state = entry.layer_state or "",
      }
    end
  end

  table.sort(agents, function(a, b)
    if a.rank ~= b.rank then
      return a.rank < b.rank
    end
    if a.session_label ~= b.session_label then
      return a.session_label < b.session_label
    end
    if a.app ~= b.app then
      return a.app < b.app
    end
    return a.block_id < b.block_id
  end)

  local lines = {
    table.concat({
      "COUNTS",
      tostring(counts.blocked),
      tostring(counts.error),
      tostring(counts.done),
      tostring(counts.working),
      tostring(counts.idle),
    }, "\t"),
  }

  for _, a in ipairs(agents) do
    lines[#lines + 1] = table.concat({
      "AGENT",
      a.state,
      a.session_label,
      a.app,
      a.msg,
      a.session_id,
      a.window_id,
      a.block_id,
      a.layer_id,
      a.layer_kind,
      a.layer_state,
    }, "\t")
  end

  local payload = table.concat(lines, "\n") .. "\n"
  if payload == last_payload then
    return
  end
  last_payload = payload

  local f = io.open(TMP_FILE, "w")
  if f then
    f:write(payload)
    f:close()
    os.rename(TMP_FILE, STATE_FILE)
    pcall(rex.exec, { "sketchybar", "--trigger", "rex_agents_changed" })
  end
end

local function bootstrap()
  pcall(rex.call, "session.attach_all", { event_scope = "all" })
  local ok_list, list_res = pcall(rex.call, "session.list", {})
  if not ok_list or type(list_res) ~= "table" then
    emit_snapshot()
    return
  end

  for _, sess in ipairs(list_res.sessions or {}) do
    sessions[sess.session_id] = sess.label or ""
    local ok_view, view = pcall(rex.session.view, { session_id = sess.session_id })
    if ok_view and type(view) == "table" then
      for _, win in ipairs(view.windows or {}) do
        for _, layer in ipairs(win.layers or {}) do
          for _, blk in ipairs(layer.blocks or {}) do
            local ok_st, st = pcall(rex.call, "com.superlogical.terminal.program_status", {
              session_id = sess.session_id,
              block_id = blk.block_id,
            })
            if ok_st and type(st) == "table" and type(st.records) == "table" and #st.records > 0 then
              local recs = {}
              for _, rec in ipairs(st.records) do
                recs[rec.id or ""] = rec
              end
              blocks[blk.block_id] = {
                session_id = sess.session_id,
                window_id = win.window_id or "",
                layer_id = layer.layer_id or "",
                layer_kind = layer.kind or "",
                layer_state = layer.state or "",
                records = recs,
              }
            end
          end
        end
      end
    end
  end

  emit_snapshot()
end

bootstrap()

rex.on("session_created", function(_, ev)
  if ev.session and ev.session.session_id then
    sessions[ev.session.session_id] = ev.session.label or ""
  end
end)

rex.on("session_label_changed", function(ctx, ev)
  local sid = ctx.session_id or ev.session_id
  if not sid then
    return
  end
  sessions[sid] = ev.label or ""
  for _, entry in pairs(blocks) do
    if entry.session_id == sid then
      emit_snapshot()
      return
    end
  end
end)

rex.on("session_destroyed", function(_, ev)
  local sid = ev.session_id
  if not sid then
    return
  end
  sessions[sid] = nil
  local changed = false
  for bid, entry in pairs(blocks) do
    if entry.session_id == sid then
      blocks[bid] = nil
      changed = true
    end
  end
  if changed then
    emit_snapshot()
  end
end)

rex.on("window_closed", function(_, ev)
  local wid = ev.window_id
  if not wid then
    return
  end
  local changed = false
  for bid, entry in pairs(blocks) do
    if entry.window_id == wid then
      blocks[bid] = nil
      changed = true
    end
  end
  if changed then
    emit_snapshot()
  end
end)

rex.on("block_closed", function(ctx, ev)
  local bid = ev.block_id or ctx.block_id
  if bid and blocks[bid] then
    blocks[bid] = nil
    emit_snapshot()
  end
end)

rex.on("terminal.program_status_changed", function(ctx, ev)
  local sid = ctx.session_id or ev.session_id
  local bid = ctx.block_id or ev.block_id
  if not sid or not bid or type(ev.record) ~= "table" then
    return
  end

  local entry = blocks[bid]
  if not entry then
    local meta = find_block_meta(sid, bid) or {}
    entry = {
      session_id = sid,
      window_id = meta.window_id or "",
      layer_id = meta.layer_id or "",
      layer_kind = meta.layer_kind or "",
      layer_state = meta.layer_state or "",
      records = {},
    }
    blocks[bid] = entry
  end

  if not sessions[sid] then
    local ok_list, list_res = pcall(rex.call, "session.list", {})
    if ok_list and type(list_res) == "table" then
      for _, sess in ipairs(list_res.sessions or {}) do
        sessions[sess.session_id] = sess.label or ""
      end
    end
  end

  entry.records[ev.id or ""] = ev.record
  emit_snapshot()
end)

rex.on("terminal.program_status_removed", function(ctx, ev)
  local bid = ctx.block_id or ev.block_id
  local entry = bid and blocks[bid]
  if not entry then
    return
  end

  for _, id in ipairs(ev.ids or {}) do
    entry.records[id] = nil
  end
  if next(entry.records) == nil then
    blocks[bid] = nil
  end
  emit_snapshot()
end)
