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
    color = colors.with_alpha(colors.grey, 0),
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
    color = colors.with_alpha(colors.white, 0),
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
local hovering = false
local expanded = false
local revision = 0

local function layout_detail(show)
  local label = {
    width = show and "dynamic" or 0,
    padding_left = show and 6 or 0,
    padding_right = show and settings.capsule.pad_x or 0,
  }
  media_artist:set({ label = label })
  media_title:set({ label = label })
end

local function fade_detail(show)
  Sbar.animate("sin", settings.media.fade_frames, function()
    media_artist:set({ label = { color = show and colors.grey or colors.with_alpha(colors.grey, 0) } })
    media_title:set({ label = { color = show and colors.white or colors.with_alpha(colors.white, 0) } })
  end)
end

local function set_detail(show)
  if expanded == show then
    return
  end
  expanded = show
  revision = revision + 1
  local current = revision
  -- Resize once before fade-in or after fade-out to avoid per-frame window resizes.
  if show then
    layout_detail(true)
    Sbar.delay(1 / 60, function()
      if expanded then
        fade_detail(true)
      end
    end)
  else
    fade_detail(false)
    Sbar.delay(settings.media.fade_frames / 60, function()
      if revision == current then
        layout_detail(false)
      end
    end)
  end
end

local current_app = "None"
media_cover:subscribe("media_stream_changed", function(env)
  current_app = env.identifier
  if not whitelist[current_app] then
    is_playing = false
    hovering = false
    expanded = false
    revision = revision + 1
    layout_detail(false)
    media_artist:set({ drawing = false, label = { string = "", color = colors.with_alpha(colors.grey, 0) } })
    media_title:set({ drawing = false, label = { string = "", color = colors.with_alpha(colors.white, 0) } })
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
    set_detail(is_playing or hovering)
  end
end)

media_cover:subscribe("media_cover_changed", function(env)
  if whitelist[current_app] then
    media_cover:set({ background = { image = { string = env.cover, drawing = true } } })
  end
end)

Sbar.exec("pkill -f '[h]elpers/media_stream\\.sh' >/dev/null 2>&1; exec \"$CONFIG_DIR/helpers/media_stream.sh\"")

local function on_enter()
  if not whitelist[current_app] then
    return
  end
  hovering = true
  revision = revision + 1
  set_detail(true)
end

local function on_exit()
  hovering = false
  if is_playing or not expanded then
    return
  end
  local current = revision
  Sbar.delay(settings.media.collapse_delay, function()
    if revision == current and not is_playing and not hovering then
      set_detail(false)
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
