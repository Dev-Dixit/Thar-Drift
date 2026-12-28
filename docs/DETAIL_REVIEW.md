# Review of the detail round

For every part: what I saw in the pictures, what was weak, what I changed. Her
height is measured by `tests/test_detail.gd`.

## D1 Closer camera

**Before (1.2.0):** she was about 9% of the height in normal riding and 6% at top speed, a coloured dot in a wide, half empty picture.

**Round 1.** Camera rebuilt: it computes the place she reaches in 1.3 s, she stands at 15% of the width, top speed 32 m/s.
- Weak: she and her kite slid under the distance counter in the top left; the kite was cut off by the edge; in chases she fell to 10% because the guard's side of the picture was as wide as at low speed.
- Changed: counter to the right, shorter string and a left and upper limit for the kite, the room for the guard shrinks with speed.

**Round 2.** Looked again at day, fort, night, storm, rope, combo and the flip strip.
- Weak: right after a landing at top speed the picture was still as wide as the flight before; rivals' kites pulled the picture open.
- Changed: it closes in faster once it is wider than needed; a rival's kite may widen it only until she is 11.45%.
- Now: 18.7% in normal riding (14.3 to 20.0 for most of it), never under 11.4% at top speed on the sand, 30% on the title and in the results. High flights are the exception (decision 55).
- Still open for D2 and D5: at this size her body looks simple, and at night she is hard to read.

**Round 3.** The whole spread measured instead of the middle.
- Weak: only 73% of normal riding was between 16 and 20%; the camera went wide for empty sand, for the guard, and came back slowly after a flight.
- Changed: below 23 m/s only dangers may widen the picture, she moves less to the middle in a chase, the camera closes in faster. That cost a warning (1.13 s), so dangers are now fetched into the picture early. Result: 97% in the range, never under 16.1% after half a second, shortest warning 1.22 s, and the check asks for the range itself.

**Round 4.** The last 3%, all right after flights and slowdowns.
- Weak: the camera trailed behind while she slowed down, and only began to close in after touchdown. A first fix with a hard limit held the size but jumped by up to 27% in one frame, so it was thrown away.
- Changed: the camera leads while she slows down and works out her landing speed while she is still falling.
- The last frame outside was a glide with a rough landing. The camera now expects that touching down costs speed. On 4:3 that cut a warning to 0.98 s, the new check caught it, so tall screens keep their own rule.
- Now: 16 to 20% for all 18054 frames of normal riding on a phone, at most 2.5% closer per frame, and a check for both. The warning of 1.2 s is now also checked on 4:3 tablets and 21:9 phones; before, 4:3 only had 1.17 s.

## D2 Riders with character

**Before (1.2.0):** one doll in four colours: short legs, no neck, a dot for an eye. As a black shape Kabir and Mira were the same person.

**Round 1.** New figures, 6 to 6.5 heads tall, each with a body of their own: 36 bones, still one draw call.
- Weak: Mira's braid was a chain of balls; elbows bent the wrong way when a hand was high; eyes sat on the edge of the face and looked frightened even when calm; Tara's map looked like a bone.
- Changed: overlapping plaits with a tassel, elbow direction chosen from the hand, calm eyes smaller than scared ones, map with rolled ends and a ribbon.

**Round 2.** All four as black shapes and 32 faces (`shots/cast*.png`).
- Weak: brows floated above the head when delighted; Dadi's skirt hid her feet; Tara's glasses had no rims, so nobody could see she wears any.
- Changed: brows stay on the face, shorter skirt, golden rims.
- Now: braid and flying scarf (Mira), drum and turban tail (Kabir), tall with a bun and a map (Tara), small with a stick and a shawl (Dadi) can be told apart by shape alone.

**Round 3.** Next to 1.2.0 once more, at the size of the game.
- Weak: when she laughs, brows and closed eyes became one dark bar, like sunglasses; Tara and Dadi were so faded on the Riders screen that nobody could see whom to unlock.
- Changed: thinner, lower laughing eyes; locked riders are shaded instead of transparent.

**Round 4.**
- Weak: the raised brows still melted into her hair.
- Changed: no brows while the eyes laugh. Forehead, bindi and eyes are separate now.

## D3 Movement with weight

**Before:** she stood on the board like a figure on a cake; a landing moved her knees for 0.1 seconds.

**Round 1.** Thirteen springs for hips, chest, head and hands; the knees take a landing first, then the body, then the hair.
- Weak: standing up from the start was a jump cut; the scarf passed through the sand; in a flip she stayed half open and it read as slow.
- Changed: poses blend, hair and cloth lie on the ground when they touch it, tight tuck and wide opening before she lands.

**Round 2.** Strips of a flip, a high flight, a perfect and a sloppy landing, a rope and a chase in the real game.
- Weak: the board cut into the sand in the bottom of a valley; she looked straight ahead when a rock came; nobody noticed the hand in the sand because no sand moved.
- Changed: the board lies on the sand with both ends, her eyes follow the next danger or the rival's kite, the dragging hand throws up grains; she points at kites, waves at the festival, looks back at a chaser.
- Measured: no foot and no end of the board is more than 5 cm inside the sand (`detail` check).

## D4 Falls

**Before:** one stiff body turning in the air for every reason, and the results panel after 0.45 seconds.

**Round 1.** A jointed body with weight, 15 different falls, on a plain slope.
- Weak: it bounced like rubber; in the ostrich fall her head could be seen under the sand; the hay lay on the slope like a hat; the broken pot around her neck looked like a flute; the ball of sand had corners.
- Changed: sand takes the bounce away, a mound around the head, hay without corners that follows the slope, a jagged collar, a round ball.

**Round 2.** The same falls in the real game, all 15 strips (`shots/fall_*.png`).
- Weak: the camel came too late and her scarf lay on the ground beside it; the kite hid the shouting guard; she floated for a moment between belly and sitting (rock 1); the pot she wears still stood on the sand behind her; Kabir's feet sank in the ostrich fall.
- Changed: the camel is there after a second and the scarf is stretched tight from its belly to her neck; the kite keeps to the other side; hips stay on the ground while she turns round; the pot is gone; legs always collide.

**Round 3.** Every fall again with 16 frames, judged as motion.
- Weak: landing 1 had no last joke; in landing 2 she lay flat with the board on her feet and then jumped up from nothing; the collar of pot 3 was hardly seen; at the gate she hovered before the last pose; after the ravine she sat on air beyond the edge.
- Changed: a fountain of sand and swinging feet; a real somersault; a big ruff and a royal wave; nothing starts inside the sand any more; the string pulls her up by the hands and she sits on the ground.
- New check: at six places, uphill, crest and steep slope, nobody may end a fall above the sand.

| Reason | The joke |
|---|---|
| Landing 1 | Face first, a long slide with her feet in the air, blows out a fountain of sand, then lies there with swinging feet as if this was the beach |
| Landing 2 | Rolls up into a proud sitting pose, arm up, and tips over backwards |
| Landing 3 | Head in the sand like an ostrich, legs kick, plop, a sandy face |
| Rock 1 | The board stops, she does not, and it comes after her and taps her head |
| Rock 2 | Lands running, throws up her arms, and the board takes her feet away |
| Rock 3 | On her back, the board falls from the sky and sticks between her feet |
| Pot 1 | Wears the pot, knocks on it, lifts it, blinks |
| Pot 2 | Throws the pot away with pride, and it comes back down on her head |
| Pot 3 | Rolls through the shards, sits up with the broken rim as a ruff and waves like a queen |
| Cart | Dives into hay, feet wiggle, a head with straw comes out |
| Gate | Hangs over the bar like washing, slides down, and lies there as if she had meant to |
| Ravine | Runs on air, looks down, waves at us, drops, and the kite brings her back |
| Caught 1 | The camel sits on her scarf, she walks off and snaps back |
| Caught 2 | The camel licks her face while the guard shouts |
| Storm | Rolls past as a ball of sand, stands there as a statue, shakes it off |

**Last look.** All 15 strips again in the finished version: every joke can be read without words, no two are alike, and nobody floats at the end. The walk on air at the ravine is the only thing against nature, on purpose.

## D5 Light and shadows

**Before:** flat colours, no cast shadow except a small dark spot, and at night she, the rocks and the pause button sank into the blue.

**Round 1.** Shadows on the sand in one draw, a sun side and a shade side on everything, rims, sunbeams.
- Weak: shadows too thin to notice; she was too dark by day and too pale at night; the beams stood like the spokes of a wheel; the pause button was lost in the night sky; houses in the town looked like round towers.
- Changed: deeper and darker shadows; her night colour is cool instead of grey; uneven beams that turn slowly; a fine cream edge around dark buttons; less roundness on walls; the light edge of a danger keeps its light in the dark.

**Round 2.** Dawn, day, golden hour, dusk, night, rain, storm and town next to version 1.2.
- Weak: the shadow of a tree began with a hard edge at the trunk; the bright line along the crest was the same on both sides of a dune.
- Changed: the trunk's shadow starts soft and is thinner; only faces towards the sun get the bright line and the glitter.
- Good: golden hour with beams through the trees, moonlit walls next to warm windows, the pool of light below a lantern in the rain.

## D6 A living world

**Before:** birds, and nothing else that knew she was there. The groove was a dark line painted on the sand.

**Round 1.** Seventeen small living things, a real groove, single grains.
- Weak: they noticed her when she was already past; most stood in front of a tree trunk; the washing line leaned like a falling fence on a slope; grains were one pixel wide and could not be seen; the eagle flew above the picture.
- Changed: they wake about one second before she arrives, whatever her speed; nobody stands in front of a tree, a lantern or a house; posts stand upright; bigger grains; a lower eagle.

**Round 2.** All seventeen again, in three pictures each (`shots/life_*.png`), and landings enlarged.
- Weak: the splash of a landing flew off as one block; two herds of goats came one after the other; legs of the children looked like one stump.
- Changed: every grain has its own forward speed; the order of the lists; feet further apart.
- Good: the dog that races her at golden hour while a cat watches, the peacock that opens his fan, the pots that sway on the carrier's head.

**Round 3.** All of them at riding size. In 1.2.0 this sand was empty.
- Weak: lizard, gerbils, beetle, chicks and butterflies were specks.
- Changed: the small ones are drawn 1.15 to 1.7 times larger, their shadows too.

**Round 4.** The same, enlarged.
- Weak: on a slope the chicks at the end of the row sank into the sand.
- Changed: everyone in a group finds the sand below their own feet.

| Who | What they do when she comes |
|---|---|
| Goats | Jump aside with stiff legs, one after the other, then stare |
| Dog | Races her, gives up, sits and wags |
| Cat | Arches her back |
| Lizard | Dashes along and dives into the sand |
| Peacock | Opens his fan and lets it shiver |
| Hen and chicks | Flutter off, the chicks hop behind |
| Gerbils | Vanish into their holes, one looks again |
| Beetle | Pushes his ball faster |
| Butterflies | Fly up in all directions |
| Fireflies | Spread out (night only) |
| Tumbleweed | Hops with the wind |
| Eagle | Circles, his shadow crosses the sand |
| Children | Wave with both arms, jump, run along |
| Water carrier | Stops, holds her three pots, they sway |
| Tea seller | Raises his cup |
| Washing | Is pulled along by her wind |
| Heron | Flies up |

Camels of a caravan turn their heads as well. Grass, flags and lamps bend when she rushes by.

## D7 Sound

Judged by spectrograms, loudness and a repeat test, never by ear.

**Before:** one 6 second loop of filtered hiss for sand, played up to 70% faster with speed. The repeat test finds it at once: likeness 0.84.

**Round 1.** Five layers of single grains, cloth, weight, voices, places.
- Weak: a few huge grains clipped; bright level lines in the scrape and carve layers, which is the tone that sounds synthetic; the temple bell was cut off.
- Changed: a limit on the biggest grains, a dull board without tones, a shorter bell.

**Round 2.** The running game recorded with `tools/listen.sh`.
- Weak: the board was nearly silent at a steady speed, because constant tables inside a constant array read as 0. The repeat test had passed on that silence.
- Changed: one flat table, and the test now also asks for loudness.

**Round 3.** Recorded again.
- Weak: the board was too loud next to the music and too deep at full speed.
- Changed: 3 dB less board, less rumble at 32 m/s.
- Also: starting a loop inside its file cost up to 18 ms in one frame. Loops are now paused and continued instead.
- Now: likeness 0.05 at 17 m/s and 0.10 at 7 m/s over 60 seconds, at a loudness of -26 and -28 dB. From slow to fast the high grains rise by 23 dB and the low rumble by 15.
