local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

-- Execute the event provider binary which provides the event "cpu_update" for
-- the cpu load data, which is fired every 2.0 seconds.
Sbar.exec("killall -q cpu_load; exec $CONFIG_DIR/helpers/cpu_load/bin/cpu_load cpu_update 2.0")

local cpu = Sbar.add("graph", "cpu", settings.graph.width, {
  position = "right",
  padding_left = settings.capsule.item_gap,
  padding_right = settings.capsule.item_gap,
  icon = {
    string = icons.cpu,
    font = settings.font.nerd_icon,
    padding_left = 0,
  },
  label = {
    padding_right = 0,
    y_offset = 4,
    font = {
      family = settings.font.numbers,
      style = "Bold",
      size = settings.graph.label_size,
    },
    string = "cpu ??%",
    width = 0,
    align = "right",
  },
  background = {
    drawing = true,
    color = { alpha = 0 },
    border_color = { alpha = 0 },
    height = settings.graph.height,
  },
  graph = { color = colors.blue },
})

cpu:subscribe("cpu_update", function(env)
  -- Also available: env.user_load, env.sys_load
  local load = tonumber(env.total_load)
  cpu:push({ load / 100. })

  local color = colors.blue
  if load > 30 then
    if load < 60 then
      color = colors.yellow
    elseif load < 80 then
      color = colors.orange
    else
      color = colors.red
    end
  end

  cpu:set({
    graph = { color = color },
    label = "cpu " .. env.total_load .. "%",
  })
end)

cpu:subscribe("mouse.clicked", function(_)
  Sbar.exec("open -a 'Activity Monitor'")
end)
