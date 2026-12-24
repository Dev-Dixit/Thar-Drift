# shellcheck shell=bash
# The jobs behind verify.sh and which check each belongs to.
# Importing must finish before anything else touches the project.
job import 120 godot --headless --path . --import
wait "${PIDS[import]}"
want scripts && sim scripts 60 -s tests/test_scripts.gd
if want unit || want flip || want forgiveness; then sim movement 60 -s tests/test_movement.gd; fi
want determinism && sim determinism 60 -s tests/test_movement.gd -- --only=determinism
if want terrain; then
  sim terrain_a 120 -s tests/test_terrain.gd -- --from=0 --to=100
  sim terrain_b 120 -s tests/test_terrain.gd -- --from=100 --to=200
fi
want unit && sim audio 100 -s tests/test_audio.gd
want performance && sim memory 200 -s tests/test_performance.gd -- --part=memory
if want saves; then sim saves_write 60 -s tests/test_saves.gd -- --phase=write; fi
if want bot || want variety; then sim bot 120 -s tests/test_bot.gd; fi
wait
# Screen, export and Chrome jobs come after the simulations, to share the
# processors fairly.
if want screenshots; then job screenshots 300 bash tools/shots.sh; fi
if want android; then job android 200 bash tools/check_android.sh; fi
if want web; then job web 240 bash tools/check_web.sh; fi
if want saves; then sim saves_read 90 -s tests/test_saves.gd -- --phase=read; fi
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
show bot bot
show variety bot
show android android
show web web
show screenshots screenshots
show flow flow
show menus menus
show saves saves_write saves_read
show performance storm memory
