# Thar Drift: game spec

**Spec version 2: Godot 4, Android and web.**

"Thar Drift" is a working title. This file is the single source of truth for the build. If anything is unclear, choose the option that makes the game calmer, smoother and easier to read, write the choice in `docs/DECISIONS.md`, and keep going. Do not stop to ask questions.

## 1. What we are building

A side-view, one-touch endless sandboarding game for phones. It belongs to the same genre as Alto's Odyssey: flowing downhill movement, backflips, chained combos, soft layered landscapes, a changing sky and quiet music. A player should feel relaxed first and skilled second.

**It must be an original game.** Match the genre and the quality bar, not the content. Do not use Alto's Odyssey's name, characters, logo, art, music, sounds, text, level pieces or screen layouts, and do not download or trace any of its assets. Everything drawn or heard in this game is made in this repo by code.

**Our own identity**

- **Place:** the Thar desert in Rajasthan. Dunes, sandstone forts, stepwells, chhatri pavilions, khejri trees, kite festivals, camel caravans on the horizon.
- **Hero:** Mira, a kite maker riding a carved wooden board. She tows a paper kite on a string.
- **The kite is the signature feature.** It is the combo meter, the speed boost and the glider (section 4). It flies above and behind her, always moving in the wind.
- **Pickup:** marigold flowers.

## 2. Tech

| Part | Choice |
| :- | :- |
| Engine | Godot 4.7.2, standard build. Do not change the version |
| Language | GDScript only, fully typed. C# cannot be exported to web |
| Renderer | Compatibility (`gl_compatibility`) on every platform. Web supports nothing else |
| Targets | Android APK (arm64) and web (single-threaded, no special server headers) |
| Tests | GDScript test scripts run by Godot itself, plus Playwright for Python with `/usr/bin/google-chrome` for the web build |
| Saves | One JSON file in `user://`, with a version number, written to a temporary file and then renamed |

**Setup.** `setup.sh` came with this file. Move it to `tools/setup.sh`, then run `bash tools/setup.sh`. It installs Godot, the export templates, a virtual screen and the Android signing tools, and has been tested on Ubuntu 24.04. Run it again whenever the cloud machine has been replaced. If its downloads are blocked, print its error message clearly, push what you have and stop, because nothing else can work without it.

**No editor window is available.** Write `.tscn`, `.tres`, `project.godot` and `export_presets.cfg` as text, or build scenes in code. Commit the `.import` and `.uid` files. Ignore `.godot/`.

**Structure rule:** the simulation knows nothing about drawing.

```
sim/       physics, terrain, rider, tricks, obstacles, chaser, scoring (plain RefCounted classes, no nodes)
render/    camera, sky, parallax, terrain mesh, rider, kite, particles, weather, shaders
ui/        loading, title, HUD, pause, results, goals, riders, workshop, settings
audio/     players, mixing, generated sound files
content/   tuning.json, palettes.json, goals.json, riders.json, terrain pieces
bot/       automatic player used by the tests
tests/     every check in section 11
tools/     setup.sh, verify.sh, shots.sh, export.sh, make_audio.py
```

Do not use Godot's physics engine for the rider. The simulation runs its own fixed 120 steps per second, with interpolation when drawing. The same seed and the same inputs must always give the same run. Use one seeded `RandomNumberGenerator` per system, never the global random functions.

**Known Godot traps. Handle all of them.**

- **Jagged edges:** 2D MSAA does nothing in the Compatibility renderer. Every large shape (dunes, hills, rider, kite, buildings) needs its own soft edge: a thin strip about 1.5 screen pixels wide along the outline whose vertex alpha fades to 0, or an equivalent shader. Check edges in zoomed screenshots.
- **Errors do not fail the command:** Godot can print `SCRIPT ERROR` and still exit with code 0, or hang forever. Wrap every Godot command in `timeout`, and treat any `SCRIPT ERROR`, `SHADER ERROR` or unexpected `ERROR:` line as a failure.
- **`cannot connect to daemon at tcp:5037`** during export is harmless. Ignore that one line only.
- **Screenshots need a screen:** use `xvfb-run -a godot --audio-driver Dummy ...`. `--headless` draws nothing.
- **First-use stutter:** draw every shader, particle and material once behind the loading screen.
- **Banding:** wide sky gradients need a little noise dithering in the shader.
- **Memory:** reuse objects through pools. Create nothing new per frame during a run.
- **Default branding:** replace the Godot boot splash, icon and web page with our own.

## 3. Controls: one touch only

| Input | Result |
| :- | :- |
| Tap on the ground | Jump |
| Press and hold in the air | Backflip for as long as it is held |
| Release in the air | Rotation eases out and the board gently settles toward the slope below |
| Quick tap in the air (under 160 ms) with a full kite | Kite glide |
| Tap on a rope or wall | Jump off it |

Space, Up arrow and mouse click do the same on desktop. Esc pauses.

Forgiveness rules, all required:

- **Jump buffer:** a tap up to 120 ms before landing jumps on landing.
- **Coyote time:** a tap up to 90 ms after leaving an edge still jumps.
- Input takes effect on the next simulation step. Never wait for an animation.

## 4. Movement and feel

This is the most important section. Spend the most time here. Put every number in `content/tuning.json`. These are starting values; adjust them until the movement feels right.

| Value | Start |
| :- | :- |
| Gravity | 26 m/s² |
| Minimum, cruise and maximum speed | 12, 19 and 36 m/s |
| Jump velocity | 12.5 m/s, perpendicular to the slope blended 70% toward straight up |
| Flip speed | 430° per second, reached over 100 ms |
| Clean landing | board within 35° of the slope |
| Perfect landing | within 8° |
| Crash | beyond 35°, or hitting a solid obstacle |

- The rider follows the slope: faster downhill, slower uphill. Speed never changes suddenly except on a boost.
- She leaves the ground naturally when a dune drops away faster than gravity pulls her down.
- A clean landing after a trick gives a short boost. A perfect landing gives a bigger one.
- **Camera:** looks ahead in the direction of travel, eases out as speed and height increase, never snaps, never loses the rider. Slight dip on landing. No screen shake except on a crash, and then under 150 ms.
- **Body language:** Mira crouches on landing, leans with the slope, tucks in a flip, opens her arms in a glide. Use a small jointed figure with spring motion, not swapped poses.
- **Kite:** the string is a real simulated rope. The kite lags, tugs and flutters.

**Kite as combo meter.** Each trick in a chain adds a ribbon to the kite's tail and lifts it higher. Landing cleanly banks the score and gives a speed boost that lasts longer with more ribbons. While boosted, she breaks through small rocks instead of crashing. The ribbons then fade one by one.

**Glide.** Marigolds and tricks also charge the kite. When full it glows softly. A quick tap in the air then lets Mira hang from it and glide for up to 6 seconds; holding raises the nose, releasing lowers it.

## 5. The world

Terrain is endless, generated from a seed in chunks and always curving smoothly (no visible corners). It falls 12 to 18% on average, mixing long rolling dunes, steep drops and short uphills that act as ramps.

**Things to ride, bounce on and avoid**

| Element | Behaviour |
| :- | :- |
| Festival ropes | Bunting ropes between poles. Land on one to slide along it. Sags under her weight |
| Fort walls | Tall sandstone walls. Jump at one while holding to ride along it, tap to leap away |
| Cloth awnings | Market canopies. Landing on one bounces her high |
| Stepwell channels | Shallow running water. Fast, with spray |
| Ravines | Gaps that must be jumped. Always marked by a pair of flags beforehand |
| Rocks and clay pots | Rocks cause a crash. Pots smash for points when boosted and are a crash otherwise |
| Marigold lines | Placed along the ideal jump arc, so they quietly teach good timing |

**Three regions**, crossing smoothly from one to the next with no cut:

1. **Open Dunes:** wide, gentle, ropes and rocks. Every run begins here.
2. **Fort Ruins:** walls, ravines, arches, awnings.
3. **Stepwell Gardens:** water channels, carved steps, khejri trees, lanterns.

**Chaser.** From about 1,500 m, a run sometimes passes a sleeping camel guard post. A grumpy guard on a fast camel gives chase. Outrun him with tricks and boosts, or cross a ravine to lose him. Give a bell sound before he appears. He is funny, not scary.

**Fairness rules**

- Every obstacle is visible for at least 1.2 seconds at the current speed.
- No two must-react obstacles closer than 0.9 seconds apart.
- Nothing dangerous in the first 250 m.
- Difficulty grows with distance and levels off at 6,000 m.

## 6. Look

Flat, soft-edged shapes with gentle gradients, strong silhouettes and lots of empty space. Clean, smooth edges on every shape (see the traps in section 2). No outlines, no textures that look noisy, no neon, no glossy effects.

**Depth:** at least 6 parallax layers. The further away a layer is, the closer its colour is to the sky at the horizon. The dune the rider is on is the darkest or most saturated large shape, and the rider must stand out clearly against everything at all times.

**Time of day** changes continuously; a full day takes about 5 minutes. Blend between these in a perceptual colour space, never plain RGB:

| Time | Sky top | Horizon | Far | Middle | Near dune | Sun or moon |
| :- | :- | :- | :- | :- | :- | :- |
| Dawn | `#5B6C9E` | `#F6C7A6` | `#D9A79A` | `#B67F86` | `#7A4F66` | `#FFE9C9` |
| Day | `#6FB3C9` | `#F5E6C4` | `#E6C79A` | `#D69F68` | `#B26E3E` | `#FFF8E1` |
| Golden hour | `#C8745A` | `#FFD08A` | `#E8A06A` | `#C06A4E` | `#7E3B3C` | `#FFF0C2` |
| Dusk | `#3B2F63` | `#E58A7B` | `#A9617E` | `#6F4270` | `#3E2850` | `#FFD3B0` |
| Night | `#0E1533` | `#33477A` | `#2A3B69` | `#1E2B52` | `#131B38` | `#EAF0FF` |

**Weather:** clear, light wind with drifting sand, a sandstorm that softens the view but never hides obstacles, rare rain with distant lightning, night sky with stars and occasional shooting stars.

**Life:** birds that lift off as she passes, kites far away, a camel caravan on the horizon, lanterns that light at dusk, trees that sway, a sand trail and spray behind the board that respond to speed and landing force.

## 7. Sound

Make every sound in this repo with `tools/make_audio.py` (Python and numpy) and commit both the script and the finished files. Do not generate audio live in the game and do not use `AudioStreamGenerator`, because it breaks up in the single-threaded web build. Bake reverb into the files, because bus effects are unreliable on web. Keep all audio under 12 MB.

- **Music:** slow, warm, never obviously looping. Record single notes and short phrases for soft plucked strings, a low drone and a breathy flute on a pentatonic scale. The game places them in time by simple musical rules. Layers come in with speed and combos and thin out at night.
- **Wind and board:** smooth loops whose volume and pitch follow speed and height. The board hisses on sand, hums on rope, rumbles on stone, splashes in water.
- **Effects:** jump, flip, clean landing, perfect landing (a small bell), marigold (notes climb the scale when collected in a row), pot smash, chaser bell, crash (soft, never harsh). At least 3 variations of any sound heard often.
- Separate music and effects volume. On web, audio starts on the first touch. It pauses when the app goes into the background.
- Light vibration on landing and crash on phones, with a switch to turn it off.

## 8. Screens

Design the start so the player never feels a jump between screens.

1. **Loading:** the horizon at dawn with the small kite rising as real progress increases. No percentage text. Fades straight into the title. At least 1.2 seconds, so it never flashes. The Android boot splash and the web page use the same dawn colours and kite, so the player sees one continuous loading screen and never a Godot logo.
2. **Title:** the live game world, slowly moving. Mira sits on a dune crest with her kite in the wind. Game title, "Tap to ride", and small icons for goals, riders, workshop and settings. The sky matches the player's local time of day.
3. **Starting a run:** a tap makes Mira stand, hop on the board and push off while the camera eases back and the title fades. One continuous shot, no cut, control within 1.5 seconds.
4. **First run only:** two hints shown in the world at the right moment: "Tap to jump" and "Hold to flip". Each disappears once done. No tutorial screen.
5. **HUD:** distance, marigolds and the current combo. Small, quiet, near the edges, inside safe areas. The combo appears only during one.
6. **Pause:** blurred world, Resume, Restart, Home. Pauses by itself when the app loses focus, then counts 3-2-1 on resume.
7. **Results:** the camera rests where she fell and the world keeps moving. Distance, best, score, best trick, marigolds, goals completed. A large "Ride again" that works within 0.6 seconds.
8. **Goals:** levels with 3 goals each, 20 levels (60 goals). Start with simple ones ("Travel 500 m") and build up ("Rope, wall and double flip in one chain").
9. **Riders:** 4 riders unlocked through goal levels, each feeling different: Mira (balanced), Kabir (fast, slow flips), Tara (quick flips, lower speed), Dadi (a grandmother, the highest jump).
10. **Workshop:** spend marigolds on longer glide, stronger marigold pull, a one-time second chance per run, and 6 kite designs.
11. **Settings:** music, effects, vibration, reduced motion, left-handed layout, reset progress with a confirm step.

The Android back button works like Esc and closes the current screen.

Landscape only, from 4:3 to 21:9. In portrait on web, show a small friendly "turn your phone" screen. Touch targets are at least 48 px. Use one display font and one text font. Text contrast at least 4.5:1 against the busiest background it can appear on.

Also include a **calm mode** from the title: no score, no crashes that end the run, no chaser.

## 9. Out of scope

Ads, purchases, accounts, online leaderboards, analytics, iOS build, Play Store bundle (AAB) and store listing. Do not add placeholders for them.

## 10. How to work

First run the setup. Then create `CLAUDE.md` with the working rules from this section and the Godot traps from section 2, so they survive when the conversation is summarised. Then create `PROGRESS.md` with every milestone below as a checklist. After any interruption, read both files before doing anything else.

| # | Milestone | Done when |
| :- | :- | :- |
| M1 | Movement prototype with plain shapes | Riding, jumping, flipping and landing pass the simulation tests |
| M2 | Terrain, all rideable elements, fairness, and a **phone test build** | The bot passes on all test seeds, and an APK is pushed (see below) |
| M3 | Look: sky, layers, rider, kite, particles, weather | Screenshots pass review in all five times of day |
| M4 | Full screen flow, from loading to results | The flow test plays the whole flow |
| M5 | Audio | Every event has a sound, mute and background pause work |
| M6 | Goals, riders, workshop, saves | Progress survives a reload |
| M7 | Android and web builds, safe areas, performance | Budgets met, both builds exported and checked |
| M8 | Polish pass | Section 12 completed |

- **Phone test build at M2:** the owner will try it on a real phone while you carry on. Include a basic sky with 6 parallax layers, sand particles and a heavy sandstorm, so speed can be judged early, plus the debug panel from section 13 with a frame rate display. Push it as `release/thar-drift.apk`, then continue with M3 without waiting.
- Commit new APK files only at M2, M7 and M8, so the repo stays small.
- Commit and push at the end of every milestone and at least once per hour of work. The cloud machine can be reclaimed, and anything not pushed is lost.
- Finish one milestone properly before starting the next. Do not leave placeholder art, TODO comments or dead buttons.
- Never delete, skip or loosen a test or a budget to make it pass. If a limit is truly wrong, explain why in `docs/DECISIONS.md` and change it in its own commit.
- If one approach fails three times, write down why and try a different one.

## 11. `bash tools/verify.sh`

Build this command during M1 and extend it with each milestone. It runs every check, prints one line per check as `PASS` or `FAIL` with the measured value, and finishes with exactly `VERIFY: ALL PASS` and exit code 0, or `VERIFY: FAILED` and exit code 1.

| Check | Passes when |
| :- | :- |
| scripts | The project imports and every script loads with no errors. Untyped code and unused variables count as errors |
| unit | All unit tests pass |
| determinism | Same seed and inputs give an identical result over 10,000 m |
| flip | One full flip fits in a normal jump off a dune crest and lands cleanly |
| forgiveness | Jump buffer and coyote time work at their limits and fail just beyond them |
| terrain | 200 seeds × 10,000 m: no slope corners, average fall 12 to 18%, all fairness rules hold |
| bot | A simple bot, using only the one-touch input and what is visible on screen, reaches 2,000 m on at least 90% of 100 seeds |
| variety | Over 50 bot runs, every element, region, weather and time of day appears |
| flow | In the running game, using real touch events: loading → title → run → pause → resume → crash → results → ride again, with zero errors |
| menus | Every button on every screen opens, works and closes |
| saves | Goals, marigolds, unlocks and settings survive a restart, and a corrupted save resets safely |
| performance | Over 60 seconds in a sandstorm: script time averages under 2 ms per frame with 99% of frames under 4 ms, and draw calls stay under 120. No growth in memory or node count over 10 minutes of simulated play |
| android | The release APK exports, `apksigner verify` passes, and it is under 60 MB |
| web | The web build exports, loads in Chrome from a plain local server, starts a run by touch and scores distance with zero console errors. All files together are under 20 MB when gzipped |
| screenshots | All images in section 12 are created |

The whole command must finish in under 8 minutes, because a single command in the cloud session can run for 10 at most. Run checks in parallel where possible, and run simulations with `--headless`, faster than real time.

The cloud machine has no graphics card, so do not judge performance by frames per second there. Its processor is also much faster than a cheap phone's, which is why the script budget is only 2 ms.

For the web check, start Chrome with `--no-sandbox --use-angle=swiftshader --enable-unsafe-swiftshader`, wait for the game to report that it is ready, and let the game publish its current screen and distance to a JavaScript variable in test mode.

## 12. Visual review

`bash tools/shots.sh` saves these to `shots/` at 1600×720: loading, title, run start, all five times of day, all three regions, rope, wall, awning, glide, a 5-ribbon combo, sandstorm, rain, chaser, crash, pause, results, goals, riders, workshop, settings. Also title and gameplay at 4:3 and 21:9. For movement, save strips of 8 frames, 80 ms apart, for a jump, a flip with landing, and the title-to-run transition.

Also save 4× zoomed crops of a dune edge, the rider and the kite, to check that edges are smooth.

Open the images and actually look at them. For each, write what is wrong in `docs/REVIEW.md`: rider hard to see, muddy colours, empty or cluttered composition, text too small or hard to read, elements overlapping, stiff poses, jagged edges, colour banding, visible seams, anything that looks unfinished. Fix the problems, take the shots again and repeat. Do at least 3 full rounds. The review ends when a complete round finds no open problems.

## 13. What to hand over

- `release/thar-drift.apk`: installs on a phone. Built with `--export-release` and signed with the test key in `tools/debug.keystore`, which stays the same so updates install over the old version.
- `release/web/`: the complete web build. It can be copied to any static web host.
- **Debug panel**, opened by tapping the top-left corner 5 times on any screen, or with `?debug=1` on web: live sliders for `tuning.json`, seed, region, time of day and weather, a frame rate and draw call display, and a "copy values" button.
- `README.md`: how to play, set up, test, tune and export both builds. Include how to install the APK on a phone, a short nginx example for hosting the web build with gzip and the correct `application/wasm` type, what is still needed for the Play Store, and 3 screenshots.
- `docs/DECISIONS.md` and `docs/REVIEW.md`.
