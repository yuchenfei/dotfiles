-- ~/.config/rex/init.lua
-- Floating toggle popups (lazygit / yazi / terminal) with background state preservation.
-- Toggle shortcut minimizes/restores the floating layer; exiting the program/shell closes it.

local POPUP_BOUNDS = { 0.06, 0.06, 0.88, 0.88 }

local function decode_file_url(raw)
  if type(raw) ~= "string" or raw == "" then
    return nil
  end
  local path = raw:gsub("^file://[^/]*", "")
  path = path:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
  return path ~= "" and path or nil
end

local function focused_cwd(ctx)
  if not ctx.block_id then
    return nil
  end
  local ok, res = pcall(rex.call, "com.superlogical.terminal.pwd", {
    session_id = ctx.session_id,
    block_id = ctx.block_id,
  })
  if ok and type(res) == "table" and res.pwd then
    local path = decode_file_url(res.pwd)
    if path then
      return path
    end
  end
  local ok_proc, proc = pcall(rex.call, "com.superlogical.terminal.process", {
    session_id = ctx.session_id,
    block_id = ctx.block_id,
  })
  if ok_proc and type(proc) == "table" then
    local fg_cwd = type(proc.foreground) == "table" and proc.foreground.cwd or nil
    if type(fg_cwd) == "string" and fg_cwd ~= "" then
      return fg_cwd
    end
    local child_cwd = type(proc.child) == "table" and proc.child.cwd or nil
    if type(child_cwd) == "string" and child_cwd ~= "" then
      return child_cwd
    end
  end
  return nil
end

local function find_target_window(view, ctx)
  if not view or not view.windows then
    return nil
  end
  if ctx.block_id then
    for _, win in ipairs(view.windows) do
      for _, layer in ipairs(win.layers or {}) do
        for _, blk in ipairs(layer.blocks or {}) do
          if blk.block_id == ctx.block_id then
            return win
          end
        end
      end
    end
  end
  local active_id = ctx.window_id or view.active_window_id
  for _, win in ipairs(view.windows) do
    if win.window_id == active_id then
      return win
    end
  end
  return view.windows[1]
end

local function find_popup_layer(win, label)
  for _, layer in ipairs(win.layers or {}) do
    if layer.kind == "floating" then
      for _, blk in ipairs(layer.blocks or {}) do
        if blk.label == label then
          return layer
        end
      end
    end
  end
  return nil
end

local function layer_has_block(layer, block_id)
  if not block_id then
    return false
  end
  for _, blk in ipairs(layer.blocks or {}) do
    if blk.block_id == block_id then
      return true
    end
  end
  return false
end

local function register_toggle_popup(spec)
  rex.action{
    name = spec.name,
    title = spec.title,
    description = spec.description,
    category = "Popup",
    run = function(ctx)
      local view = rex.session.view{ session_id = ctx.session_id }
      local win = find_target_window(view, ctx)
      if not win then
        return
      end

      local layer = find_popup_layer(win, spec.label)
      if layer then
        local is_minimized = (layer.state == "minimized")
        local is_focused = layer_has_block(layer, ctx.block_id)
        if is_minimized or (ctx.block_id and not is_focused) then
          rex.session.set_layer_state{
            session_id = ctx.session_id,
            layer_id = layer.layer_id,
            state = "normal",
            focus = true,
          }
        else
          rex.session.set_layer_state{
            session_id = ctx.session_id,
            layer_id = layer.layer_id,
            state = "minimized",
          }
        end
        return
      end

      local options = {
        command = spec.command,
        exit = { on_completion = true },
      }
      local cwd = focused_cwd(ctx)
      if cwd then
        options.cwd = cwd
      end

      rex.session.new_layer{
        session_id = ctx.session_id,
        window_id = win.window_id,
        bounds = spec.bounds or POPUP_BOUNDS,
        focus = true,
        layout = {
          block = {
            flavor = "com.superlogical.terminal.shell",
            label = spec.label,
            options = options,
          },
        },
      }
    end,
  }

  if spec.key then
    rex.bind(spec.key, spec.name)
  end
end

register_toggle_popup{
  name = "toggle_lazygit",
  title = "Toggle Lazygit",
  description = "Toggle a floating lazygit popup in the current window",
  label = "popup:lazygit",
  command = { "lazygit" },
  key = "cmd+ctrl+g",
}

register_toggle_popup{
  name = "toggle_yazi",
  title = "Toggle Yazi",
  description = "Toggle a floating yazi popup in the current window",
  label = "popup:yazi",
  command = { "yazi" },
  key = "cmd+ctrl+y",
}

register_toggle_popup{
  name = "toggle_terminal",
  title = "Toggle Terminal",
  description = "Toggle a floating terminal popup in the current window",
  label = "popup:terminal",
  key = "cmd+ctrl+t",
}

-- Minimize Sidekick to Rex's floating shelf; restore beside the editor.
local sidekick = dofile(os.getenv("HOME") .. "/.config/rex/sidekick.lua")

local last_sidekick = {}

local function find_block_by_id(blocks, block_id)
  if not block_id then
    return nil
  end
  for _, blk in ipairs(blocks) do
    if blk.block_id == block_id then
      return blk
    end
  end
  return nil
end

local function find_fallback_anchor(view, ctx, target_id)
  local win = find_target_window(view, ctx)
  if not win then
    return nil
  end
  for _, layer in ipairs(win.layers or {}) do
    if layer.kind ~= "floating" then
      for _, blk in ipairs(layer.blocks or {}) do
        if blk.block_id ~= target_id then
          return blk.block_id
        end
      end
    end
  end
  return nil
end

local toggle_sidekick = {
  name = "toggle_sidekick",
  title = "Toggle Sidekick AI Split",
  description = "Minimize or restore a Sidekick AI split pane beside the editor",
  category = "Sidekick",
  args = {
    block_id = "string?",
    anchor_block_id = "string?",
    direction = "string?",
    ratio = "number?",
    focus = "boolean?",
    mode = "string?",
  },
  run = function(ctx, args)
    args = args or {}
    local session_id = ctx.session_id
    if not session_id then
      return
    end

    local list_res = rex.session.list_blocks{ session_id = session_id }
    local blocks = list_res and list_res.blocks or {}
    local remembered = last_sidekick[session_id]

    local target = find_block_by_id(blocks, args.block_id)
    if not target then
      local focused = find_block_by_id(blocks, ctx.block_id)
      if focused and ((remembered and remembered.block_id == focused.block_id) or sidekick.tool(focused.block_id)) then
        target = focused
      end
    end
    if not target and remembered then
      target = find_block_by_id(blocks, remembered.block_id)
    end
    if not target then
      local current = find_block_by_id(blocks, ctx.block_id)
      local current_win = current and current.window_id
      for _, blk in ipairs(blocks) do
        if sidekick.tool(blk.block_id) then
          if not target or (current_win and blk.window_id == current_win) then
            target = blk
            if current_win and blk.window_id == current_win then
              break
            end
          end
        end
      end
    end
    if not target then
      return { action = "noop", reason = "no_sidekick_block" }
    end

    local view = rex.session.view{ session_id = session_id }
    local anchor_id = args.anchor_block_id
    local anchor = find_block_by_id(blocks, anchor_id)
    if not (anchor and anchor.placement == "placed" and anchor.block_id ~= target.block_id) then
      anchor_id = nil
      if ctx.block_id and ctx.block_id ~= target.block_id then
        local focused = find_block_by_id(blocks, ctx.block_id)
        if focused and focused.placement == "placed" then
          anchor_id = focused.block_id
        end
      end
      if not anchor_id and remembered and remembered.anchor_block_id ~= target.block_id then
        local prev_anchor = find_block_by_id(blocks, remembered.anchor_block_id)
        if prev_anchor and prev_anchor.placement == "placed" then
          anchor_id = prev_anchor.block_id
        end
      end
      if not anchor_id then
        anchor_id = find_fallback_anchor(view, ctx, target.block_id)
      end
    end

    local direction = args.direction or (remembered and remembered.direction) or "horizontal"
    local ratio = args.ratio or (remembered and remembered.ratio) or 0.6
    local should_focus = args.focus ~= false
    local mode = args.mode or "toggle"

    last_sidekick[session_id] = {
      block_id = target.block_id,
      anchor_block_id = anchor_id or (remembered and remembered.anchor_block_id),
      direction = direction,
      ratio = ratio,
    }

    local floating
    for _, win in ipairs(view.windows or {}) do
      for _, layer in ipairs(win.layers or {}) do
        if layer.kind == "floating" and layer_has_block(layer, target.block_id) then
          floating = layer
        end
      end
    end

    local minimized = floating and floating.state == "minimized"
    if mode ~= "show" and target.placement == "placed" and not minimized then
      if not anchor_id then
        return { action = "noop", reason = "no_anchor_block" }
      end
      -- Clicking a shelf item restores it as a float; reuse that layer on the next hide.
      local layer = floating or assert(rex.session.float_block{
        session_id = session_id,
        block_id = target.block_id,
        bounds = POPUP_BOUNDS,
      })
      assert(rex.session.set_layer_state{
        session_id = session_id,
        layer_id = layer.layer_id,
        state = "minimized",
      })
      pcall(rex.session.focus_block, { session_id = session_id, block_id = anchor_id })
      return { action = "minimized", block_id = target.block_id }
    end

    -- Moving the block back into the tiled layout removes its empty floating layer.
    if floating or target.placement ~= "placed" then
      if not anchor_id then
        return { action = "noop", reason = "no_anchor_block" }
      end
      assert(rex.session.move_block{
        session_id = session_id,
        block_id = target.block_id,
        anchor_block_id = anchor_id,
        direction = direction,
        side = "after",
        ratio = ratio,
      })
    end
    if should_focus then
      pcall(rex.session.focus_block, { session_id = session_id, block_id = target.block_id })
    end
    return { action = "shown", block_id = target.block_id }
  end,
}

rex.action(toggle_sidekick)
rex.bind("alt+enter", function(ctx)
  -- Let Neovim's <M-CR> select or start a CLI; Rex handles the agent side.
  if not ctx.block_id then return false end
  local proc = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
  if proc and proc.foreground and proc.foreground.name == "nvim" then return false end
  local result = toggle_sidekick.run(ctx, {})
  return result ~= nil and result.action ~= "noop"
end)

-- Directional pane focus (mirrors vim h/j/k/l without colliding with terminal Ctrl keys).
rex.bind("cmd+ctrl+h", "pane.focus", { direction = "left", wrap = false })
rex.bind("cmd+ctrl+j", "pane.focus", { direction = "down", wrap = false })
rex.bind("cmd+ctrl+k", "pane.focus", { direction = "up", wrap = false })
rex.bind("cmd+ctrl+l", "pane.focus", { direction = "right", wrap = false })

-- Cycle across Agent panes (any placed block reporting OSC 7501 program_status).
-- Uses stable sidebar/tab order (session -> tab -> pane) when cycling between agents.
-- When invoked from a non-agent pane, jumps to the highest-priority agent (blocked > error > done > working > idle).
local AGENT_STATE_RANK = {
  blocked = 1,
  error = 2,
  done = 3,
  working = 4,
  idle = 5,
}

local AGENT_RECORD_RANK = {
  blocked = 1,
  working = 2,
  error = 3,
  done = 4,
  idle = 5,
}

local function normalize_agent_state(state)
  return AGENT_STATE_RANK[state] and state or "idle"
end

local function is_newer_record(a, b)
  local ta = type(a.updated_at) == "string" and a.updated_at or ""
  local tb = type(b.updated_at) == "string" and b.updated_at or ""
  if ta ~= tb then
    return ta > tb
  end
  return (a.id or "") < (b.id or "")
end

local function block_agent_rank(records)
  local root = nil
  local blocked_child = nil
  local working_child = nil
  for _, rec in ipairs(records) do
    local id = rec.id or ""
    local state = normalize_agent_state(rec.state)
    if id == "" then
      root = rec
    elseif state == "blocked" and (not blocked_child or is_newer_record(rec, blocked_child)) then
      blocked_child = rec
    elseif state == "working" and (not working_child or is_newer_record(rec, working_child)) then
      working_child = rec
    end
  end

  local chosen = nil
  if root then
    local root_state = normalize_agent_state(root.state)
    if root_state == "blocked" then
      chosen = root
    elseif blocked_child then
      chosen = blocked_child
    elseif root_state == "working" then
      chosen = root
    elseif working_child then
      chosen = working_child
    else
      chosen = root
    end
  else
    local best_rec_rank = nil
    for _, rec in ipairs(records) do
      local rec_rank = AGENT_RECORD_RANK[normalize_agent_state(rec.state)] or 5
      if not best_rec_rank or rec_rank < best_rec_rank or (rec_rank == best_rec_rank and is_newer_record(rec, chosen)) then
        best_rec_rank = rec_rank
        chosen = rec
      end
    end
  end

  if not chosen then
    return nil, nil, nil
  end
  local state = normalize_agent_state(chosen.state)
  return AGENT_STATE_RANK[state], state, chosen.effective_app or chosen.app
end

local function list_agent_blocks(current_block_id)
  local ok_list, list_res = pcall(rex.call, "session.list", {})
  if not ok_list or type(list_res) ~= "table" then
    return {}, nil
  end

  local agents = {}
  local current_window_id = nil
  for _, sess in ipairs(list_res.sessions or {}) do
    local ok_view, view = pcall(rex.session.view, { session_id = sess.session_id })
    if ok_view and type(view) == "table" then
      for _, win in ipairs(view.windows or {}) do
        for _, layer in ipairs(win.layers or {}) do
          for _, blk in ipairs(layer.blocks or {}) do
            if current_block_id and blk.block_id == current_block_id then
              current_window_id = win.window_id
            end
            local ok_st, st = pcall(rex.call, "com.superlogical.terminal.program_status", {
              session_id = sess.session_id,
              block_id = blk.block_id,
            })
            if ok_st and type(st) == "table" and type(st.records) == "table" and #st.records > 0 then
              local rank, state, app = block_agent_rank(st.records)
              if rank then
                agents[#agents + 1] = {
                  session_id = sess.session_id,
                  session_label = sess.label,
                  window_id = win.window_id,
                  layer_id = layer.layer_id,
                  layer_kind = layer.kind,
                  layer_state = layer.state,
                  block_id = blk.block_id,
                  rank = rank,
                  state = state,
                  app = app,
                }
              end
            end
          end
        end
      end
    end
  end

  return agents, current_window_id
end

local function highest_priority_agent_index(agents)
  local best_idx = 1
  local best_rank = agents[1].rank
  for i = 2, #agents do
    if agents[i].rank < best_rank then
      best_rank = agents[i].rank
      best_idx = i
    end
  end
  return best_idx
end

rex.action{
  name = "cycle_agent",
  title = "Cycle Agent Pane",
  description = "Focus the next or previous agent pane across sessions and tabs",
  category = "Agent",
  args = {
    direction = "string?",
  },
  run = function(ctx, args)
    args = args or {}
    local direction = args.direction or "next"
    local agents, current_window_id = list_agent_blocks(ctx.block_id)
    if #agents == 0 then
      return { action = "noop", reason = "no_agent_blocks" }
    end

    local current_idx = nil
    for i, item in ipairs(agents) do
      if item.block_id == ctx.block_id then
        current_idx = i
        break
      end
    end

    local target_idx
    if not current_idx then
      target_idx = highest_priority_agent_index(agents)
    elseif #agents == 1 then
      return { action = "noop", reason = "only_current_agent", block_id = ctx.block_id }
    elseif direction == "previous" then
      target_idx = ((current_idx - 2) % #agents) + 1
    else
      target_idx = (current_idx % #agents) + 1
    end

    local target = agents[target_idx]
    if target.layer_kind == "floating" and target.layer_state == "minimized" then
      pcall(rex.session.set_layer_state, {
        session_id = target.session_id,
        layer_id = target.layer_id,
        state = "normal",
        focus = true,
      })
    end
    pcall(rex.session.focus_block, {
      session_id = target.session_id,
      block_id = target.block_id,
    })
    if target.session_id ~= ctx.session_id or target.window_id ~= current_window_id then
      rex.client.queue("session.select", {
        session_id = target.session_id,
        window_id = target.window_id,
      })
    end

    return {
      action = "focused",
      session_id = target.session_id,
      session_label = target.session_label,
      window_id = target.window_id,
      block_id = target.block_id,
      app = target.app,
      state = target.state,
      count = #agents,
    }
  end,
}

rex.bind("cmd+ctrl+n", "cycle_agent", { direction = "next" })
rex.bind("cmd+ctrl+p", "cycle_agent", { direction = "previous" })
