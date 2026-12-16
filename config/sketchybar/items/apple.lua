local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

Sbar.add("item", "apple", {
  padding_left = settings.capsule.pad_x,
  padding_right = 2,
  icon = {
    padding_left = 0,
    padding_right = 6,
    color = colors.white,
    font = { size = 15.0 },
    string = icons.apple,
  },
  label = {
    drawing = false,
  },
  background = {
    drawing = false,
  },
  click_script = "$CONFIG_DIR/helpers/menus/bin/menus -s 0",
})
