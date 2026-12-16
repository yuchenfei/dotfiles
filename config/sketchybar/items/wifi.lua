local icons = require("icons")
local colors = require("colors")
local settings = require("settings")
local shell_quote = require("helpers.shell_quote")

local iface = shell_quote(settings.wifi.interface)

-- Execute the event provider binary which provides the event "network_update"
-- for the configured network interface.
Sbar.exec(
  string.format(
    "killall -q network_load; exec $CONFIG_DIR/helpers/network_load/bin/network_load %s network_update %.1f",
    iface,
    settings.wifi.update_freq
  )
)

local popup_width = 250

local wifi_up = Sbar.add("item", "wifi.upload", {
  position = "right",
  y_offset = 4,
  padding_left = -5,
  padding_right = settings.capsule.pad_x,
  width = 0,
  icon = {
    padding_right = 0,
    font = {
      style = "Bold",
      size = 9.0,
    },
    string = icons.wifi.upload,
  },
  label = {
    color = colors.red,
    font = {
      family = settings.font.numbers,
      style = "Bold",
      size = 9.0,
    },
    string = "???KB",
  },
})

local wifi_down = Sbar.add("item", "wifi.download", {
  position = "right",
  y_offset = -4,
  padding_left = -5,
  padding_right = settings.capsule.pad_x,
  icon = {
    padding_right = 0,
    font = {
      style = "Bold",
      size = 9.0,
    },
    string = icons.wifi.download,
  },
  label = {
    color = colors.blue,
    font = {
      family = settings.font.numbers,
      style = "Bold",
      size = 9.0,
    },
    string = "???KB",
  },
})

local wifi = Sbar.add("item", "wifi.icon", {
  position = "right",
  padding_left = settings.capsule.item_gap,
  padding_right = 2,
  icon = {
    font = settings.font.nerd_icon,
    padding_left = 0,
  },
  label = { drawing = false },
  popup = { align = "right", height = 26 },
})

local ssid = Sbar.add("item", {
  position = "popup." .. wifi.name,
  icon = {
    font = {
      family = settings.font.icons,
      style = "Bold",
      size = 13.0,
    },
    string = icons.wifi.router,
  },
  width = popup_width,
  align = "center",
  label = {
    font = {
      family = settings.font.text,
      size = 13.0,
      style = "Bold",
    },
    max_chars = 18,
    string = "????????????",
  },
  background = {
    height = 1,
    color = colors.bg1,
    y_offset = -13,
  },
})

local hostname = Sbar.add("item", {
  position = "popup." .. wifi.name,
  icon = {
    align = "left",
    string = "Hostname:",
    color = colors.grey,
    font = settings.popup.key_font,
    width = popup_width / 2,
  },
  label = {
    max_chars = 20,
    string = "????????????",
    font = settings.popup.val_font,
    width = popup_width / 2,
    align = "right",
  },
})

local ip = Sbar.add("item", {
  position = "popup." .. wifi.name,
  icon = {
    align = "left",
    string = "IP:",
    color = colors.grey,
    font = settings.popup.key_font,
    width = popup_width / 2,
  },
  label = {
    string = "???.???.???.???",
    font = settings.popup.val_font,
    width = popup_width / 2,
    align = "right",
  },
})

local mask = Sbar.add("item", {
  position = "popup." .. wifi.name,
  icon = {
    align = "left",
    string = "Subnet mask:",
    color = colors.grey,
    font = settings.popup.key_font,
    width = popup_width / 2,
  },
  label = {
    string = "???.???.???.???",
    font = settings.popup.val_font,
    width = popup_width / 2,
    align = "right",
  },
})

local router = Sbar.add("item", {
  position = "popup." .. wifi.name,
  icon = {
    align = "left",
    string = "Router:",
    color = colors.grey,
    font = settings.popup.key_font,
    width = popup_width / 2,
  },
  label = {
    string = "???.???.???.???",
    font = settings.popup.val_font,
    width = popup_width / 2,
    align = "right",
  },
})

wifi_up:subscribe("network_update", function(env)
  local up_color = (env.upload == "000KB") and colors.grey or colors.red
  local down_color = (env.download == "000KB") and colors.grey or colors.blue
  wifi_up:set({
    icon = { color = up_color },
    label = {
      string = env.upload,
      color = up_color,
    },
  })
  wifi_down:set({
    icon = { color = down_color },
    label = {
      string = env.download,
      color = down_color,
    },
  })
end)

wifi:subscribe({ "wifi_change", "system_woke" }, function(_)
  Sbar.exec("ipconfig getifaddr " .. iface, function(ip_)
    local connected = not (ip_ == "")
    wifi:set({
      icon = {
        string = connected and icons.wifi.connected or icons.wifi.disconnected,
        color = connected and colors.white or colors.red,
      },
    })
  end)
end)

local function hide_details()
  wifi:set({ popup = { drawing = false } })
end

local function toggle_details()
  local should_draw = wifi:query().popup.drawing == "off"
  if should_draw then
    wifi:set({ popup = { drawing = true } })
    Sbar.exec("networksetup -getcomputername", function(result)
      hostname:set({ label = result })
    end)
    Sbar.exec("ipconfig getifaddr " .. iface, function(result)
      ip:set({ label = result })
    end)
    -- Sbar.exec("ipconfig getsummary en0 | awk -F ' SSID : '  '/ SSID : / {print $2}'", function(result)
    --   ssid:set({ label = result })
    -- end)
    Sbar.exec(
      "networksetup -listpreferredwirelessnetworks " .. iface .. " | sed -n '2 p' | tr -d '\t'",
      function(result)
        ssid:set({ label = result })
      end
    )
    Sbar.exec("networksetup -getinfo Wi-Fi | awk -F 'Subnet mask: ' '/^Subnet mask: / {print $2}'", function(result)
      mask:set({ label = result })
    end)
    Sbar.exec("networksetup -getinfo Wi-Fi | awk -F 'Router: ' '/^Router: / {print $2}'", function(result)
      router:set({ label = result })
    end)
  else
    hide_details()
  end
end

wifi_up:subscribe("mouse.clicked", toggle_details)
wifi_down:subscribe("mouse.clicked", toggle_details)
wifi:subscribe("mouse.clicked", toggle_details)
wifi:subscribe("mouse.exited.global", hide_details)

local function copy_label_to_clipboard(env)
  local label = Sbar.query(env.NAME).label.value
  Sbar.exec("printf '%s' " .. shell_quote(label) .. " | pbcopy")
  Sbar.set(env.NAME, { label = { string = icons.clipboard, align = "center" } })
  Sbar.delay(1, function()
    Sbar.set(env.NAME, { label = { string = label, align = "right" } })
  end)
end

ssid:subscribe("mouse.clicked", copy_label_to_clipboard)
hostname:subscribe("mouse.clicked", copy_label_to_clipboard)
ip:subscribe("mouse.clicked", copy_label_to_clipboard)
mask:subscribe("mouse.clicked", copy_label_to_clipboard)
router:subscribe("mouse.clicked", copy_label_to_clipboard)
