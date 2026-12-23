local colors = require("colors")
local settings = require("settings")

local cfg = settings.ai_quota

local tag_font = {
  family = settings.font.text,
  style = "SemiBold",
  size = 10.5,
}

local pct_font = {
  family = settings.font.numbers,
  style = "SemiBold",
  size = 11.0,
}

local popup_header_font = {
  family = settings.font.text,
  style = "SemiBold",
  size = settings.popup.font_size,
}

local popup_meta_font = {
  family = settings.font.numbers,
  style = "Regular",
  size = settings.popup.font_size - 1.0,
}

-- For position = "q" (left of notch), items grow right-to-left.
-- Add agy first (right side of capsule), then codex (left side of capsule)
-- so visual left-to-right order is [C 89·52  G 93·33].
local agy = Sbar.add("item", "ai_quota.agy", {
  position = "q",
  padding_left = settings.capsule.item_gap,
  padding_right = settings.capsule.pad_x,
  icon = {
    string = "G",
    color = colors.grey,
    font = tag_font,
    padding_left = 0,
    padding_right = 3,
  },
  label = {
    string = "--·--",
    color = colors.grey,
    font = pct_font,
    padding_left = 0,
    padding_right = 0,
  },
})

local codex = Sbar.add("item", "ai_quota.codex", {
  position = "q",
  padding_left = settings.capsule.pad_x,
  padding_right = settings.capsule.item_gap,
  icon = {
    string = "C",
    color = colors.grey,
    font = tag_font,
    padding_left = 0,
    padding_right = 3,
  },
  label = {
    string = "--·--",
    color = colors.grey,
    font = pct_font,
    padding_left = 0,
    padding_right = 0,
  },
  popup = { align = "right" },
  update_freq = cfg.update_freq,
})

local function add_popup_header(name, title)
  return Sbar.add("item", name, {
    position = "popup." .. codex.name,
    icon = {
      string = title,
      width = 140,
      align = "left",
      color = colors.white,
      font = popup_header_font,
    },
    label = {
      string = "--",
      width = 130,
      align = "right",
      color = colors.grey,
      font = popup_meta_font,
    },
  })
end

local function add_popup_row(name, key, drawing)
  return Sbar.add("item", name, {
    drawing = drawing ~= false,
    position = "popup." .. codex.name,
    icon = {
      string = key,
      width = 120,
      align = "left",
      color = colors.grey,
      font = settings.popup.key_font,
    },
    label = {
      string = "--",
      width = 150,
      align = "right",
      color = colors.white,
      font = settings.popup.val_font,
    },
  })
end

local rows = {
  codex_header = add_popup_header("ai_quota.codex.header", "Codex"),
  codex_5h = add_popup_row("ai_quota.codex.w1", "  5 hours"),
  codex_7d = add_popup_row("ai_quota.codex.w2", "  7 days"),
  codex_resets = add_popup_row("ai_quota.codex.resets", "  Resets", false),
  agy_header = add_popup_header("ai_quota.agy.header", "Antigravity"),
  agy_g5h = add_popup_row("ai_quota.agy.w1", "  Gemini 5h"),
  agy_g7d = add_popup_row("ai_quota.agy.w2", "  Gemini 7d"),
  agy_c5h = add_popup_row("ai_quota.agy.w3", "  Claude/GPT 5h"),
  agy_c7d = add_popup_row("ai_quota.agy.w4", "  Claude/GPT 7d"),
}

local function local_tz_offset()
  local now = os.time()
  local utc = os.date("!*t", now)
  local loc = os.date("*t", now)
  utc.isdst = false
  loc.isdst = false
  return os.difftime(os.time(loc), os.time(utc))
end

local function parse_iso8601(str)
  if type(str) ~= "string" then
    return nil
  end
  local y, m, d, H, M, S, rest = str:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)(.*)$")
  if not y then
    return nil
  end
  local iso_offset = 0
  if rest then
    rest = rest:gsub("^%.%d+", "")
    if rest ~= "Z" and rest ~= "" then
      local sign, oh, om = rest:match("^([%+%-])(%d%d):?(%d%d)$")
      if sign then
        iso_offset = (tonumber(oh) * 3600 + tonumber(om) * 60) * (sign == "-" and -1 or 1)
      end
    end
  end
  local t = os.time({
    year = tonumber(y),
    month = tonumber(m),
    day = tonumber(d),
    hour = tonumber(H),
    min = tonumber(M),
    sec = tonumber(S),
    isdst = false,
  })
  return t + local_tz_offset() - iso_offset
end

local function format_duration(seconds)
  if not seconds or seconds <= 0 then
    return "now"
  end
  local mins = math.floor(seconds / 60)
  if mins < 60 then
    return string.format("%dm", math.max(mins, 1))
  end
  local hours = math.floor(mins / 60)
  local rem_mins = mins % 60
  if hours < 24 then
    if rem_mins == 0 then
      return string.format("%dh", hours)
    end
    return string.format("%dh %dm", hours, rem_mins)
  end
  local days = math.floor(hours / 24)
  local rem_hours = hours % 24
  if rem_hours == 0 then
    return string.format("%dd", days)
  end
  return string.format("%dd %dh", days, rem_hours)
end

local function format_age(epoch, now)
  if not epoch then
    return "--", false
  end
  local diff = math.max(now - epoch, 0)
  local stale = (diff / 60) >= cfg.stale_minutes
  if diff < 60 then
    return "just now", stale
  end
  local text = format_duration(diff) .. " ago"
  if stale then
    text = "⚠ " .. text
  end
  return text, stale
end

local function pct_color(remaining, stale)
  if stale then
    return colors.grey
  end
  if not remaining then
    return colors.grey
  end
  if remaining <= cfg.critical then
    return colors.red
  end
  if remaining <= cfg.warn then
    return colors.orange
  end
  return colors.white
end

local function find_window(windows, name)
  if type(windows) ~= "table" then
    return nil
  end
  for _, w in ipairs(windows) do
    if w.name == name then
      return w
    end
  end
  return nil
end

local function window_remaining(win)
  return win and tonumber(win.remaining) or nil
end

local function fmt_pct(val)
  if not val then
    return "--"
  end
  return tostring(math.floor(val + 0.5))
end

local function set_window_row(row, win, now, stale)
  if not win or not tonumber(win.remaining) then
    row:set({ label = { string = "--", color = colors.grey } })
    return
  end
  local rem = math.floor(tonumber(win.remaining) + 0.5)
  local text = string.format("%d%%", rem)
  local reset_epoch = parse_iso8601(win.resetsAt)
  if reset_epoch and reset_epoch > now then
    text = string.format("%d%%  (%s)", rem, format_duration(reset_epoch - now))
  end
  row:set({
    label = {
      string = text,
      color = pct_color(rem, stale),
    },
  })
end

local function set_offline()
  codex:set({ label = { string = "--·--", color = colors.grey } })
  agy:set({ label = { string = "--·--", color = colors.grey } })
  rows.codex_header:set({ label = { string = "offline", color = colors.grey } })
  rows.agy_header:set({ label = { string = "offline", color = colors.grey } })
end

local function render_provider(bar_item, entry, rem_5h, rem_7d, now)
  if not entry then
    bar_item:set({ label = { string = "--·--", color = colors.grey } })
    return "--", false
  end
  local read_epoch = parse_iso8601(entry.readAt)
  local age_text, stale = format_age(read_epoch, now)
  if not rem_5h and not rem_7d then
    bar_item:set({ label = { string = "--·--", color = colors.grey } })
    return age_text, stale
  end
  local bottleneck = rem_5h
  if rem_7d and (not bottleneck or rem_7d < bottleneck) then
    bottleneck = rem_7d
  end
  local rounded = bottleneck and math.floor(bottleneck + 0.5) or nil
  local label = fmt_pct(rem_5h) .. "·" .. fmt_pct(rem_7d)
  if stale then
    label = "⚠" .. label
  end
  bar_item:set({
    label = {
      string = label,
      color = pct_color(rounded, stale),
    },
  })
  return age_text, stale
end

local refresh_state = {
  codex = { last = 0, inflight = false },
  ["agy-tui"] = { last = 0, inflight = false },
}

local update_quota

local function refresh_provider(provider, force)
  if not cfg.refresh_url or cfg.refresh_url == "" then
    return
  end
  local state = refresh_state[provider]
  if not state or state.inflight then
    return
  end
  local now = os.time()
  if not force and (now - state.last) < cfg.refresh_freq then
    return
  end
  state.inflight = true
  local cmd = "/usr/bin/curl -sf -X POST --max-time 60 '" .. cfg.refresh_url .. provider .. "'"
  Sbar.exec(cmd, function(_, exit_code)
    state.inflight = false
    state.last = os.time()
    if exit_code == 0 then
      update_quota(false)
    end
  end)
end

local function maybe_refresh(provider, entry, now)
  if not cfg.refresh_freq or cfg.refresh_freq <= 0 then
    return
  end
  local state = refresh_state[provider]
  if not state then
    return
  end
  local read_epoch = entry and parse_iso8601(entry.readAt) or nil
  if read_epoch and read_epoch > state.last then
    state.last = read_epoch
  end
  if (now - state.last) >= cfg.refresh_freq then
    refresh_provider(provider, false)
  end
end

update_quota = function(allow_refresh)
  local cmd = "/usr/bin/curl -sf --max-time 3 '" .. cfg.url .. "'"
  Sbar.exec(cmd, function(res, exit_code)
    if exit_code ~= 0 or type(res) ~= "table" or type(res.data) ~= "table" then
      set_offline()
      return
    end

    local codex_entry, agy_entry = nil, nil
    for _, entry in ipairs(res.data) do
      if entry.provider == "codex" and not codex_entry then
        codex_entry = entry
      elseif entry.provider == "agy-tui" and not agy_entry then
        agy_entry = entry
      end
    end

    local now = os.time()

    local codex_w5h = codex_entry and find_window(codex_entry.windows, "5 hours") or nil
    local codex_w7d = codex_entry and find_window(codex_entry.windows, "7 days") or nil
    local codex_age, codex_stale =
      render_provider(codex, codex_entry, window_remaining(codex_w5h), window_remaining(codex_w7d), now)
    local codex_title = "Codex"
    if codex_entry and codex_entry.plan and codex_entry.plan ~= "" then
      codex_title = codex_title .. " · " .. codex_entry.plan
    end
    rows.codex_header:set({
      icon = { string = codex_title },
      label = { string = codex_age, color = codex_stale and colors.orange or colors.grey },
    })
    set_window_row(rows.codex_5h, codex_w5h, now, codex_stale)
    set_window_row(rows.codex_7d, codex_w7d, now, codex_stale)

    local reset_count = codex_entry and codex_entry.resets and tonumber(codex_entry.resets.count) or 0
    if reset_count > 0 then
      local until_epoch = parse_iso8601(codex_entry.resets["until"])
      local reset_str = tostring(reset_count)
      if until_epoch and until_epoch > now then
        reset_str = string.format("%d  (%s)", reset_count, format_duration(until_epoch - now))
      end
      rows.codex_resets:set({
        drawing = true,
        label = { string = reset_str, color = colors.blue },
      })
    else
      rows.codex_resets:set({ drawing = false })
    end

    local agy_g5h = agy_entry and find_window(agy_entry.windows, "Gemini · 5 hours") or nil
    local agy_g7d = agy_entry and find_window(agy_entry.windows, "Gemini · 7 days") or nil
    local agy_c5h = agy_entry and find_window(agy_entry.windows, "Claude & GPT · 5 hours") or nil
    local agy_c7d = agy_entry and find_window(agy_entry.windows, "Claude & GPT · 7 days") or nil
    local agy_age, agy_stale =
      render_provider(agy, agy_entry, window_remaining(agy_g5h), window_remaining(agy_g7d), now)
    local agy_title = "Antigravity"
    if agy_entry and agy_entry.plan and agy_entry.plan ~= "" then
      local short_plan = agy_entry.plan:gsub("^Google AI ", "")
      agy_title = agy_title .. " · " .. short_plan
    end
    rows.agy_header:set({
      icon = { string = agy_title },
      label = { string = agy_age, color = agy_stale and colors.orange or colors.grey },
    })
    set_window_row(rows.agy_g5h, agy_g5h, now, agy_stale)
    set_window_row(rows.agy_g7d, agy_g7d, now, agy_stale)
    set_window_row(rows.agy_c5h, agy_c5h, now, agy_stale)
    set_window_row(rows.agy_c7d, agy_c7d, now, agy_stale)

    if allow_refresh ~= false then
      maybe_refresh("codex", codex_entry, now)
      maybe_refresh("agy-tui", agy_entry, now)
    end
  end)
end

local function on_click(env)
  if env.BUTTON == "right" then
    update_quota(false)
    refresh_provider("codex", true)
    refresh_provider("agy-tui", true)
    return
  end
  local drawing = codex:query().popup.drawing
  codex:set({ popup = { drawing = "toggle" } })
  if drawing == "off" then
    update_quota(false)
  end
end

codex:subscribe({ "forced", "routine", "system_woke" }, function()
  update_quota(true)
end)
codex:subscribe("mouse.clicked", on_click)
codex:subscribe("mouse.exited.global", function()
  codex:set({ popup = { drawing = false } })
end)
agy:subscribe("mouse.clicked", on_click)
