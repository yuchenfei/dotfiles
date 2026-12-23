local colors = require("colors")
local settings = require("settings")

local capsule_bg = {
  color = colors.capsule.bg,
  border_width = settings.capsule.border_width,
  height = settings.capsule.height,
  corner_radius = settings.capsule.corner_radius,
}

local function add_spacer(name, position, width)
  return Sbar.add("item", name, {
    position = position,
    width = width or settings.capsule.gap,
    padding_left = 0,
    padding_right = 0,
  })
end

require("items.apple")
require("items.spaces")
require("items.menus")

Sbar.add("bracket", "left.bracket", { "apple", "/space\\..*/", "/menu\\..*/" }, {
  background = capsule_bg,
})

add_spacer("left.space", "left")

require("items.front_app")

local half_gap = math.ceil(settings.capsule.gap / 2)
add_spacer("notch_left.space", "q", half_gap)
require("items.rex_agents")

Sbar.add("bracket", "rex_agents.bracket", {
  "rex_agents.icon",
  "rex_agents.blocked",
  "rex_agents.error",
  "rex_agents.done",
  "rex_agents.working",
  "rex_agents.idle",
}, {
  background = capsule_bg,
})

add_spacer("ai_quota.space", "q")
require("items.ai_quota")

Sbar.add("bracket", "ai_quota.bracket", {
  "ai_quota.codex",
  "ai_quota.agy",
}, {
  background = capsule_bg,
})

add_spacer("notch_right.space", "e", half_gap)
require("items.media")

Sbar.add("bracket", "media.bracket", {
  "media.cover",
  "media.artist",
  "media.title",
}, {
  background = capsule_bg,
})

require("items.datetime")
-- require("items.calendar")
require("items.battery")
require("items.volume")

local status_items = {
  "datetime.date",
  "datetime.clock",
  "battery",
  "volume.icon",
  "volume.percent",
}
if settings.battery.style == "AlDente" then
  table.insert(status_items, "AlDente")
end

Sbar.add("bracket", "status.bracket", status_items, {
  background = capsule_bg,
})

add_spacer("status.space", "right")

require("items.wifi")
require("items.disk")
require("items.ram")
require("items.cpu")
require("items.keyboard")

Sbar.add("bracket", "metrics.bracket", {
  "wifi.icon",
  "wifi.upload",
  "wifi.download",
  "disk",
  "ram",
  "cpu",
  "keyboard",
}, {
  background = capsule_bg,
})
