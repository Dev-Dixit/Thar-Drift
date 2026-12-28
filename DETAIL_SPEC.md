# Thar Drift: make it feel alive

**Spec version 4. Builds on GAME_SPEC.md and UPGRADE_SPEC.md.** Where they disagree, this file wins. The Godot traps, repeatable runs, saves, originality and every check in `tools/verify.sh` still apply.

The owner played 1.2.0 on a real phone. The ride has enough to do now. What is missing is **detail**: she is small and far away, she looks generic, she always falls the same way, the light is flat, and the sliding sounds like a computer. No new modes, menus or obstacles in this round. Make what is there beautiful, physical, funny and alive.

## 1. What is wrong, and why

| What the owner sees | Cause in the code |
| :- | :- |
| The game is too far away | The view is 30 m wide when slow and 64 m or more when fast (`cam_width_min`, `cam_width_max`, `SEE_AHEAD` 1.56 in `render/camera_rig.gd`). At speed she is only about a tenth of the picture height |
| She looks short | `render/rider_view.gd`: she is only about 4.5 heads tall, and nearly every pose is a crouch |
| She looks generic | Every rider is the same body in other colours. The face is one closed eye that never changes. Hands are round stumps |
| Every fall is the same | `crash()` in `sim/rider_sim.gd` gives one hop and one spin of 7.5 for every reason except the ravine. The body holds one stiff pose, then sits |
| Movement is a little stiff | One pose per state, reached by springs. No anticipation, follow-through, weight shift or variety |
| The light is flat | Colours are multiplied by one tint. There are no cast shadows, no light from the sun's side, no rim light |
| Sliding sounds artificial | `sand` in `tools/make_audio.py` is a 6 s loop of filtered noise, and the game only changes its volume and pitch. Real sand is thousands of grains, and it changes with every turn and landing |

Confirm these on screen first, and save "before" pictures and strips to compare with.

## 2. The work

### D0. Fix the goals bug
Finished goals are saved by position ("2-2"). Goals were rewritten in 1.2.0, so old saves tick goals the player never did, such as "Reach the Blue Town". Give every goal a permanent id, raise the save version, and drop old position ids while keeping level, marigolds, totals and everything else. Test it with a real 1.0 save.

### D1. Closer
- Measure her as standing height divided by picture height at 20:9. **Normal riding: 16 to 20%. Top speed: never under 11%. Title and results: about 30%.**
- Get there mostly with the camera: move her further left, bring `SEE_AHEAD` close to the 1.2 s warning rule, stop reserving empty sky and sand, and lower top speed if needed. Closer already feels faster. Scale her up at most a little, and keep pots, gates and houses believable beside her.
- The 1.2 s warning rule stays. Prove it with the terrain and avoidable checks.
- The camera acts like a camera operator: it leans into speed, breathes on long glides, closes in on a perfect landing or a cut, and follows a fall with interest. It is never jittery. "Reduced motion" still calms it.

### D2. A character people remember
- Redraw all four riders at **6 to 6.5 heads tall**, with longer legs, a clear neck and waist, real hands and feet. Each must be recognisable **as a black silhouette**: a different body, posture and way of riding, not only colours.
  - **Mira**: quick, long braid with a tassel, dupatta that flies behind her, bangles, a patched kite-maker's bag, always leaning forward.
  - **Kabir**: broad and loose, big turban with a long tail, dhol on his back, nods to the beat.
  - **Tara**: tall and thin, round glasses, a rolled star map, careful and upright, amazed in the air.
  - **Dadi**: small and solid, shawl and silver hair, walking stick tucked under her arm, completely fearless.
- **Faces that act:** open eyes that blink and look at what is coming, brows and mouth. At least: calm, focused, delighted, scared, dizzy, proud, annoyed.
- Clothes have pattern, folds and trim that show at the new size. Cloth, braid, tassels and bag swing with real weight and lag.

### D3. Movement with weight
- Anticipation, action, follow-through on everything: a dip before a jump, stretch at take-off, tuck and open in a flip, arms searching before landing, knees and then torso and then hair absorbing it.
- Weight moves with the slope. She carves, drags a hand in the sand at low speed, crouches at high speed, wobbles after a sloppy landing.
- Riding never freezes into one pose: glances back at a chaser, wipes sand from her face, waves at a crowd, fixes her scarf, points at a rival kite. Small, random and never in the way of play.
- The kite pulls on her arm. When it tugs, her shoulder and board answer.
- Give the title and results screens life too: she breathes, shifts, looks at the kite, scratches her head.

### D4. Falls: natural and funny
- **Every reason has its own fall**, and at least 3 variations each for landing, rock and pot, chosen from the run's seed. It must be clear without words why she fell.
  - **Landing:** board digs in, she goes over the front, face-plants, slides on her belly, legs up, then flop.
  - **Rock:** the board stops, she does not. The board arrives late and taps her on the head.
  - **Pot:** she comes out wearing the pot, knocks on it, lifts it, blinks.
  - **Cart:** dives into the hay, only her feet stick out and wiggle, then her head pops out with straw in her hair.
  - **Gate:** folds over the beam, hangs, slides down slowly.
  - **Ravine:** runs in the air for a moment, looks down, looks at us, drops. The kite pulls her back up to the edge.
  - **Caught:** the camel sits down on her scarf, or licks her face.
  - **Storm:** rolls past as a ball of sand, stands up as a sand statue, shakes it off.
- **Natural first, funny second.** A jointed body with real weight: limbs have limits and lag, hits push the part that was hit, she rolls down slopes and slides further on steep sand, the board and kite move on their own. No stiff spinning, no feet through the ground, no limbs snapping.
- Time it like comedy: hit, a tiny pause, the slide, a pause, the small last joke, then a face to the player. The results panel must not cover the joke, and a tap always skips it.
- She is never hurt: no blood, no pain. She laughs, sulks, or is embarrassed.
- The sim still decides where and when she falls. The body is only drawn, so runs, ghosts and tests stay repeatable.

### D5. Light worth looking at
- **Soft cast shadows** on the sand from her, the kite, trees, poles, houses and birds. They stretch at dawn and dusk, shorten at noon, and shrink and fade as she jumps higher, which also helps judge height.
- **Sun side and shade side** on characters, houses, trees and dunes. A warm rim light when she rides towards the sun. Cool light bounced from the sky, warm light from the sand.
- **Light that does something:** sunbeams through arches and dust, lanterns and windows that light the sand and her as she passes, moonlight on dune edges, lightning that throws one hard shadow, glitter on sand facing the sun, heat shimmer at midday.
- Night must be easier to read: she, dangers and the pause button must stand out clearly.
- Each time of day needs its own mood, so good that someone would use it as a wallpaper.

### D6. A living world
- **Sand is alive:** grains spray from the board and depend on speed, turn and slope, small slides run down steep faces, a real groove stays behind her, wind draws ripples, a landing leaves a dent.
- **The world notices her:** birds scatter, goats jump aside, a dog runs along for a while, children on roofs wave and chase, washing swings when she passes under it, camels turn their heads, grass bends, lamps swing when she lands on a rope.
- **Life of its own:** people cooking, sweeping, flying kites, smoke, fluttering cloth, falling leaves, lizards, beetles leaving tracks, a sleeping cat on a wall. At least 12 new small things, spread out so no view is crowded.
- Wind is one system: kite, cloth, hair, grass, dust and flags all answer the same gust at the same time.
- Detail must never look like a danger or hide one.

### D7. Sound that is real
- **Rebuild sliding from scratch.** Use real recordings of sand, cloth, wood, footsteps and wind under **CC0 only**. List every file with its source and licence in `docs/AUDIO_SOURCES.md`. This replaces the rule that every sound comes from numpy; `tools/make_audio.py` may still cut, clean and mix.
- If recordings cannot be downloaded, build sand from thousands of single random grains in several layers. Never one loop of filtered noise.
- Sliding has layers that are mixed live by speed, slope, turn and landing force: low body rumble, middle scrape, fine grains, and single random details. Slow is a soft crunch, fast is a rushing hiss, a carve is a rising scrape, a landing is a thump and a spray. No loop may be noticeable within 60 seconds.
- Do not make speed only by raising the pitch. That is what sounds artificial now.
- Replace other synthetic-sounding effects the same way, first jump, landing, crash, cloth and rope. Each fall gets its own sequence matched to the picture. Riders get small voices without words: "hup", "whoa", a laugh, an "oof".
- Ambience by place: town murmur, goats, temple bell far away, crickets at night, wind over a crest.
- Sound still starts, pauses and stops correctly, and all audio stays under 12 MB in the build.

## 3. How to work

- First read `CLAUDE.md`, `PROGRESS.md` and this file, then run `bash tools/verify.sh` to know the starting point.
- Order: D0, D1, D2, D3, D4, D5, D6, D7. The size on screen decides how much detail the rest needs. Commit after each one and update `PROGRESS.md`.
- **Look at your own work.** After each step save full-size pictures and strips of 8 frames, open them and compare with "before". For falls, save strips of every reason and variation. Write in `docs/DETAIL_REVIEW.md` what you saw, what was weak and what you changed. At least **two rounds of improvement** for each part. "It works" is not a reason to stop.
- Ask of every picture: Would I know this character from her shadow? Can I feel the weight? Is something here funny, beautiful or surprising? Does anything look like a default?
- You cannot hear. Check sound with spectrograms, loudness and a loop-repeat test, put a 30 s mix of a ride in `docs/audio/`, and say plainly that the owner must judge it.
- Keep the budgets: 2 ms average script time, under 120 draw calls (1.2.0 already uses 90 to 102, so batch and use shaders), APK under 60 MB, web under 20 MB, nothing new allocated per frame. Shadows and light must work in the Compatibility renderer on phone and web.
- Never loosen a check to make it pass. Where this file contradicts an old check, change only that one, in its own commit, with the reason in `docs/DECISIONS.md`.
- Add a check `detail` to `tools/verify.sh`: her height on screen in the ranges of D1, a different fall for every reason, at least 3 variations for landing, rock and pot, no foot or board more than 5 cm inside the ground during riding and falls, and old saves keeping progress without false goals.
- Finish as version 1.3.0 with both builds in `release/`.
