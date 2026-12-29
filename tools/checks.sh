# shellcheck shell=bash
# The jobs behind verify.sh and which check each belongs to.
# Importing must finish before anything else touches the project.
job import 120 godot --headless --path . --import
wait "${PIDS[import]}"
# The long ones start first.
if want avoidable; then
  sim avoidable_a 200 -s tests/test_avoidable.gd -- --from=0 --runs=20
  sim avoidable_b 200 -s tests/test_avoidable.gd -- --from=20 --runs=20
fi
want fun && sim fun 300 -s tests/fun_report.gd
if want bot || want variety; then sim bot 120 -s tests/test_bot.gd; fi
if want shapes; then
  sim shapes_a 160 -s tests/test_bot.gd -- --aspect=1.3333
  sim shapes_b 160 -s tests/test_bot.gd -- --aspect=2.3333
fi
want moments && sim moments 100 -s tests/test_moments.gd
want performance && sim memory 200 -s tests/test_performance.gd -- --part=memory
if want camera; then
  sim camera_a 100 -s tests/test_camera.gd -- --aspect=2.2222
  sim camera_b 100 -s tests/test_camera.gd -- --aspect=2.3333
  sim camera_c 100 -s tests/test_camera.gd -- --aspect=1.3333
fi
if want camera; then
  job corners_a 120 env LP_NUM_THREADS=1 xvfb-run -a -s "-screen 0 900x400x24" godot --audio-driver Dummy --fixed-fps 60 --path . --resolution 480x360 -s tests/test_corners.gd
  job corners_b 120 env LP_NUM_THREADS=1 xvfb-run -a -s "-screen 0 900x400x24" godot --audio-driver Dummy --fixed-fps 60 --path . --resolution 840x360 -s tests/test_corners.gd
fi
want labels && sim labels 100 -s tests/test_labels.gd
want endings && sim endings 100 -s tests/test_endings.gd
# 225 real falls, in three parts for three processors.
if want falls; then
  for p in 0 1 2; do sim "falls_$p" 160 -s tests/test_falls.gd -- --falls=75 --part=$p; done
fi
want letters && sim letters 150 -s tests/test_letters.gd
want laps && sim laps 30 -s tests/test_laps.gd
want detail && sim detail 100 -s tests/test_detail.gd
want unit && sim audio 100 -s tests/test_audio.gd
if want terrain; then
  sim terrain_a 120 -s tests/test_terrain.gd -- --from=0 --to=100
  sim terrain_b 120 -s tests/test_terrain.gd -- --from=100 --to=200
fi
want scripts && sim scripts 60 -s tests/test_scripts.gd
if want unit || want flip || want forgiveness; then sim movement 60 -s tests/test_movement.gd; fi
want determinism && sim determinism 60 -s tests/test_movement.gd -- --only=determinism
want again && sim again 60 -s tests/test_again.gd
if want saves; then sim saves_write 60 -s tests/test_saves.gd -- --phase=write; fi
# The export checks fill the processors that the simulations leave free.
if want android; then job android 200 bash tools/check_android.sh; fi
if want web; then job web 240 bash tools/check_web.sh; fi
if want saves; then
  wait "${PIDS[saves_write]}"
  sim saves_read 90 -s tests/test_saves.gd -- --phase=read
fi
# The pictures in eight parts, one for each processor that is free.
if want screenshots; then
  export SHOT_PARTS=8
  bash tools/shots.sh --prepare
  for p in 0 1 2 3 4 5 6 7; do job "shots_$p" 300 bash tools/shots.sh --part=$p; done
fi
wait
if want screenshots; then job screenshots 30 bash tools/shots.sh --check; fi
wait
# Real time matters for these, so they run together and nothing else does.
want flow && small flow 150 -s tests/test_flow.gd
want menus && screen menus 180 -s tests/test_menus.gd
want performance && small storm 200 -s tests/test_performance.gd -- --part=storm
wait

show scripts import scripts
show unit movement audio
show determinism determinism
show flip movement
show forgiveness movement
show terrain terrain_a terrain_b
show moments moments
show again again
show detail detail
show laps laps
show letters letters
show endings endings
show falls falls_0 falls_1 falls_2
show labels labels
show camera camera_a camera_b camera_c corners_a corners_b
show bot bot
show shapes shapes_a shapes_b
show avoidable avoidable_a avoidable_b
if want fun; then
  if grep -q '^FUN: ALL PASS$' "$OUT/fun.log" && grep -q '^EXIT 0$' "$OUT/fun.log" && [ -z "$(errors "$OUT/fun.log")" ]; then echo "PASS fun: $(grep -c '^PASS |' "$OUT/fun.log") of 9 targets, FUN: ALL PASS"
  else echo "FAIL fun: $(grep -E '^FAIL|^EXIT' "$OUT/fun.log" | paste -sd ';')"; FAILED=1; fi
fi
show variety bot
show android android
show web web
show screenshots screenshots
show flow flow
show menus menus
show saves saves_write saves_read
show performance storm memory
