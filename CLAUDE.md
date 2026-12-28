# Working rules for Thar Drift

`DETAIL_SPEC.md` (version 4, steps D0 to D7) builds on the two below and wins over both.

`UPGRADE_SPEC.md` (version 3) builds on `GAME_SPEC.md` (version 2). Where they disagree, the upgrade wins. Read `PROGRESS.md` first after any interruption.

**Direction:** in a normal ride, when in doubt, choose the option that gives the player a decision, a risk or a surprise. Only Calm ride keeps the gentle style of version 1.

## How to work
- Run `bash tools/setup.sh` on a new machine, then `godot --headless --path . --import`.
- Work through the steps U1 to U7 in order (M1 to M8 are done). Finish one properly before the next.
- Commit and push at the end of every milestone and at least once per hour.
- Commit new APK files only at the end of a round.
- No unfinished art, no to-do comments, no dead buttons.
- Never delete, skip or loosen a test or budget to make it pass. If a limit is truly wrong, explain why in `docs/DECISIONS.md` and change it in its own commit.
- If one approach fails three times, write down why and try a different one.
- If something is unclear, choose what is more exciting to play and still easy to read, note it in `docs/DECISIONS.md` and carry on.
- `tests/fun_report.gd` measures the excitement. Never change its targets or method, only add new events and elements to its lists.
- After each step save strips of 8 frames, look at them and answer the three questions in `docs/FUN_REVIEW.md`.
- Original game only: no names, characters, art, music or text from existing games.
- `bash tools/verify.sh` runs every check (under 8 minutes). `bash tools/verify.sh bot terrain` runs some.

## Structure
`sim/` knows nothing about drawing: plain RefCounted classes, fixed 120 steps per second, one seeded RandomNumberGenerator per system. `render/`, `ui/` and `audio/` only read it. Numbers live in `content/*.json`. Units are metres, y grows downwards.

## Godot traps
- Godot 4.7.2, GDScript only, fully typed (untyped code and unused variables are errors in project.godot). Renderer is Compatibility everywhere.
- **Jagged edges:** 2D MSAA does nothing in Compatibility. Every large shape has its own soft edge: `render/shape.gd` adds a strip whose alpha fades to 0, kept about 1.5 pixels wide by `render/shaders/soft.gdshader`.
- **Errors do not fail the command:** Godot can print `SCRIPT ERROR` and exit 0, or hang. Wrap every command in `timeout` and search the output for `SCRIPT ERROR`, `SHADER ERROR` and `ERROR:`.
- `cannot connect to daemon at tcp:5037` during export is harmless. Ignore only that line.
- **Screenshots need a screen:** `xvfb-run -a godot --audio-driver Dummy ...`. `--headless` draws nothing.
- **Nested constants:** `const X: Array[PackedFloat32Array] = [[...]]` prints right but typed reads give 0. Use one flat array.
- **First-use stutter:** draw every shader, particle and material once behind the loading screen.
- **Banding:** wide gradients need noise dithering in the shader.
- **Memory:** pools, nothing new per frame during a run. No RefCounted cycles (they leak).
- **Branding:** our own boot splash, icon and web page, never the Godot ones.
- Commit `.import` and `.uid` files, ignore `.godot/`.
- Audio: `tools/make_audio.py` and `tools/grains.py`, sources in `docs/AUDIO_SOURCES.md`. After changing levels record with `tools/listen.sh` and check with `tools/check_repeat.py`. Baked files only, no `AudioStreamGenerator`, no bus effects.
