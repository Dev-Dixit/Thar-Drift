#!/usr/bin/env bash
# Exports the release builds. Usage: bash tools/export.sh [android] [web]
# OUT_DIR changes where they go (verify.sh uses build/export).
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
OUT=${OUT_DIR:-release}
WHAT=${*:-android web}
mkdir -p "$OUT" build; touch build/.gdignore
# shellcheck disable=SC1091
source "${GODOT_HOME:-$HOME/godot-tools}/env.sh" || { echo "Run bash tools/setup.sh first"; exit 1; }

run_export() { # preset, file, log
  timeout 300 godot --headless --path . --export-release "$1" "$PWD/$2" >"$3" 2>&1
  local code=$?
  local bad; bad=$(grep -E 'SCRIPT ERROR|SHADER ERROR|ERROR:' "$3" | grep -v 'cannot connect to daemon at tcp:5037')
  if [ $code != 0 ] || [ -n "$bad" ] || [ ! -s "$2" ]; then echo "EXPORT FAILED: $1 (exit $code)"; echo "$bad" | head -10; return 1; fi
}

for w in $WHAT; do
  case $w in
    android)
      rm -f "$OUT/thar-drift.apk"
      run_export Android "$OUT/thar-drift.apk" build/export_android.log || exit 1
      rm -f "$OUT/thar-drift.apk.idsig"
      echo "Exported $OUT/thar-drift.apk ($(du -m "$OUT/thar-drift.apk" | cut -f1) MB)" ;;
    web)
      rm -rf "$OUT/web"; mkdir -p "$OUT/web"
      run_export Web "$OUT/web/index.html" build/export_web.log || exit 1
      rm -f "$OUT/web/index.png"
      cp ui/fonts/yatra-one.woff2 "$OUT/web/"
      echo "Exported $OUT/web ($(du -m "$OUT/web" | tail -1 | cut -f1) MB)" ;;
  esac
done
