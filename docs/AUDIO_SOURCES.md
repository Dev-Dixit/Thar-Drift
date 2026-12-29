# Where the sounds come from

**There are no outside recordings in this game.** Every file in `audio/files` is made by `tools/make_audio.py` and `tools/grains.py` in this repository and belongs to the project. No licence of anybody else applies.

## Why no CC0 recordings
The plan was to use real CC0 recordings of sand. On 28 December 2026 this was tried from the build machine:

| Source | Result |
|---|---|
| Wikimedia Commons | The network of the build machine does not allow this address |
| Wikipedia (to look up free audio files) | Refused twice with "too many requests" (429) |
| Two CC0 collections on GitHub (a mirror of OpenGameArt sounds, a free effects library) | Permission to attach them was declined |

On 29 December 2026 it was tried again, for version 1.3.1:

| Source | Result |
|---|---|
| Wikimedia Commons, Freesound | The network of the build machine does not allow these addresses |
| Wikipedia, eight slow questions | All but one refused ("too many requests"); that one found a single gravel footstep, half a second long and not CC0 (CC BY 4.0) |
| Six sound packages on npm, five of them with CC0 sounds | Footsteps on snow, grass, wood, carpet and concrete, sliding cards and cloth. No sand, and nothing longer than a step |

So the grains stay, and the second way of `DETAIL_SPEC.md` was taken: thousands of single random grains in layers.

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
