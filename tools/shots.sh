#!/usr/bin/env bash
# Saves every picture of section 12 to shots/. Usage: bash tools/shots.sh [name ...]
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
mkdir -p shots build
PARTS=${SHOT_PARTS:-4}
# verify.sh spreads the parts over the free processors itself:
# --prepare, then --part=N for each, then --check.
case ${1:-} in
  --prepare) rm -f build/shots_*.log shots/*.png; exit 0 ;;
  --part=*)
    p=${1#--part=}
    LP_NUM_THREADS=1 timeout 420 xvfb-run -a -s "-screen 0 2000x1300x24" godot --audio-driver Dummy --path . --resolution 1600x720 \
      -s tests/shots.gd -- --part="$p" --parts="$PARTS" >"build/shots_$p.log" 2>&1
    exit $? ;;
esac
if [ "${1:-}" = --check ]; then shift; else
rm -f build/shots_*.log
ONLY=""; [ $# -gt 0 ] && { ONLY="--only=$(IFS=,; echo "$*")"; [ $# -lt $PARTS ] && PARTS=$#; for n in "$@"; do rm -f "shots/$n.png"; done; } || rm -f shots/*.png
part() { # number
  LP_NUM_THREADS=1 timeout 420 xvfb-run -a -s "-screen 0 2000x1300x24" godot --audio-driver Dummy --path . --resolution 1600x720 \
    -s tests/shots.gd -- --part=$1 --parts=$PARTS $ONLY >build/shots_$1.log 2>&1
}
for p in $(seq 0 $((PARTS - 1))); do part "$p" & done
wait
fi
cat build/shots_*.log | grep -E "ERROR|SHOTS W" | head -40
EXPECTED="loading title run_start strip_start time_dawn time_day time_golden time_dusk time_night region_dunes region_fort region_gardens rope wall awning ravine water glide combo zoom_kite sandstorm rain chaser crash game_4x3 title_4x3 game_21x9 title_21x9 pause results goals riders workshop workshop_4x3 settings strip_jump strip_flip zoom_dune zoom_rider strip_launch strip_route strip_ropes strip_near strip_cut strip_snap strip_hunter strip_duel strip_duel_start strip_duel_lost strip_perfect strip_sloppy strip_pair strip_sway strip_beam strip_cart strip_break strip_crumble strip_lasso strip_shortcut strip_second strip_rooftops strip_storm strip_festival strip_caravan strip_bridge strip_well journey journey_4x3 daily daily_4x3 story strip_story strip_ghost strip_beat strip_hop strip_smash strip_place fall_landing_1 fall_landing_2 fall_landing_3 fall_rock_1 fall_rock_2 fall_rock_3 fall_pot_1 fall_pot_2 fall_pot_3 fall_cart fall_gate fall_ravine fall_caught_1 fall_caught_2 fall_storm fall_ends life_goats life_dog life_cat life_lizard life_peacock life_hens life_gerbils life_beetle life_butterflies life_fireflies life_tumbleweed life_eagle life_children life_carrier life_tea life_washing life_heron cast cast_black cast_faces"
[ $# -gt 0 ] && EXPECTED="$*"
missing=0; total=0
for n in $EXPECTED; do total=$((total + 1)); [ -s "shots/$n.png" ] || { echo "missing $n"; missing=$((missing + 1)); }; done
if [ $missing = 0 ] && ! grep -qE "ERROR|SHOTS WARNING" build/shots_*.log; then
  echo "PASS screenshots | $total pictures saved to shots/"
else
  echo "FAIL screenshots | $missing of $total missing or errors printed"; exit 1
fi
