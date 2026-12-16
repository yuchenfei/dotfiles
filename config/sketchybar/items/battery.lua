local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local show_normal = settings.battery.style == "Normal"
local show_nerd = settings.battery.style == "Nerd"
local show_aldente = settings.battery.style == "AlDente"
local show_icon = show_normal or show_nerd
local show_percentage = settings.battery.show_percentage

local battery = Sbar.add("item", "battery", {
  position = "right",
  padding_left = show_aldente and 0 or settings.capsule.status_item_gap,
  padding_right = settings.capsule.status_item_gap,
  icon = {
    drawing = show_icon,
    width = show_nerd and settings.battery.icon_width or nil,
    align = "center",
    padding_left = 0,
    padding_right = show_percentage and 3 or 0,
    font = show_nerd and settings.font.nerd_icon or {
      style = "Regular",
      size = 16.0,
    },
  },
  label = {
    drawing = show_percentage,
    padding_left = show_aldente and 0 or 2,
    padding_right = 0,
    font = { family = settings.font.numbers },
  },
  popup = { align = "right" },
  update_freq = 120,
})

local battery_charge = Sbar.add("item", "battery.charge", {
  position = "popup." .. battery.name,
  icon = {
    string = "Charge:",
    width = 90,
    align = "left",
    color = colors.grey,
    font = settings.popup.key_font,
  },
  label = {
    string = "??%",
    width = 110,
    align = "right",
    font = settings.popup.val_font,
  },
})

local remaining_time = Sbar.add("item", "battery.remaining", {
  position = "popup." .. battery.name,
  icon = {
    string = "Remaining:",
    width = 90,
    align = "left",
    color = colors.grey,
    font = settings.popup.key_font,
  },
  label = {
    string = "??:??h",
    width = 110,
    align = "right",
    font = settings.popup.val_font,
  },
})

local function update_battery()
  Sbar.exec("pmset -g batt", function(batt_info)
    local icon = "!"
    local color = colors.status_ok or colors.green
    local label = "?"
    local popup_charge = "?"

    local found, _, charge = batt_info:find("(%d+)%%")
    if found then
      charge = tonumber(charge)
      local lead = ""
      if charge < 10 then
        lead = "0"
      end
      label = lead .. charge .. "%"
      popup_charge = charge .. "%"
    end

    local ac_power = batt_info:find("AC Power") ~= nil
    local is_charging = batt_info:find(";%s*charging;") ~= nil
    local is_held_ac = ac_power and not is_charging

    if is_charging then
      popup_charge = popup_charge .. " (Charging)"
      color = colors.green
    elseif is_held_ac then
      popup_charge = popup_charge .. " (AC)"
      color = colors.blue
    elseif found and charge <= 10 then
      color = colors.red
    elseif found and charge <= 20 then
      color = colors.orange
    end

    if show_nerd then
      local step = found and math.min(math.max(math.floor((charge + 5) / 10) * 10, 0), 100) or 0
      local set = is_charging and icons.battery_nerd.charging or icons.battery_nerd.normal
      icon = set[step] or "!"
    elseif show_normal then
      if is_charging then
        icon = icons.battery.charging
      elseif found and charge > 85 then
        icon = icons.battery._100
      elseif found and charge > 60 then
        icon = icons.battery._75
      elseif found and charge > 35 then
        icon = icons.battery._50
      elseif found and charge > 15 then
        icon = icons.battery._25
      else
        icon = icons.battery._0
      end
    end

    local rem_found, _, remaining = batt_info:find(" (%d+:%d+) remaining")
    local rem_label = rem_found and (remaining .. "h")
      or (is_charging and "Charging" or (is_held_ac and "Not charging" or "No estimate"))

    battery:set({
      icon = {
        string = icon,
        color = color,
      },
      label = { string = label },
    })
    battery_charge:set({ label = { string = popup_charge } })
    remaining_time:set({ label = { string = rem_label } })
  end)
end

battery:subscribe({ "forced", "routine", "power_source_change", "system_woke" }, update_battery)

battery:subscribe("mouse.clicked", function(_)
  local drawing = battery:query().popup.drawing
  battery:set({ popup = { drawing = "toggle" } })
  if drawing == "off" then
    update_battery()
  end
end)

battery:subscribe("mouse.exited.global", function(_)
  battery:set({ popup = { drawing = false } })
end)

if show_aldente then
  Sbar.add("alias", "AlDente", {
    position = "right",
    alias = {
      color = colors.white,
      scale = 1.0,
      update_freq = 1,
    },
    background = {
      padding_left = 0,
      padding_right = -5,
    },
  })
end
