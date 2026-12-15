-- Loaded from Nix-linked pkgs.sketchybar-app-font (hosts/mac-ycf/sketchybar.nix)
local data_home = os.getenv("XDG_DATA_HOME") or ((os.getenv("HOME") or "") .. "/.local/share")
local ok, icon_map = pcall(dofile, data_home .. "/sketchybar/icon_map.lua")
if ok and type(icon_map) == "table" then
  return icon_map
end

return {
  ["Default"] = ":default:",
}
