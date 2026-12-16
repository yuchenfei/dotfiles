local colors = require("colors")
local settings = require("settings")

-- #### Bar Appearance #####
-- Configuring the general appearance of the bar.
-- These are only some of the options available. For all options see:
-- https://felixkratz.github.io/SketchyBar/config/bar
Sbar.bar({
  color = colors.transparent,
  border_color = colors.transparent,
  position = "top",
  height = settings.bar.height,
  margin = 0,
  y_offset = settings.bar.y_offset,
  corner_radius = 0,
  border_width = 0,
  blur_radius = settings.bar.blur_radius,
  padding_left = settings.bar.padding_x,
  padding_right = settings.bar.padding_x,
  notch_width = settings.bar.notch_width,
  topmost = "window",
  sticky = true,
  -- https://github.com/FelixKratz/SketchyBar/issues/827
  shadow = false,
})

Sbar.exec(
  "pkill -f '[h]elpers/menubar_watch/bin/menubar_watch$' && sleep 0.1; "
    .. 'exec "$CONFIG_DIR/helpers/menubar_watch/bin/menubar_watch"'
)

-- #### Changing Defaults #####
-- We now change some default values, which are applied to all further items.
-- For a full list of all available item properties see:
-- https://felixkratz.github.io/SketchyBar/config/items
Sbar.default({
  padding_left = settings.paddings.item,
  padding_right = settings.paddings.item,
  icon = {
    color = colors.white,
    padding_left = settings.paddings.icon,
    padding_right = settings.paddings.icon,
    font = {
      family = settings.font.icons,
      style = "Bold",
      size = 14.0,
    },
  },
  label = {
    color = colors.white,
    padding_left = settings.paddings.label,
    padding_right = settings.paddings.label,
    font = {
      family = settings.font.text,
      style = "SemiBold",
      size = 13.0,
    },
  },
  updates = "when_shown",
  background = {
    border_width = settings.capsule.border_width,
    height = settings.capsule.height,
    corner_radius = settings.capsule.corner_radius,
  },
  popup = {
    y_offset = settings.popup.y_offset,
    blur_radius = settings.popup.blur_radius,
    background = {
      color = colors.popup.bg,
      border_color = colors.popup.border,
      border_width = settings.popup.border_width,
      corner_radius = settings.popup.corner_radius,
      shadow = { drawing = false },
    },
  },
})
