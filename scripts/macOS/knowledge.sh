#!/bin/bash
set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/.bun/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
rex="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
root="$HOME/Knowledge"
[[ -f "$root/README.md" ]] || exit 1

# Repeated key presses during startup should not create duplicate sessions.
lock="${TMPDIR:-/tmp}/rex-knowledge-$UID.lock"
shlock -p "$$" -f "$lock" || exit 0
trap 'rm -f "$lock"' EXIT

open -a Rex
for ((i = 0; i < 50; i++)); do
  client=$("$rex" client ls --json | jq -r 'first(.clients[] |
    select(.info.kind == "app" and .info.platform == "macos" and .connection_state == "connected")
    | .client_id) // empty')
  [[ -n "$client" ]] && break
  sleep 0.1
done
[[ -n "$client" ]] || exit 1

session=$("$rex" ls --json | jq -r 'first(.sessions[] |
  select((.label // "" | ascii_downcase) == "knowledge") | .session_id) // empty')
if [[ -z "$session" ]]; then
  # Rex's non-interactive shell may lack the Home Manager and Homebrew paths.
  session=$("$rex" new knowledge --cwd "$root" --json --shell=none -- /usr/bin/env "PATH=$PATH" nvim README.md | jq -er '.session_id')
fi
"$rex" -C "$client" do session.select session_id="$session"
