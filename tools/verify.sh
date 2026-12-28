#!/usr/bin/env bash
# Runs every check from section 11 of GAME_SPEC.md. One line per check, then
# "VERIFY: ALL PASS" (exit 0) or "VERIFY: FAILED" (exit 1).
# Usage: bash tools/verify.sh [check ...]   With names, only those jobs run.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
OUT=build/verify
rm -rf "$OUT"; mkdir -p "$OUT"
START=$(date +%s)
ONLY=" $* "
declare -A PIDS

want() { [ "$ONLY" = "  " ] || [[ "$ONLY" == *" $1 "* ]]; }

# job <name> <seconds> <command...>: run in the background, log to a file.
# At most one per processor, so a time limit measures the check and not the queue.
CORES=$(nproc)
job() {
  local name=$1 limit=$2; shift 2
  while [ "$(jobs -rp | wc -l)" -ge "$CORES" ]; do wait -n; done
  ( timeout "$limit" "$@" >"$OUT/$name.log" 2>&1; echo "EXIT $?" >>"$OUT/$name.log" ) &
  PIDS[$name]=$!
}
sim() { local name=$1 limit=$2; shift 2; job "$name" "$limit" godot --headless --path . "$@"; }

# The same with a virtual screen, because --headless draws nothing.
screen() { local name=$1 limit=$2; shift 2; job "$name" "$limit" xvfb-run -a -s "-screen 0 1700x1000x24" godot --audio-driver Dummy --path . --resolution 1600x720 "$@"; }
small() { local name=$1 limit=$2; shift 2; job "$name" "$limit" xvfb-run -a -s "-screen 0 900x500x24" godot --audio-driver Dummy --path . --resolution 640x288 "$@"; }

# Lines that mean trouble. The adb line is harmless, see section 2.
errors() { grep -hE 'SCRIPT ERROR|SHADER ERROR|USER ERROR|ERROR:|Parse Error|Compile Error' "$@" | grep -v 'cannot connect to daemon at tcp:5037'; }

FAILED=0
# show <check> <job...>: every job must exit 0, print PASS lines and no errors
show() {
  local check=$1; shift
  want "$check" || return 0
  local ok=1 value="" logs=()
  for j in "$@"; do logs+=("$OUT/$j.log"); done
  for l in "${logs[@]}"; do
    [ -f "$l" ] || { ok=0; value="no result"; continue; }
    grep -q '^EXIT 0$' "$l" || { grep -q "^FAIL " "$l" || { ok=0; value+="[$(basename "$l" .log): $(grep '^EXIT' "$l" || echo 'did not finish')] "; }; }
    if [ -n "$(errors "$l")" ]; then ok=0; value+="[$(errors "$l" | head -2 | tr '\n' ' ')] "; fi
  done
  local lines; lines=$(grep -hE "^(PASS|FAIL) $check( |$)" "${logs[@]}" 2>/dev/null)
  [ -n "$lines" ] || { ok=0; value+="no measurement "; }
  grep -q '^FAIL' <<<"$lines" && ok=0
  value+=$(sed -E 's/^(PASS|FAIL) [^|]*\| //' <<<"$lines" | sort -u | paste -sd ';' | sed 's/;/; /g')
  if [ $ok = 1 ]; then echo "PASS $check: $value"; else echo "FAIL $check: $value"; FAILED=1; fi
}

source tools/checks.sh

echo "Finished in $(( $(date +%s) - START )) s"
if [ $FAILED = 0 ]; then echo "VERIFY: ALL PASS"; exit 0; else echo "VERIFY: FAILED"; exit 1; fi
