local colors = require("colors")
local icons = require("icons")
local settings = require("settings")

local menu_watcher = Sbar.add("item", "menu.watcher", {
  drawing = false,
  updates = false,
})

local space_menu_swap = Sbar.add("item", "menu.swap", {
  drawing = false,
  updates = true,
})

Sbar.add("event", "swap_menus_and_spaces")

local max_items = 15
local menu_items = {}
for i = 1, max_items, 1 do
  local menu = Sbar.add("item", "menu." .. i, {
    drawing = false,
    padding_left = 2,
    padding_right = 2,
    icon = { drawing = false },
    label = {
      color = colors.white,
      font = {
        family = settings.font.text,
        style = i == 1 and "Bold" or "SemiBold",
        size = 12.0,
      },
      padding_left = 6,
      padding_right = 6,
    },
    click_script = "$CONFIG_DIR/helpers/menus/bin/menus -s " .. i,
  })
  menu_items[i] = menu
end

local menu_close = Sbar.add("item", "menu.close", {
  drawing = false,
  padding_left = settings.capsule.item_gap,
  padding_right = settings.capsule.pad_x,
  icon = {
    string = icons.close,
    color = colors.grey,
    font = { family = settings.font.icons, style = "Bold", size = 11.0 },
    padding_left = 2,
    padding_right = 2,
  },
  label = { drawing = false },
})

menu_close:subscribe("mouse.clicked", function(_)
  Sbar.trigger("swap_menus_and_spaces")
end)

local function hide_menu_items()
  for i = 1, max_items, 1 do
    menu_items[i]:set({ drawing = false })
  end
  menu_close:set({ drawing = false })
end

local function update_menus()
  Sbar.exec("$CONFIG_DIR/helpers/menus/bin/menus -l", function(menus)
    hide_menu_items()
    local id = 1
    for menu in string.gmatch(menus, "[^\r\n]+") do
      if id <= max_items then
        menu_items[id]:set({ label = { string = menu }, drawing = true })
        id = id + 1
      else
        break
      end
    end
    menu_close:set({ drawing = true })
  end)
end

menu_watcher:subscribe("front_app_switched", update_menus)

local menus_visible = false
space_menu_swap:subscribe("swap_menus_and_spaces", function(_)
  menus_visible = not menus_visible
  if menus_visible then
    menu_watcher:set({ updates = true })
    Sbar.set("/space\\..*/", { drawing = false })
    Sbar.set("left.space", { drawing = false })
    Sbar.set("front_app", { drawing = false })
    update_menus()
  else
    menu_watcher:set({ updates = false })
    hide_menu_items()
    Sbar.set("/space\\..*/", { drawing = true })
    Sbar.set("left.space", { drawing = true })
    Sbar.set("front_app", { drawing = true })
  end
end)
