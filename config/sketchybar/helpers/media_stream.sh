#!/usr/bin/env bash
set -u

# Sbar.exec arms a 60-second alarm that survives exec. This watcher is long-lived.
trap '' ALRM

COVER_DIR="/tmp/cover"
mkdir -p "$COVER_DIR" || exit 1
rm -f "$COVER_DIR"/cover-* "$COVER_DIR"/cover.tmp.* "$COVER_DIR"/stream.*.fifo

fifo="$COVER_DIR/stream.$$.fifo"
raw="$COVER_DIR/stream.$$.raw.fifo"
source_pid=""
parser_pid=""

stop_stream() {
  for pid in "$source_pid" "$parser_pid"; do
    if [ -n "$pid" ]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
    fi
  done
  source_pid=""
  parser_pid=""
}

cleanup() {
  trap - EXIT INT TERM
  stop_stream
  rm -f "$fifo" "$raw" "$COVER_DIR/cover.tmp.$$"
}
trap cleanup EXIT
trap 'exit 0' INT TERM
mkfifo "$raw" "$fifo" || exit 1

index=0
prev_cover=""
old_cover=""

read_events() {
  while IFS= read -r -d '' is_full \
    && IFS= read -r -d '' is_empty \
    && IFS= read -r -d '' identifier \
    && IFS= read -r -d '' title \
    && IFS= read -r -d '' artist \
    && IFS= read -r -d '' playing \
    && IFS= read -r -d '' artwork; do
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
}

while true; do
  # Keep both PIDs so reloads and parser failures cannot orphan the producer.
  media-control stream >"$raw" &
  source_pid=$!
  jq --unbuffered -j '
    (.diff == false | tostring), "\u0000",
    ((.payload | length == 0) | tostring), "\u0000",
    (.payload.bundleIdentifier // ""), "\u0000",
    (.payload.title // ""), "\u0000",
    (.payload.artist // ""), "\u0000",
    (if .payload.playing == null then "" else (.payload.playing | tostring) end), "\u0000",
    (.payload.artworkData // ""), "\u0000"
  ' <"$raw" >"$fifo" &
  parser_pid=$!
  read_events <"$fifo"
  stop_stream
  sketchybar --trigger media_stream_changed identifier=None title= artist=
  sleep 3
done
