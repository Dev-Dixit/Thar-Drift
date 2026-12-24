#!/usr/bin/env bash
# Exports the release APK to build/, checks its signature and its size.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
OUT_DIR=build/export bash tools/export.sh android || { echo "FAIL android | export failed"; exit 1; }
APK=build/export/thar-drift.apk
MB=$(du -m "$APK" | cut -f1)
apksigner verify "$APK" >/dev/null 2>&1 && SIGNED=yes || SIGNED=no
if [ "$SIGNED" = yes ] && [ "$MB" -lt 60 ]; then echo "PASS android | signature valid, $MB MB"; else echo "FAIL android | signature valid: $SIGNED, $MB MB"; exit 1; fi
