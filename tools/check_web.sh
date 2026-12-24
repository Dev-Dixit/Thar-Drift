#!/usr/bin/env bash
# Exports the web build to build/ and plays it in Chrome.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
OUT_DIR=build/export bash tools/export.sh web || { echo "FAIL web | export failed"; exit 1; }
python3 -c "import playwright" 2>/dev/null || pip install -q playwright >/dev/null 2>&1 || pip install -q --break-system-packages playwright >/dev/null 2>&1
python3 tests/web_check.py build/export/web
