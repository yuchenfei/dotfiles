local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

local disk = Sbar.add("item", "disk", {
  position = "right",
  padding_left = settings.capsule.item_gap,
  padding_right = settings.capsule.item_gap,
  icon = {
    string = icons.disk,
    color = colors.white,
    font = settings.font.nerd_icon,
    padding_left = 0,
    padding_right = 3,
  },
  label = {
    font = {
      family = settings.font.numbers,
      style = "SemiBold",
      size = 11.0,
    },
    color = colors.white,
    string = "??%",
    padding_left = 0,
    padding_right = 0,
  },
  popup = { align = "right" },
  update_freq = settings.disk.update_freq,
})

local disk_used = Sbar.add("item", "disk.used", {
  position = "popup." .. disk.name,
  icon = {
    string = "Used:",
    width = 90,
    align = "left",
    color = colors.grey,
    font = settings.popup.key_font,
  },
  label = {
    string = "?? GB",
    width = 120,
    align = "right",
    font = settings.popup.val_font,
  },
})

local disk_avail = Sbar.add("item", "disk.avail", {
  position = "popup." .. disk.name,
  icon = {
    string = "Available:",
    width = 90,
    align = "left",
    color = colors.grey,
    font = settings.popup.key_font,
  },
  label = {
    string = "?? GB",
    width = 120,
    align = "right",
    font = settings.popup.val_font,
  },
})

local disk_total = Sbar.add("item", "disk.total", {
  position = "popup." .. disk.name,
  icon = {
    string = "Total:",
    width = 90,
    align = "left",
    color = colors.grey,
    font = settings.popup.key_font,
  },
  label = {
    string = "?? GB",
    width = 120,
    align = "right",
    font = settings.popup.val_font,
  },
})

local function format_gb(bytes)
  local gb = bytes / 1e9
  if gb >= 1000 then
    return string.format("%.2f TB", gb / 1000)
  end
  return string.format("%.0f GB", gb)
end

local function update_disk()
  Sbar.exec("df -k /System/Volumes/Data | awk 'NR==2 {print $2, $4}'", function(output)
    local total_k, avail_k = output:match("(%d+)%s+(%d+)")
    total_k = tonumber(total_k)
    avail_k = tonumber(avail_k)
    if not total_k or not avail_k or total_k == 0 then
      return
    end

    local total_bytes = total_k * 1024
    local avail_bytes = avail_k * 1024
    local used_bytes = math.max(total_bytes - avail_bytes, 0)
    local pct = math.floor((used_bytes / total_bytes) * 100 + 0.5)

    local color = colors.white
    if pct >= settings.disk.critical then
      color = colors.red
    elseif pct >= settings.disk.warn then
      color = colors.orange
    end

    disk:set({
      icon = { color = color },
      label = { string = pct .. "%", color = color },
    })
    disk_used:set({ label = { string = string.format("%s (%d%%)", format_gb(used_bytes), pct) } })
    disk_avail:set({ label = { string = format_gb(avail_bytes) } })
    disk_total:set({ label = { string = format_gb(total_bytes) } })
  end)
end

disk:subscribe({ "forced", "routine", "system_woke" }, update_disk)

disk:subscribe("mouse.clicked", function(_)
  local drawing = disk:query().popup.drawing
  disk:set({ popup = { drawing = "toggle" } })
  if drawing == "off" then
    update_disk()
  end
end)

disk:subscribe("mouse.exited.global", function(_)
  disk:set({ popup = { drawing = false } })
end)
