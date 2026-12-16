local colors = require("colors")
local settings = require("settings")
local app_icons = require("helpers.icon_map")

local spaces = {}

local accent = colors.accent or colors.red

for i = 1, 10, 1 do
  local space = Sbar.add("space", "space." .. i, {
    space = i,
    padding_left = 2,
    padding_right = 2,
    icon = {
      color = colors.white,
      highlight_color = accent,
      padding_left = settings.spaces.icon_pad_l,
      padding_right = settings.spaces.icon_pad_r,
      font = { family = settings.font.numbers, size = 13.0 },
      string = i,
    },
    label = {
      color = colors.grey,
      highlight_color = accent,
      padding_left = settings.spaces.label_pad_l,
      padding_right = settings.spaces.label_pad_r,
      font = "sketchybar-app-font:Regular:15.0",
    },
    background = {
      color = colors.transparent,
      corner_radius = 1,
      height = 2,
      y_offset = -11,
    },
  })

  spaces[i] = space

  -- For previewing
  local space_popup = Sbar.add("item", {
    position = "popup." .. space.name,
    padding_left = 5,
    padding_right = 0,
    background = {
      drawing = true,
      image = {
        corner_radius = 9,
        scale = 0.2,
      },
    },
  })

  space:subscribe("space_change", function(env)
    local selected = env.SELECTED == "true"
    space:set({
      icon = { highlight = selected },
      label = { highlight = selected },
      background = { color = selected and accent or colors.transparent },
    })
  end)

  space:subscribe("mouse.clicked", function(env)
    if env.BUTTON == "other" then
      space_popup:set({ background = { image = "space." .. env.SID } })
      space:set({ popup = { drawing = "toggle" } })
    else
      local op = (env.BUTTON == "right") and "--destroy" or "--focus"
      Sbar.exec("yabai -m space " .. op .. " " .. i)
    end
  end)

  space:subscribe("mouse.exited", function(_)
    space:set({ popup = { drawing = false } })
  end)
end

local space_window_observer = Sbar.add("item", {
  drawing = false,
  updates = true,
})

local app_order = {}
local next_space_warning = 0
space_window_observer:subscribe("space_windows_change", function(env)
  local info = type(env.INFO) == "table" and env.INFO or {}
  local space_id = tonumber(info.space)
  local space = spaces[space_id]
  if not space or type(info.apps) ~= "table" then
    local now = os.time()
    if now >= next_space_warning then
      next_space_warning = now + 60
      local reason = space and "missing or invalid app list" or "no configured Space"
      io.stderr:write(
        os.date("%Y-%m-%dT%H:%M:%S%z", now),
        " [sketchybar] skipped space_windows_change (space=",
        tostring(space_id),
        "): ",
        reason,
        "\n"
      )
    end
    return
  end

  local order, seen, added = {}, {}, {}
  for _, app in ipairs(app_order[space_id] or {}) do
    if info.apps[app] ~= nil then
      order[#order + 1] = app
      seen[app] = true
    end
  end
  for app in pairs(info.apps) do
    if not seen[app] then
      added[#added + 1] = app
    end
  end
  table.sort(added)
  table.move(added, 1, #added, #order + 1, order)
  app_order[space_id] = order

  local icons = {}
  for _, app in ipairs(order) do
    icons[#icons + 1] = app_icons[app] or app_icons["Default"]
  end

  -- Resize with the text so new icons never center inside the previous width.
  space:set({
    label = {
      string = #icons == 0 and "─" or table.concat(icons),
      align = "center",
      y_offset = #icons == 0 and -1 or 0,
      width = #icons <= 1 and settings.spaces.single_label_width or "dynamic",
    },
  })
end)
