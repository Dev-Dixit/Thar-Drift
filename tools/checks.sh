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
if want bot || want variety; then sim bot 120 -s tests/test_bot.gd; fi
wait
# Screen, export and Chrome jobs come after the simulations, to share the
# processors fairly.
if want screenshots; then job screenshots 300 bash tools/shots.sh; fi
if want android; then job android 200 bash tools/check_android.sh; fi
if want web; then job web 240 bash tools/check_web.sh; fi
wait

show scripts import scripts
show unit movement
show determinism determinism
show flip movement
show forgiveness movement
show terrain terrain_a terrain_b
show bot bot
show variety bot
show android android
show web web
show screenshots screenshots
