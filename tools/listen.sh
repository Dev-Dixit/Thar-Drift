#!/usr/bin/env bash
# Records what the game really plays. Usage: bash tools/listen.sh part out.wav [--key=value ...]
set -u
cd "$(dirname "$0")/.."
PART=$1; TO=$2; shift 2
DIR=$(mktemp -d)
timeout 400 xvfb-run -a -s "-screen 0 400x300x24" godot --path . --resolution 160x90 --fixed-fps 60 --write-movie "$DIR/take.avi" -s tests/listen.gd -- --part="$PART" "$@" >"$DIR/log" 2>&1
grep -A4 "SCRIPT ERROR" "$DIR/log" | head -20
ffmpeg -y -loglevel error -i "$DIR/take.avi" -vn -ac 2 -ar 44100 "$TO" || tail -5 "$DIR/log"
rm -r "$DIR"
