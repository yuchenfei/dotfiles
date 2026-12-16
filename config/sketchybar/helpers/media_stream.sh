#!/usr/bin/env bash
set -u

# Sbar.exec arms a 60-second alarm that survives exec. This watcher is long-lived.
trap '' ALRM

COVER_DIR="/tmp/cover"
mkdir -p "$COVER_DIR" || exit 1
rm -f "$COVER_DIR"/cover-* "$COVER_DIR"/cover.tmp.* "$COVER_DIR"/stream.*.fifo

fifo="$COVER_DIR/stream.$$.fifo"
mkfifo "$fifo" || exit 1

pipe_pid=""
kill_tree() {
  local pid=$1 child
  for child in $(pgrep -P "$pid" 2>/dev/null); do
    kill_tree "$child"
  done
  kill "$pid" 2>/dev/null || true
}

cleanup() {
  trap - EXIT INT TERM
  if [ -n "$pipe_pid" ]; then
    kill_tree "$pipe_pid"
  fi
  rm -f "$fifo" "$COVER_DIR/cover.tmp.$$"
}
trap cleanup EXIT INT TERM

(
  media-control stream | jq --unbuffered -j '
    (.diff == false | tostring), "\u0000",
    ((.payload | length == 0) | tostring), "\u0000",
    (.payload.bundleIdentifier // ""), "\u0000",
    (.payload.title // ""), "\u0000",
    (.payload.artist // ""), "\u0000",
    (if .payload.playing == null then "" else (.payload.playing | tostring) end), "\u0000",
    (.payload.artworkData // ""), "\u0000"
  '
) >"$fifo" &
pipe_pid=$!

exec 3<"$fifo"

index=0
prev_cover=""
old_cover=""

while IFS= read -r -d '' is_full <&3 \
  && IFS= read -r -d '' is_empty <&3 \
  && IFS= read -r -d '' identifier <&3 \
  && IFS= read -r -d '' title <&3 \
  && IFS= read -r -d '' artist <&3 \
  && IFS= read -r -d '' playing <&3 \
  && IFS= read -r -d '' artwork <&3; do
  if [ "$is_full" = "true" ]; then
    if [ "$is_empty" = "true" ] || [ -z "$identifier" ]; then
      identifier="None"
      title=""
      artist=""
    fi
    sketchybar --trigger media_stream_changed identifier="$identifier" title="$title" artist="$artist"
  fi

  if [ -n "$playing" ]; then
    sketchybar --trigger media_state_changed playing="$playing"
  fi

  if [ -n "$artwork" ]; then
    tmp_cover="$COVER_DIR/cover.tmp.$$"
    printf '%s' "$artwork" | base64 -d >"$tmp_cover"
    ext=$(file -b "$tmp_cover" | sed 's/ .*$//' | tr '[:upper:]' '[:lower:]')
    ext=${ext:-jpg}
    new_cover="$COVER_DIR/cover-$index.$ext"
    mv "$tmp_cover" "$new_cover"
    sips -Z 64 "$new_cover" >/dev/null 2>&1
    index=$((index + 1))
    sketchybar --trigger media_cover_changed cover="$new_cover"
    if [ -n "$old_cover" ] && [ "$old_cover" != "$new_cover" ]; then
      rm -f "$old_cover"
    fi
    old_cover="$prev_cover"
    prev_cover="$new_cover"
  fi
done
