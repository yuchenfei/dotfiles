local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

local ram = Sbar.add("graph", "ram", settings.graph.width, {
  position = "right",
  padding_left = settings.capsule.item_gap,
  padding_right = settings.capsule.item_gap,
  icon = {
    string = icons.ram,
    font = settings.font.nerd_icon,
    padding_left = 0,
  },
  label = {
    padding_right = 0,
    y_offset = 4,
    font = {
      family = settings.font.numbers,
      style = "Bold",
      size = settings.graph.label_size,
    },
    string = "ram ??%",
    width = 0,
    align = "right",
  },
  background = {
    drawing = true,
    color = { alpha = 0 },
    border_color = { alpha = 0 },
    height = settings.graph.height,
  },
  graph = { color = colors.green },
  update_freq = 5,
})

local function update_ram()
  Sbar.exec("sysctl -n kern.memorystatus_vm_pressure_level; memory_pressure | grep 'free percentage'", function(output)
    local level = tonumber(output:match("^(%d+)"))
    local free_pct = tonumber(output:match("(%d+)%%"))
    if not free_pct then
      return
    end

    local pressure = math.min(math.max(100 - free_pct, 0), 100)
    ram:push({ pressure / 100. })

    local color = colors.green
    if level == 4 then
      color = colors.red
    elseif level == 2 then
      color = colors.yellow
    end

    local lead = pressure < 10 and "0" or ""
    ram:set({
      graph = { color = color },
      label = "ram " .. lead .. pressure .. "%",
    })
  end)
end

ram:subscribe({ "forced", "routine", "system_woke" }, update_ram)

ram:subscribe("mouse.clicked", function(_)
  Sbar.exec("open -a 'Activity Monitor'")
end)
