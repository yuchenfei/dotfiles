local settings = require("settings")
local themes = require("themes")

local theme = themes[settings.theme] or themes.catppuccin_macchiato

local colors = {
  transparent = 0x00000000,
  with_alpha = function(color, alpha)
    if alpha > 1.0 or alpha < 0.0 then
      return color
    end
    return (color & 0x00ffffff) | (math.floor(alpha * 255.0) << 24)
  end,
}

for k, v in pairs(theme) do
  colors[k] = v
end

return colors
