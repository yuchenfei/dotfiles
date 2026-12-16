local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

local whitelist = settings.media.whitelist

local media_cover = Sbar.add("item", "media.cover", {
  drawing = false,
  position = "e",
  padding_left = 0,
  padding_right = 0,
  icon = { drawing = false },
  label = { drawing = false },
  background = {
    color = colors.transparent,
    image = {
      scale = 0.41,
      corner_radius = settings.capsule.corner_radius,
    },
  },
  popup = {
    horizontal = true,
    align = "left",
  },
  updates = true,
})

local media_artist = Sbar.add("item", "media.artist", {
  drawing = false,
  position = "e",
  padding_left = 0,
  padding_right = 0,
  width = 0,
  scroll_texts = true,
  icon = { drawing = false },
  label = {
    color = colors.grey,
    y_offset = 6,
    font = { family = settings.font.text, style = "Regular", size = 8.5 },
    max_chars = 18,
    width = 0,
    align = "left",
    padding_left = 0,
    padding_right = 0,
  },
})

local media_title = Sbar.add("item", "media.title", {
  drawing = false,
  position = "e",
  padding_left = 0,
  padding_right = 0,
  scroll_texts = true,
  icon = { drawing = false },
  label = {
    color = colors.white,
    y_offset = -5,
    font = { family = settings.font.text, style = "SemiBold", size = 10.0 },
    max_chars = 16,
    width = 0,
    align = "left",
    padding_left = 0,
    padding_right = 0,
  },
})

Sbar.add("item", "media.prev", {
  position = "popup." .. media_cover.name,
  icon = {
    string = icons.media.back,
    color = colors.white,
    font = { family = settings.font.icons, style = "Bold", size = 13.0 },
  },
  label = { drawing = false },
  click_script = "media-control previous-track",
})
Sbar.add("item", "media.play_pause", {
  position = "popup." .. media_cover.name,
  icon = {
    string = icons.media.play_pause,
    color = colors.white,
    font = { family = settings.font.icons, style = "Bold", size = 13.0 },
  },
  label = { drawing = false },
  click_script = "media-control toggle-play-pause",
})
Sbar.add("item", "media.next", {
  position = "popup." .. media_cover.name,
  icon = {
    string = icons.media.forward,
    color = colors.white,
    font = { family = settings.font.icons, style = "Bold", size = 13.0 },
  },
  label = { drawing = false },
  click_script = "media-control next-track",
})

local is_playing = false
local interrupt = 0
local function animate_detail(detail)
  if not is_playing then
    if not detail then
      interrupt = math.max(interrupt - 1, 0)
    end
    if interrupt > 0 and not detail then
      return
    end
  end

  local width = detail and "dynamic" or 0
  local pad_l = detail and 6 or 0
  local pad_r = detail and settings.capsule.pad_x or 0
  Sbar.animate("tanh", 20, function()
    media_artist:set({ label = { width = width, padding_left = pad_l, padding_right = pad_r } })
    media_title:set({ label = { width = width, padding_left = pad_l, padding_right = pad_r } })
  end)
end

local current_app = "None"
media_cover:subscribe("media_stream_changed", function(env)
  current_app = env.identifier
  if not whitelist[current_app] then
    is_playing = false
    interrupt = 0
    media_artist:set({ drawing = false, label = { string = "" } })
    media_title:set({ drawing = false, label = { string = "" } })
    media_cover:set({ drawing = false, popup = { drawing = false }, background = { image = { drawing = false } } })
    return
  end
  media_artist:set({ drawing = true, label = { string = env.artist or "" } })
  media_title:set({ drawing = true, label = { string = env.title or "" } })
  media_cover:set({ drawing = true })
end)

media_cover:subscribe("media_state_changed", function(env)
  if whitelist[current_app] then
    is_playing = env.playing == "true"
    if is_playing then
      interrupt = 0
    end
    animate_detail(is_playing)
  end
end)

media_cover:subscribe("media_cover_changed", function(env)
  if whitelist[current_app] then
    media_cover:set({ background = { image = { string = env.cover, drawing = true } } })
  end
end)

Sbar.exec("pkill -f '[h]elpers/media_stream\\.sh' >/dev/null 2>&1; exec \"$CONFIG_DIR/helpers/media_stream.sh\"")

local function on_enter()
  if is_playing then
    return
  end
  interrupt = interrupt + 1
  animate_detail(true)
end

local function on_exit()
  if is_playing then
    return
  end
  Sbar.delay(2, function()
    if not is_playing then
      animate_detail(false)
    end
  end)
end

local function toggle_popup()
  media_cover:set({ popup = { drawing = "toggle" } })
end

media_cover:subscribe("mouse.entered", on_enter)
media_cover:subscribe("mouse.exited", on_exit)
media_cover:subscribe("mouse.clicked", toggle_popup)
media_cover:subscribe("mouse.exited.global", function()
  media_cover:set({ popup = { drawing = false } })
end)

media_title:subscribe("mouse.entered", on_enter)
media_title:subscribe("mouse.exited", on_exit)
media_title:subscribe("mouse.clicked", toggle_popup)

media_artist:subscribe("mouse.entered", on_enter)
media_artist:subscribe("mouse.exited", on_exit)
media_artist:subscribe("mouse.clicked", toggle_popup)
