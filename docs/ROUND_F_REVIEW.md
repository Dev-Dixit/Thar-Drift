# Review of round F (1.3.1)

Pictures are strips of 8 frames of the same ride in 1.3.0 and 1.3.1 (`tests/camera_strips.gd`) and `shots/fall_ends.png`. The questions are those of `docs/FUN_REVIEW.md`: is it exciting, can it be read at once, would you want to see it again?

## F1 Camera

**Before:** she stands at 15% of the width, the horizon is always level, and a drop looks like a flat stretch.

**Round 1.** Tilt, room to move, dip and pushes. Exciting: hardly, the tilt was under 2 degrees and she moved by 3% of the width. Readable: yes.
**Round 2.** More tilt in drops, she drifts forward and back, landings sink deeper. Exciting: yes in drops, not yet in flips and glides. Readable: no, she became too small when a danger came, because the free move and the needed one were one number.
**Round 3.** Two separate numbers, full strength only over empty sand. Flips push in and follow her, glides level out and widen. Exciting: yes. Readable: yes, warning 1.25 s or more. Again: yes, a drop now has a before, a fall and a landing.

| | 1.3.0 | 1.3.1 | Limit |
|---|---|---|---|
| Whole kite in the picture, 20:9 | 89.87% | 100% | 99% |
| 21:9 | 87.49% | 100% | 99% |
| 4:3 | 99.92% | 100% | 99% |
| Tilt, most | 0 | 4.7 degrees | 5 |
| Tilt, fastest | 0 | 15.5 degrees a second | 16 |
| Empty corners in 110 pictures, 4:3 and 21:9 | not tilted | 0 points | 0 |
| Reduced motion | | tilt 0, pushes 0 | 0 |

## F2 Endings

**Before:** 30 pairs of last poses alike, 10 of 15 sit, 82 of 160 falls end like the one before, 12 poses freeze.
**Round 1.** Fifteen poses. Asleep looked like sitting, the lady like chin in hands, and the hug missed the camel.
**Round 2.** Those three were drawn again. In the ravine her legs were turned the wrong way round, which 1.3.0 did too; fixed.
**Now:** the two most alike are 0.31 m apart (0.24 needed), two sit, none freezes, no ending twice in a row.

## F4 Smooth riding

Three rides of 25 seconds (seeds 21, 5, 77), 4,500 frames, the lowest of three runs for every frame, times in milliseconds on this machine.

| | 1.2.0 | 1.3.0 | 1.3.1 |
|---|---|---|---|
| Script, average | 0.74 | 1.25 | 1.19 |
| Script, 99% | 1.22 | 2.55 | 1.67 |
| Script, worst | 2.54 | 4.51 | 2.42 |
| Frames over 3 ms | 0 | 23 | 0 |
| Frames over 2 ms | 4 | 112 | 4 |
| Draws, average / most | 48 / 62 | 42 / 66 | 42 / 66 |
| Triangles | 19,300 | 27,300 | 44,600 |
| One picture at 1600 x 720, software drawing | 109 | 148 | 120 |

Causes, biggest first:
1. **Pixels.** Sunbeams over the full screen, a heavier sand shader and hidden dune layers. Fixed: beams and dust are worked out at the corners of a mesh, lighter sand, layers end where they are covered.
2. **Starting sounds.** The sound was the slowest part in 45 of the slow frames of one run in 1.3.0, in none in 1.2.0, in 3 now.
3. **Shadows, new in 1.3.0:** 0.19 ms, now 0.13. Only what is in the picture casts one.
4. **Goals in every frame and saving during a ride.** Moved, see decision 80.

The first cheap beams, on a square grid, were blotchy just below the sun. They are a fan around the sun now: every beam runs along a line of the mesh, and the picture differs from 1.3.0 by at most 2 of 255 steps.

The average is still above 1.2.0, because riders with faces, shadows and animals are drawn that 1.2.0 did not have. What cannot be known here: how the phone's own graphics chip takes it. The tuning panel shows late frames, the longest frame and its slowest system.

## F5 and F6

- **F5.** Round 1 mixed the walls with the haze: they turned grey by day. Round 2 used a pale blue, but the strong part behind her was missing, metres were taken for screen points. Round 3: windows and bunting behind her go quiet at dawn, day, dusk and night, and the town stays blue.
- **F6.** A rival kite behind a label: 9,396 of 31,381 drawn frames in 1.3.0, 0 of 36,121 now.

## F7 Sliding sound

The running game recorded with `tools/listen.sh`, 60 seconds at one speed.

| | Grains, 1.3.0 | Recordings, first try | Now |
|---|---|---|---|
| Likeness to itself at 7 / 17 / 28 m/s (0.25 allowed) | 0.08 / 0.06 / 0.04 | 0.09 / 0.04 / 0.05 | 0.10 / 0.06 / 0.05 |
| Loudness | -28 / -26 / -23 dB | -28 / -27 / -23 dB | -28 / -27 / -23 dB |
| Small steps at 7 m/s | 0.56 | 0.27, too even | 0.53 |

Nobody has listened to it yet.
