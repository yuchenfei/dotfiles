local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local shell_quote = require("helpers.shell_quote")

local popup_width = 250
local color_current = colors.white
local color_available = colors.grey
local show_percentage = settings.volume and settings.volume.show_percentage

local volume_percent = Sbar.add("item", "volume.percent", {
  position = "right",
  drawing = show_percentage,
  padding_left = 0,
  padding_right = settings.capsule.status_item_gap,
  icon = { drawing = false },
  label = {
    string = "??%",
    padding_left = 0,
    padding_right = 2,
    font = { family = settings.font.numbers },
  },
})

local volume_icon = Sbar.add("item", "volume.icon", {
  position = "right",
  padding_left = settings.capsule.pad_x,
  padding_right = show_percentage and 2 or settings.capsule.status_item_gap,
  icon = {
    color = colors.white,
    padding_left = 0,
    padding_right = 0,
    font = {
      style = "Regular",
      size = 14.0,
    },
    string = icons.volume._100,
    width = settings.volume.icon_width,
    align = "center",
  },
  label = { drawing = false },
  popup = { align = "right" },
})

local volume_slider = Sbar.add("slider", popup_width, {
  position = "popup." .. volume_icon.name,
  icon = {
    string = "??%",
    color = colors.grey,
    font = { family = settings.font.numbers, size = settings.popup.font_size },
    width = 36,
    align = "left",
  },
  slider = {
    highlight_color = colors.blue,
    knob = {
      string = "􀀁",
    },
    background = {
      color = colors.bg2,
      height = 6,
      corner_radius = 3,
    },
  },
  click_script = 'osascript -e "set volume output volume $PERCENTAGE"',
})

volume_icon:subscribe("volume_change", function(env)
  local volume = tonumber(env.INFO)
  local icon = icons.volume._0
  local icon_color = colors.white
  if volume > 60 then
    icon = icons.volume._100
  elseif volume > 30 then
    icon = icons.volume._66
  elseif volume > 10 then
    icon = icons.volume._33
  elseif volume > 0 then
    icon = icons.volume._10
  else
    icon_color = colors.grey
  end

  local lead = ""
  if volume < 10 then
    lead = "0"
  end

  local percent_str = lead .. volume .. "%"
  volume_icon:set({ icon = { string = icon, color = icon_color } })
  volume_percent:set({ label = percent_str })
  volume_slider:set({
    icon = { string = percent_str },
    slider = { percentage = volume },
  })
end)

local function volume_collapse_details()
  local drawing = volume_icon:query().popup.drawing == "on"
  if not drawing then
    return
  end
  volume_icon:set({ popup = { drawing = false } })
  Sbar.remove("/volume.device\\.*/")
end

local current_audio_device = "None"
local function volume_toggle_details(env)
  if env.BUTTON == "right" then
    Sbar.exec("open /System/Library/PreferencePanes/Sound.prefpane")
    return
  end

  local should_draw = volume_icon:query().popup.drawing == "off"
  if should_draw then
    volume_icon:set({ popup = { drawing = true } })
    Sbar.exec("SwitchAudioSource -t output -c", function(result)
      current_audio_device = result:sub(1, -2)
      Sbar.exec("SwitchAudioSource -a -t output", function(available)
        local counter = 0

        for device in string.gmatch(available, "[^\r\n]+") do
          Sbar.add("item", "volume.device." .. counter, {
            position = "popup." .. volume_icon.name,
            width = popup_width,
            icon = {
              string = device == current_audio_device and icons.checkmark or icons.circle,
              color = device == current_audio_device and (colors.accent or colors.white) or color_available,
              font = { family = settings.font.icons, style = "Regular", size = settings.popup.font_size },
            },
            label = {
              string = device,
              color = current_audio_device == device and color_current or color_available,
              font = { family = settings.font.text, style = "SemiBold", size = settings.popup.font_size },
            },
            click_script = "SwitchAudioSource -s "
              .. shell_quote(device)
              .. " && sketchybar --set /volume.device\\.*/ label.color="
              .. color_available
              .. " --set $NAME label.color="
              .. color_current
              .. " --set /volume.device\\.*/ icon="
              .. icons.circle
              .. " --set $NAME icon="
              .. icons.checkmark,
          })
          counter = counter + 1
        end
      end)
    end)
  else
    volume_collapse_details()
  end
end

local function volume_scroll(env)
  local delta = tonumber(env.INFO.delta)
  if not delta then
    return
  end
  if not (env.INFO.modifier == "ctrl") then
    delta = delta * 5.0
  end
  Sbar.exec('osascript -e "set volume output volume (output volume of (get volume settings) + ' .. delta .. ')"')
end

volume_icon:subscribe("mouse.clicked", volume_toggle_details)
volume_icon:subscribe("mouse.exited.global", volume_collapse_details)
volume_icon:subscribe("mouse.scrolled", volume_scroll)
volume_percent:subscribe("mouse.clicked", volume_toggle_details)
volume_percent:subscribe("mouse.scrolled", volume_scroll)
