# Review of round G (1.3.2)

## G3 The new checks fail on the old code

| Check | 1.3.1 (74ef4b2) | now |
|---|---|---|
| `test_endings`: head first she flies up, 6 m allowed | FAIL, 138.5 m | PASS, 2.4 m |
| `test_endings`: her trunk between two pictures, 0.6 m allowed | FAIL, 3.88 m (2.40 m after the first fix) | PASS, 0.60 m |
| `test_saves`: a kite won just before a fall | FAIL, lost | PASS |
| `test_falls`: 220 real falls, uneven frames of 17 to 100 ms | FAIL, 27 out of the picture | PASS, 0 of 225 |

`test_falls` plays the real game: she jumps, holds to flip and comes down as she may, or rides on without a hand on the screen. In 400 falls with the fix alone nobody left the picture, but face first landings still sailed 5 to 7 metres up. That is limited now, see decision 91.

## G4 The falls, strips of 8 before and after

Landings are set head first, as in the bug. Moments: before, 17 ms, 50 ms, 0.15, 0.4, 0.9, 1.7 and 4.4 s.

| Fall | Verdict |
|---|---|
| Landing 1, face first | **Better.** Flew out of sight in 1.3.1. Ploughs in, slides over the crest on her belly, ends chin in hands. |
| Landing 2, roll | **Better.** Rolls along the sand up to sitting instead of through the air. |
| Landing 3, head stuck | **Better.** Goes in head first and stays there with kicking feet: now the joke has a beginning. |
| Rock 1, flat on the belly | Same, funny. Asleep at the end. |
| Rock 2, runs it out | Same, natural. |
| Rock 3, somersault | Same, turns a little tighter. |
| Pot 1, pot on her head | Same. The board stays below her feet now instead of rising through them. |
| Pot 2, foot in the pot | Same, funny. |
| Pot 3, collar | Same, the somersault stays lower. |
| Hay cart | Same, dives into the hay. |
| Gate | Same, folds over the beam and drops. |
| Ravine | Same, runs on air, the kite pulls her out. |
| Guard 1, scarf | Same. Better at 0.4 s: the board no longer cuts through her. |
| Guard 2, camel | Same, the crawl reads better. |
| Storm | Same, rolls up into a ball of sand. |

Round 1 showed her popping out of the sand between two pictures (2.4 m). Round 2 lets her come up in a third of a second (decision 92).

The strips are in `docs/images/falls_1.jpg` to `falls_3.jpg`, red is 1.3.1, green is 1.3.2.

## G5 What the graphics chip gets

The same bot rides on seeds 21, 5 and 77. Orders and uploads were counted between the engine and the graphics driver, overdraw by painting every layer with a fixed small brightness. Picture time is this machine drawing 1600 x 720 without a graphics chip: useful to compare, not a phone time.

| | 1.2.0 | 1.3.1 | 1.3.2 |
|---|---|---|---|
| Scripts, average / 99% / worst, ms | 0.75 / 1.21 / 3.13 | 1.21 / 1.70 / 2.67 | 1.19 / 1.77 / 2.69 |
| Triangles, average / most | 14,400 / 23,400 | 35,600 / 50,300 | 26,100 / 38,300 |
| Draws, average / most | 41 / 58 | 35 / 54 | 35 / 54 |
| Overdraw clear / storm / rain, layers | 3.95 / 6.01 / 5.00 | 4.28 / 5.33 / 4.32 | 2.79 / 3.85 / 2.84 |
| Uploads per frame, average / most | 23 / 41 | 28 / 48 | 25 / 43 |
| Uploaded per frame, average / most | 20 / 54 KB | 26 / 65 KB | 26 / 65 KB |
| Frames that upload pages of letters, of 2,700 | 0 | 19, up to 5.5 MB | 0 |
| Shaders built during a ride | 0 | 0 | 0 |
| Picture time, average / 99%, ms | 110 / 174 | 119 / 181 | 76 / 118 |

Causes found:
1. **Letters painted during a ride.** New sizes and words since 1.3.0 ("Perfect! +320") were painted on first use, and up to 21 pages of 256 x 256 went to the chip in one frame. This fits single late frames in an otherwise smooth ride best. All sizes are painted behind the loading picture now, `test_letters` allows none later (1.3.1 fails with 152).
2. **Far dunes behind far dunes.** Six layers, each painted far below the crest of the next: about half of the whole picture time, in 1.2.0 as well. Each ends where the next covers it now.
3. **The sheet of sunbeams**: 17,408 triangles over the whole picture, the largest difference to 1.2.0. Now 5,376.
4. **Settings sent for layers nobody sees** (rain without rain, walls without walls): about 3 uploads per frame less.

Not reduced: her own and the animals' round shading (about 9,000 triangles more than 1.2.0), and scripts, which are 0.4 ms slower than in 1.2.0 but have a lower worst frame.

**G5 stays open until the phone has measured it.** If frames are still late there, the panel tells which part grew, and the switches which layer it was.

## G6 The tuning panel

![The panel at 2412 x 1080](images/panel.jpg)

"Usual frame" is the running average, "Cause" counts for every late frame which part had more than usual. A tap on a layer starts the count again. "Engine" is Godot turning the scene into orders, "waiting" is the graphics chip and the screen. The chip's own time shows only where the phone tells it.
