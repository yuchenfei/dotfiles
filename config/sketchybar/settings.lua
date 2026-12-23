local font = {
  text = "Maple Mono NF CN",
  numbers = "Maple Mono NF CN",
  icons = "SF Pro",
  nerd = "Symbols Nerd Font",
  nerd_size = 15.0,
}

font.nerd_icon = {
  family = font.nerd,
  style = "Regular",
  size = font.nerd_size,
}

local popup_font_size = 12.0

return {
  -- Color palette (defined in themes.lua):
  -- "pe8er_screenshot", "catppuccin_macchiato", "pe8er_dracula", "pe8er_tokyo_night", "pe8er_rose_pine"
  theme = "pe8er_screenshot",

  bar = {
    height = 32,
    y_offset = 3,
    padding_x = 10,
    blur_radius = 0,
    notch_width = 200,
  },

  capsule = {
    height = 26,
    corner_radius = 9,
    border_width = 0,
    pad_x = 8, -- outer horizontal padding at the left/right edges of each capsule
    item_gap = 5, -- per-side gap between items inside a capsule (visual gap = item_gap * 2)
    status_item_gap = 3, -- per side between volume, battery and clock
    gap = 5, -- space between separate capsules
  },

  popup = {
    y_offset = 5,
    blur_radius = 20,
    border_width = 0,
    corner_radius = 9,
    font_size = popup_font_size,
    key_font = { family = font.text, style = "Regular", size = popup_font_size },
    val_font = { family = font.numbers, style = "SemiBold", size = popup_font_size },
  },

  graph = {
    width = 42,
    height = 22,
    label_size = 9.0,
  },

  spaces = {
    single_label_width = 24, -- one app glyph including label padding
    icon_pad_l = 5,
    icon_pad_r = 4,
    label_pad_l = 2,
    label_pad_r = 6,
  },

  paddings = {
    item = 5,
    icon = 3,
    label = 3,
  },

  font = font,

  wifi = {
    interface = "en0",
    update_freq = 2.0,
  },

  disk = {
    update_freq = 60,
    warn = 75,
    critical = 90,
  },

  battery = {
    icon_width = 14,
    style = "Nerd", -- "Nerd" (10-step Nerd Font), "Normal" (5-step SF Symbols), "AlDente" (alias)
    show_percentage = false,
  },

  volume = {
    icon_width = 24,
    show_percentage = false,
  },

  media = {
    fade_frames = 12,
    collapse_delay = 0.8,
    whitelist = {
      ["com.apple.Music"] = true,
    },
  },

  rex_agents = {
    state_file = "/tmp/rex-agents.tsv",
    max_rows = 12,
    show_idle = true,
    status_icon_size = 15.0,
  },

  ai_quota = {
    url = "http://127.0.0.1:3425/v1/magpie/quotas?kept=1&holds=0",
    refresh_url = "http://127.0.0.1:3425/v1/magpie/quotas/refresh?provider=",
    update_freq = 60,
    refresh_freq = 180,
    warn = 25,
    critical = 10,
    stale_minutes = 30,
  },
}
