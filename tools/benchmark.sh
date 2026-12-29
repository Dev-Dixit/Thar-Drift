#!/usr/bin/env bash
# Measures the time of every frame on fixed rides: scripts, each system, draws.
# Usage: bash tools/benchmark.sh [--seeds=21,5,77] [--frames=1800] [--each=1]
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
timeout 170 xvfb-run -a -s "-screen 0 400x180x24" godot --audio-driver Dummy --path . --resolution 400x180 \
  --script res://tests/benchmark.gd -- "$@" 2>&1 | grep -E "BENCH|ERROR"
