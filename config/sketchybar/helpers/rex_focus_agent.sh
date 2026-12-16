#!/usr/bin/env bash
set -u

SESSION_ID="${1:-}"
WINDOW_ID="${2:-}"
BLOCK_ID="${3:-}"
LAYER_ID="${4:-}"
LAYER_KIND="${5:-}"
LAYER_STATE="${6:-}"

[ -z "$SESSION_ID" ] || [ -z "$BLOCK_ID" ] && exit 0

if command -v rex >/dev/null 2>&1; then
  REX_BIN="$(command -v rex)"
else
  REX_BIN="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
fi
[ -x "$REX_BIN" ] || exit 1

export REX_FOCUS_SID="$SESSION_ID"
export REX_FOCUS_WID="$WINDOW_ID"
export REX_FOCUS_BID="$BLOCK_ID"
export REX_FOCUS_LID="$LAYER_ID"
export REX_FOCUS_LKIND="$LAYER_KIND"
export REX_FOCUS_LSTATE="$LAYER_STATE"

"$REX_BIN" do -s "$SESSION_ID" --autostart=false -e '
local sid = os.getenv("REX_FOCUS_SID")
local wid = os.getenv("REX_FOCUS_WID")
local bid = os.getenv("REX_FOCUS_BID")
local lid = os.getenv("REX_FOCUS_LID")
local lkind = os.getenv("REX_FOCUS_LKIND")
local lstate = os.getenv("REX_FOCUS_LSTATE")

if lkind == "floating" and lstate == "minimized" and lid and lid ~= "" then
  pcall(rex.session.set_layer_state, {
    session_id = sid,
    layer_id = lid,
    state = "normal",
    focus = true,
  })
end

pcall(rex.session.focus_block, {
  session_id = sid,
  block_id = bid,
})

local ok_cl, cl = pcall(rex.call, "client.list", {})
if ok_cl and type(cl) == "table" then
  local app_cid = nil
  for _, c in ipairs(cl.clients or {}) do
    if c.info and c.info.kind == "app" then
      app_cid = c.client_id
      if c.info.platform == "macos" then
        break
      end
    end
  end
  if app_cid then
    local args = { session_id = sid }
    if wid and wid ~= "" then
      args.window_id = wid
    end
    pcall(rex.call, "client.perform", {
      client_id = app_cid,
      action = "session.select",
      args = args,
      origin = "cli",
      timeout_ms = 3000,
    })
  end
end
' >/dev/null 2>&1 || true

open -a Rex >/dev/null 2>&1 || true
