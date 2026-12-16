local colors = require("colors")
local settings = require("settings")

local front_app = Sbar.add("item", "front_app", {
  padding_left = 0,
  padding_right = 0,
  icon = {
    drawing = false,
  },
  label = {
    color = colors.white,
    padding_left = settings.capsule.pad_x + 2,
    padding_right = settings.capsule.pad_x + 2,
    font = {
      style = "Bold",
      size = 12.0,
    },
  },
  background = {
    color = colors.capsule.bg,
    height = settings.capsule.height,
    corner_radius = settings.capsule.corner_radius,
  },
})

front_app:subscribe("front_app_switched", function(env)
  front_app:set({
    label = {
      string = env.INFO,
    },
  })
end)

front_app:subscribe("mouse.clicked", function(_)
  Sbar.trigger("swap_menus_and_spaces")
end)
