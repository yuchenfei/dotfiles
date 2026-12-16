-- Standalone color palettes for SketchyBar.
-- Select the active theme via `theme` in `settings.lua`.
-- Color picker reference: https://felixkratz.github.io/SketchyBar/config/tricks#color-picker
return {
  -- Original setup: Catppuccin Macchiato accents on Mocha base (#1e1e2e)
  catppuccin_macchiato = {
    black = 0xff181926,
    white = 0xffcad3f5,
    red = 0xffed8796,
    green = 0xffa6da95,
    blue = 0xff8aadf4,
    yellow = 0xffeed49f,
    orange = 0xfff5a97f,
    magenta = 0xffc6a0f6,
    grey = 0xff939ab7,
    accent = 0xffed8796,
    status_ok = 0xffa6da95,

    bar = {
      bg = 0xd01e1e2e,
      border = 0xff494d64,
    },
    capsule = {
      bg = 0xd81e1e2e,
      border = 0x40494d64,
    },
    popup = {
      bg = 0xff1e1e2e,
      border = 0xffcad3f5,
    },
    bg1 = 0x803c3e4f,
    bg2 = 0xff494d64,
  },

  -- Pe8er Discussion #47 screenshot style (Dec 2023):
  -- Neutral translucent dark slate pills + monochrome white status icons + soft pastel green active highlight.
  pe8er_screenshot = {
    black = 0xff1f2329,
    white = 0xfff0f2f5,
    red = 0xffe06c75,
    green = 0xffb4e380,
    blue = 0xff7ec8e3,
    yellow = 0xffe5c07b,
    orange = 0xffefa06b,
    magenta = 0xffc678dd,
    grey = 0x99f0f2f5,
    accent = 0xffb4e380,
    status_ok = 0xfff0f2f5,

    bar = {
      bg = 0xb01f2329,
      border = 0x33ffffff,
    },
    capsule = {
      bg = 0xb01f2329,
      border = 0x33ffffff,
    },
    popup = {
      bg = 0xc81f2329,
      border = 0x33ffffff,
    },
    bg1 = 0x26ffffff,
    bg2 = 0xff3b4048,
  },

  -- Pe8er default: Dracula Refined (https://github.com/Pe8er/dotfiles)
  -- Uses Dracula cyan (#8be9fd) as primary accent and comment (#6272a4) for muted labels.
  pe8er_dracula = {
    black = 0xff282a36,
    white = 0xfff8f8f2,
    red = 0xffff5555,
    green = 0xff50fa7b,
    blue = 0xff8be9fd,
    yellow = 0xfff1fa8c,
    orange = 0xffffb86c,
    magenta = 0xffbd93f9,
    grey = 0xff6272a4,

    bar = {
      bg = 0xd0282a36,
      border = 0xff44475a,
    },
    capsule = {
      bg = 0xd8282a36,
      border = 0x4044475a,
    },
    popup = {
      bg = 0xe6282a36,
      border = 0xff6272a4,
    },
    bg1 = 0x9944475a,
    bg2 = 0xff44475a,
  },

  -- Pe8er preset: Tokyo Night
  pe8er_tokyo_night = {
    black = 0xff24283b,
    white = 0xffc0caf5,
    red = 0xfff7768e,
    green = 0xff9fe044,
    blue = 0xff7dcfff,
    yellow = 0xfffaba4a,
    orange = 0xffff9e64,
    magenta = 0xff9d7cd8,
    grey = 0xff565f89,

    bar = {
      bg = 0xd024283b,
      border = 0xff414868,
    },
    capsule = {
      bg = 0xd824283b,
      border = 0x40414868,
    },
    popup = {
      bg = 0xe624283b,
      border = 0xff565f89,
    },
    bg1 = 0x99414868,
    bg2 = 0xff414868,
  },

  -- Pe8er preset: Rose Pine
  pe8er_rose_pine = {
    black = 0xff26233a,
    white = 0xffe0def4,
    red = 0xffeb6f92,
    green = 0xffb4d99c,
    blue = 0xff9ccfd8,
    yellow = 0xfff6c177,
    orange = 0xffd7827e,
    magenta = 0xffc4a7e7,
    grey = 0xff6e6a86,

    bar = {
      bg = 0xd026233a,
      border = 0xff524f67,
    },
    capsule = {
      bg = 0xd826233a,
      border = 0x40524f67,
    },
    popup = {
      bg = 0xe626233a,
      border = 0xff6e6a86,
    },
    bg1 = 0x99524f67,
    bg2 = 0xff524f67,
  },
}
