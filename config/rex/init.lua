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

-- Sidekick AI split toggle (detach/re-attach beside editor while preserving process).
local SIDEKICK_LABELS = {
  codex = true,
  opencode = true,
  agy = true,
  hermes = true,
  dst = true,
  claude = true,
}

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

rex.action{
  name = "toggle_sidekick",
  title = "Toggle Sidekick AI Split",
  description = "Detach or re-attach a Sidekick AI split pane beside the editor",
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
      if focused and ((remembered and remembered.block_id == focused.block_id) or SIDEKICK_LABELS[focused.label]) then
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
        if SIDEKICK_LABELS[blk.label] then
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

    if mode == "show" then
      if target.placement ~= "placed" and anchor_id then
        rex.session.move_block{
          session_id = session_id,
          block_id = target.block_id,
          anchor_block_id = anchor_id,
          direction = direction,
          side = "after",
          ratio = ratio,
        }
      end
      if should_focus then
        pcall(rex.session.focus_block, { session_id = session_id, block_id = target.block_id })
      end
      return { action = "shown", block_id = target.block_id }
    end

    if target.placement == "placed" then
      rex.session.detach_block{
        session_id = session_id,
        block_id = target.block_id,
      }
      if anchor_id then
        pcall(rex.session.focus_block, { session_id = session_id, block_id = anchor_id })
      end
      return { action = "detached", block_id = target.block_id }
    end

    if not anchor_id then
      return { action = "noop", reason = "no_anchor_block" }
    end
    rex.session.move_block{
      session_id = session_id,
      block_id = target.block_id,
      anchor_block_id = anchor_id,
      direction = direction,
      side = "after",
      ratio = ratio,
    }
    if should_focus then
      pcall(rex.session.focus_block, { session_id = session_id, block_id = target.block_id })
    end
    return { action = "attached", block_id = target.block_id }
  end,
}

rex.bind("cmd+ctrl+a", "toggle_sidekick")

-- Directional pane focus (mirrors vim h/j/k/l without colliding with terminal Ctrl keys).
rex.bind("cmd+ctrl+h", "pane.focus", { direction = "left", wrap = false })
rex.bind("cmd+ctrl+j", "pane.focus", { direction = "down", wrap = false })
rex.bind("cmd+ctrl+k", "pane.focus", { direction = "up", wrap = false })
rex.bind("cmd+ctrl+l", "pane.focus", { direction = "right", wrap = false })
