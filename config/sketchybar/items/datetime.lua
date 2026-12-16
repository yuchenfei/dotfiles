local colors = require("colors")
local settings = require("settings")

local open_calendar = "open -a Calendar.app"

local date = Sbar.add("item", "datetime.date", {
  position = "right",
  y_offset = 6,
  width = 0,
  padding_left = settings.capsule.status_item_gap,
  padding_right = settings.capsule.pad_x,
  icon = {
    drawing = false,
  },
  label = {
    color = colors.grey,
    align = "right",
    padding_left = 0,
    padding_right = 0,
    font = {
      style = "SemiBold",
      size = 8.0,
    },
  },
  click_script = open_calendar,
  update_freq = 60,
})

date:subscribe({ "forced", "routine", "system_woke" }, function(_)
  date:set({ label = os.date("%b %d") })
end)

local clock = Sbar.add("item", "datetime.clock", {
  position = "right",
  y_offset = -5,
  padding_left = settings.capsule.status_item_gap,
  padding_right = settings.capsule.pad_x,
  icon = {
    drawing = false,
  },
  label = {
    color = colors.white,
    align = "right",
    padding_left = 0,
    padding_right = 0,
    font = { family = settings.font.numbers, style = "Bold", size = 10.0 },
  },
  click_script = open_calendar,
  update_freq = 10,
})

clock:subscribe({ "forced", "routine", "system_woke" }, function(_)
  clock:set({ label = os.date("%H:%M") })
end)
