#!/usr/bin/env bash
# Developer helper: run one GDScript with a virtual screen.
cd "$(dirname "${BASH_SOURCE[0]}")/.." && exec timeout "${LIMIT:-240}" xvfb-run -a -s "-screen 0 2000x1300x24" godot --audio-driver Dummy --path . "$@"
