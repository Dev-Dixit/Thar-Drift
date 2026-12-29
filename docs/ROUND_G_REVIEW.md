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
