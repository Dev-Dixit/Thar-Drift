# Where the sounds come from

Sliding on sand uses five real recordings since version 1.3.1. Every other sound is made by `tools/make_audio.py` and `tools/grains.py` in this repository and belongs to the project.

## Recordings
All five are from freesound.org under **CC0 1.0** (public domain, no credit needed, given here gladly). The licence was read on the page of each sound on 29 December 2026. The files in `audio/sources` are the previews of the site (Ogg), they are not part of the builds.

| File | Sound and maker | Used in |
|---|---|---|
| `scrape_565796` | [scraping-sandy](https://freesound.org/s/565796/) by Ntar10 | `sand_mid`, `sand_carve` |
| `pour_627070` | [SAND POUR](https://freesound.org/s/627070/) by nicoproson | `sand_mid`, `sand_fine` |
| `friction_576088` | [S_L_1_Friction_Sand_01](https://freesound.org/s/576088/) by Tim_Verberne | `sand_fine` |
| `shovel_467301` | [Sand slidding out of shovel slowly](https://freesound.org/s/467301/) by XfiXy8 | `sand_fine` |
| `movement_683792` | [Movement on Sand](https://freesound.org/s/683792/) by Elements-Library | `sand_slow` |

Three more CC0 recordings were looked at and left out: a hum, a fixed tone, and a hand on concrete.

`tools/recordings.py` cuts them into random pieces of 0.3 to 1.6 seconds that overlap softly, so no loop can be noticed. Each layer keeps the colour, loudness and rhythm it had, and the single grains stay below for body. `sand_low`, the rumble of the board, is grains only.

Judged by spectrum, loudness and the repeat test, **never by ear**. 1.3.0 had no recordings, because the download sites were closed to the build machine.

## How sand is made
1. A grain is one tiny knock: its own size (pitch), force, moment, place between left and right, and a ring of one or two swings. Small grains are many and soft, big ones few and loud.
2. 170 to 5,600 of them per second make one layer. How many fall at a moment wanders at random, as it does when sand gives way in small steps.
3. The knocks are heard through a dull wooden board that has no clear tone, because fixed tones are what made the old sound synthetic.

| Layer | Length | What it is | When |
|---|---|---|---|
| `sand_low` | 13 s | Rumble of the board over bumps | Louder with speed, presses down at a landing |
| `sand_mid` | 17 s | The scrape | From walking pace on, louder uphill |
| `sand_fine` | 19 s | Fine grains that rush past | Takes over at speed, louder downhill |
| `sand_slow` | 16 s | Soft crunch in small steps | Only below 20 m/s |
| `sand_carve` | 11 s | Packed sand torn away by the edge | Where the ground bends, and at a landing |
| `tick`, `spray` | short | A pebble, a small slide of sand | At random moments |

The levels are in `audio/sand_mix.gd`. Speed changes the mix and hardly the pitch (at most 12%, before it was 70%).

## Why nothing comes round again
Two players take turns with each layer. Every 3.5 to 9 seconds the other one starts at a random place and they fade into each other. `tools/check_repeat.py` compares 60 seconds of the recorded game with itself at every distance from 0.7 to 45 seconds.

## The other sounds
| Group | Made of |
|---|---|
| Landing, thud, tumble | Weight on packed sand (a falling low tone and dirt), a cloud of grains, and grains raining down after it |
| Jump, flip, scarf, awning, hay, wings | Folds of cloth that open one after another, each a crackle of fibres |
| Rope | Fibres that catch on the board, over a tight cable |
| Pot, rock, wood, rubble | Many badly tuned knocks of clay, stone or wood at random moments |
| Riders | "hup", "whoa", "oof", a laugh, spitting, a sneeze: a throat with breath, four sizes, no words |
| Places | Murmur of a town, crickets at night, a far temple bell, wind over a crest, goats, a dog |
| Music, bells, kite calls | As in version 1.2 |

## Listen
- `docs/audio/ride_30s.ogg`: 30 seconds of a real ride, recorded from the game.
- `docs/audio/slow_to_fast.ogg`: only the board, from standing to full speed in 22 seconds, then three turns.

Record again with `bash tools/listen.sh mix out.wav`.

**Not checked:** nobody has heard this on a real phone, and the machine that made it has no ears. It was judged by spectrograms, loudness and the repeat test only.
