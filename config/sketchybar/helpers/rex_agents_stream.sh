#!/usr/bin/env bash
set -u

# Sbar.exec arms a 60-second alarm that survives exec. This watcher is long-lived.
trap '' ALRM

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WATCHER="$SCRIPT_DIR/rex_agents_watcher.lua"
STATE_FILE="${REX_AGENTS_STATE_FILE:-/tmp/rex-agents.tsv}"
PID_FILE="${STATE_FILE}.pid"
export REX_AGENTS_STATE_FILE="$STATE_FILE"
printf '%s\n' "$$" >"$PID_FILE"

resolve_rex() {
  if command -v rex >/dev/null 2>&1; then
    command -v rex
    return 0
  fi
  local candidate="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  if [ -x "$candidate" ]; then
    printf '%s\n' "$candidate"
    return 0
  fi
  return 1
}

child_pid=""
kill_tree() {
  local pid=$1 child
  for child in $(pgrep -P "$pid" 2>/dev/null); do
    kill_tree "$child"
  done
  kill "$pid" 2>/dev/null || true
}

cleanup() {
  trap - EXIT INT TERM
  if [ -n "$child_pid" ]; then
    kill_tree "$child_pid"
  fi
  exit 0
}
trap cleanup EXIT INT TERM

clear_state() {
  if [ "$(cat "$PID_FILE" 2>/dev/null || true)" != "$$" ]; then
    return 0
  fi
  printf 'COUNTS\t0\t0\t0\t0\t0\n' >"${STATE_FILE}.tmp.$$" \
    && mv "${STATE_FILE}.tmp.$$" "$STATE_FILE"
  sketchybar --trigger rex_agents_changed >/dev/null 2>&1 || true
}

while true; do
  REX_BIN="$(resolve_rex || true)"
  if [ -z "$REX_BIN" ]; then
    clear_state
    sleep 10
    continue
  fi

  "$REX_BIN" do --all --autostart=false "$WATCHER" >/dev/null 2>&1 &
  child_pid=$!
  wait "$child_pid"
  rc=$?
  child_pid=""

  if [ "$rc" -eq 130 ] || [ "$rc" -eq 143 ]; then
    exit 0
  fi

  clear_state
  sleep 3
done
