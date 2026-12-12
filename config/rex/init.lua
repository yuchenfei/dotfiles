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
    return decode_file_url(res.pwd)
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
