local icons = require("icons")
local colors = require("colors")
local settings = require("settings")
local shell_quote = require("helpers.shell_quote")

local state_file = settings.rex_agents.state_file
local max_rows = settings.rex_agents.max_rows
local show_idle = settings.rex_agents.show_idle

Sbar.exec(
  "pkill -f '[h]elpers/rex_agents_stream\\.sh' >/dev/null 2>&1; "
    .. "pkill -f '[h]elpers/rex_agents_watcher\\.lua' >/dev/null 2>&1; "
    .. "REX_AGENTS_STATE_FILE="
    .. shell_quote(state_file)
    .. " exec $CONFIG_DIR/helpers/rex_agents_stream.sh >/dev/null 2>&1"
)

-- Visual left-to-right priority order inside the capsule.
-- For position = "q" (left of notch), items grow right-to-left.
local STATES = {
  { key = "blocked", symbol = icons.rex.blocked, color = colors.orange },
  { key = "error", symbol = icons.rex.error, color = colors.red },
  { key = "done", symbol = icons.rex.done, color = colors.green },
  { key = "working", symbol = icons.rex.working, color = colors.blue },
  { key = "idle", symbol = icons.rex.idle, color = colors.grey },
}

local STATE_STYLE = {}
for _, st in ipairs(STATES) do
  STATE_STYLE[st.key] = st
end

local badge_font = {
  family = settings.font.numbers,
  style = "SemiBold",
  size = 11.0,
}

local badges = {}
for i = #STATES, 1, -1 do
  local st = STATES[i]
  badges[st.key] = Sbar.add("item", "rex_agents." .. st.key, {
    drawing = false,
    position = "q",
    padding_left = 2,
    padding_right = 2,
    icon = {
      string = st.symbol,
      font = { family = settings.font.numbers, style = "SemiBold", size = settings.rex_agents.status_icon_size },
      color = st.color,
      padding_left = 0,
      padding_right = 1,
    },
    label = {
      font = badge_font,
      color = st.color,
      padding_left = 0,
      padding_right = 0,
    },
  })
end

local rex_icon = Sbar.add("item", "rex_agents.icon", {
  drawing = false,
  updates = true,
  position = "q",
  padding_left = settings.capsule.pad_x,
  padding_right = 4,
  icon = {
    string = icons.rex.agent,
    color = colors.white,
    font = settings.font.nerd_icon,
    padding_left = 0,
    padding_right = 0,
  },
  label = { drawing = false },
  popup = { align = "right" },
})

local popup_rows = {}
local current_agents = {}

local function focus_agent(agent)
  if not agent or not agent.session_id or not agent.block_id then
    return
  end
  rex_icon:set({ popup = { drawing = false } })
  local cmd = table.concat({
    '"$CONFIG_DIR/helpers/rex_focus_agent.sh"',
    shell_quote(agent.session_id),
    shell_quote(agent.window_id),
    shell_quote(agent.block_id),
    shell_quote(agent.layer_id),
    shell_quote(agent.layer_kind),
    shell_quote(agent.layer_state),
  }, " ")
  Sbar.exec(cmd)
end

for i = 1, max_rows do
  local row = Sbar.add("item", "rex_agents.row." .. i, {
    drawing = false,
    position = "popup." .. rex_icon.name,
    padding_left = 6,
    padding_right = 6,
    background = {
      color = colors.transparent,
      corner_radius = 6,
      height = 24,
    },
    icon = {
      width = 16,
      align = "center",
      font = { family = settings.font.text, style = "SemiBold", size = settings.popup.font_size },
      padding_left = 2,
      padding_right = 4,
    },
    label = {
      align = "left",
      color = colors.white,
      font = settings.popup.key_font,
      max_chars = 46,
      padding_left = 0,
      padding_right = 4,
    },
  })

  row:subscribe("mouse.entered", function()
    row:set({ background = { color = colors.bg1 } })
  end)
  row:subscribe("mouse.exited", function()
    row:set({ background = { color = colors.transparent } })
  end)
  row:subscribe("mouse.clicked", function()
    focus_agent(current_agents[i])
  end)

  popup_rows[i] = row
end

local function split_tsv(line)
  local fields = {}
  local start = 1
  while true do
    local pos = line:find("\t", start, true)
    if not pos then
      fields[#fields + 1] = line:sub(start)
      break
    end
    fields[#fields + 1] = line:sub(start, pos - 1)
    start = pos + 1
  end
  return fields
end

local function parse_state_file()
  local counts = { blocked = 0, error = 0, done = 0, working = 0, idle = 0 }
  local agents = {}

  local f = io.open(state_file, "r")
  if not f then
    return counts, agents
  end

  for line in f:lines() do
    local fields = split_tsv(line)
    if fields[1] == "COUNTS" then
      counts.blocked = tonumber(fields[2]) or 0
      counts.error = tonumber(fields[3]) or 0
      counts.done = tonumber(fields[4]) or 0
      counts.working = tonumber(fields[5]) or 0
      counts.idle = tonumber(fields[6]) or 0
    elseif fields[1] == "AGENT" then
      agents[#agents + 1] = {
        state = fields[2] or "idle",
        session_label = fields[3] or "",
        app = fields[4] or "agent",
        msg = fields[5] or "",
        session_id = fields[6] or "",
        window_id = fields[7] or "",
        block_id = fields[8] or "",
        layer_id = fields[9] or "",
        layer_kind = fields[10] or "",
        layer_state = fields[11] or "",
      }
    end
  end

  f:close()
  return counts, agents
end

local function render()
  local counts, agents = parse_state_file()
  current_agents = agents

  local visible_keys = {}
  local top_color = nil

  for _, st in ipairs(STATES) do
    local count = counts[st.key] or 0
    if st.key == "idle" and not show_idle then
      count = 0
    end
    if count > 0 then
      if not top_color then
        top_color = st.color
      end
      visible_keys[#visible_keys + 1] = st.key
    end
  end

  local visible = #visible_keys > 0
  local rightmost_key = visible_keys[#visible_keys]

  rex_icon:set({
    drawing = visible,
    icon = { color = top_color or colors.white },
  })

  if not visible then
    rex_icon:set({ popup = { drawing = false } })
  end

  for _, st in ipairs(STATES) do
    local count = counts[st.key] or 0
    if st.key == "idle" and not show_idle then
      count = 0
    end
    local show = count > 0
    badges[st.key]:set({
      drawing = show,
      padding_left = 2,
      padding_right = (st.key == rightmost_key) and settings.capsule.pad_x or 3,
      label = { string = tostring(count) },
    })
  end

  for i = 1, max_rows do
    local agent = agents[i]
    if agent then
      local style = STATE_STYLE[agent.state] or STATE_STYLE.idle
      local text = agent.session_label .. " · " .. agent.app
      if agent.msg ~= "" then
        text = text .. " — " .. agent.msg
      end
      popup_rows[i]:set({
        drawing = true,
        icon = { string = style.symbol, color = style.color },
        label = { string = text },
      })
    else
      popup_rows[i]:set({ drawing = false })
    end
  end
end

local function on_click(env)
  if env.BUTTON == "right" then
    focus_agent(current_agents[1])
    return
  end
  rex_icon:set({ popup = { drawing = "toggle" } })
end

rex_icon:subscribe({ "forced", "rex_agents_changed", "system_woke" }, render)
rex_icon:subscribe("mouse.clicked", on_click)
rex_icon:subscribe("mouse.exited.global", function()
  rex_icon:set({ popup = { drawing = false } })
end)

for _, st in ipairs(STATES) do
  badges[st.key]:subscribe("mouse.clicked", on_click)
end
