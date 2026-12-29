# Decisions

Choices made while building, with the reason. Newest at the bottom.

1. **Own simulation, metres, y down.** Same orientation as Godot drawing, so no flipping of angles. A backflip is a negative rotation.
2. **Ground is described by slope keyframes.** Height is the integral of a smooth slope, so the surface has no corners by construction. Pieces are data in `content/pieces.json`; each begins and ends at slope 0.15 so any two join.
3. **Spacing uses the top speed.** Must-react obstacles are at least 36 m apart, 1 second at 36 m/s, so the 0.9 s rule holds at every speed.
4. **Ribbons are the multiplier.** Every landing banks the points times the ribbons. Ribbons stay during the boost, then fade one by one; a new trick before the last one has gone continues the chain. "In one chain" in goals means before the last ribbon has faded.
5. **Holding on after a jump becomes a flip after 0.17 s.** A normal tap never starts a flip by accident, and there is no need to lift the finger.
6. **A tap just before landing never rotates the board.** The jump buffer would otherwise cause crashes.
7. **Ropes and awnings never crash her.** Upside down she simply passes through the rope. Calmer.
8. **Speed is kept on landing.** At most a touch of forward speed is lost, so landings feel like flow and not like braking.
9. **Calm mode falls:** she tumbles, the kite lifts her back on the board after a moment and she is safe for 3 seconds. No score, no chaser.
10. **The guard gets tired** after 24 seconds, so a chase always ends.
11. **Fonts:** Yatra One for titles and Mukta for text, both free under the SIL Open Font License (licences beside the files). They carry the feel of Indian sign painting.
12. **Screens are laid out for 960 x 720** and grow sideways, so 4:3 is the tightest case and wider phones only gain room.
13. **She sees at least 1.5 seconds ahead** at any speed. The camera widens instead of moving her. The test uses the same camera as the player.
14. **Bounces are placed on the arc of a real jump,** worked out from the expected speed, so an awning is always where a well timed jump comes down.
15. **While the guard chases,** she moves towards the middle of the picture so that he can be seen.
16. **Second chance** is bought once and then helps once in every run.
17. **Web page and game share one loading picture.** The page lifts the kite to 60%, the game carries on from there. On Android the boot splash is the first frame of the same picture.
18. **In portrait on web** the page covers the game with a turning phone and the ride pauses.
19. **Sound files:** loops and music notes are .ogg, short effects .wav so they start at once and cost no decoding. 99 files, 8.4 MB.
20. **Music is a small rule book, not a track:** four-bar bass, a tune that returns changed, flute only when there is energy, hand drums only at high speed or in combos. At night it gets lower and emptier.
21. **A muted loop is stopped,** not played silently, to save battery.
22. **The memory check compares the busiest moments of minute 2 and minute 12,** because sounding notes come and go. The limit stayed at 1 MB.
23. **The flow check runs in a small window.** The cloud machine draws without a graphics card, and that slowness is not the game's.

## Round 1 of the upgrade

Where these disagree with decisions 1 to 23, these win.

### Old checks that were replaced
24. **Terrain bend:** still under 0.14 per metre, but up to 0.22 inside the marked lips. The upgrade (U1) allows this for lips only. The check for visible corners is unchanged and still covers the lips.
25. **First danger from 120 m instead of 250 m,** as U2 asks. The second rock of a pair is not measured against its partner: U2 wants pairs that are cleared with one long jump, so the pair is one obstacle with one answer. Everything else still keeps 0.9 s at top speed.
26. **Bot: 2,000 m on at least 55 of 100 seeds** instead of 90, as section 4 says, because the new game has real dangers. The other half of the new rule is the check `avoidable`: whenever the bot falls, the run is wound back and other timings of the button are tried until one gets past that place. A fall with no way out fails the check.
27. **Speed change in one step:** still under 1.2 m/s everywhere on the ground and in the air. The moment of touching down is measured on its own, under 8 m/s, because U1 asks for pumping: landing on a downhill turns the fall into speed.
28. **Rocks and boost:** the old check wanted a boost to break rocks. U3 says boost alone gives no protection and breaking costs 2 ribbons, so the check now tests exactly that.

### New choices
29. **A wider picture than asked.** She sees 1.5 seconds ahead, more than the 1.2 seconds U1 asks for, because the picture widens a moment later than she speeds up. The bot check measures 1.22 s in the worst case.
30. **Freezes and slow motion only stretch the time that is shown.** The simulation runs the same steps, so a replay is identical. They are off with "Reduced motion" and in Calm ride.
31. **The guard throws his lasso only from 18 m or closer,** so the noose can be seen before it flies. While he rides outside the picture his face sits at the left edge with the distance.
32. **His short cut needs an empty stretch:** no obstacle, no lip and no rival string near it. One question at a time.
33. **Three prize kites, never for sale:** Tiger, New Moon and Serpent. The master always flies the next one she does not own. When she has all three a win pays 200 marigolds.
34. **The string hint sits on the sand** below her and not beside her, where it would cover the string.
35. **News about a danger skips the queue** of finished goals at the bottom of the screen.
36. **The strips are replays.** A scout plays a copy of the run and writes down every press, then the real game plays the same presses while the pictures are taken. They show what a player sees, not a staged scene.
37. **Every rival in the picture is drawn, and the strips and the performance check now prove it.** The strip of a swaying rival showed a cut without a kite: kites that were cut kept their place in the pool for good, so later rivals had none left.
38. **The picture check could miss errors.** `cat | grep -q` with `pipefail` reads as "nothing found" when the log is long. It now searches the files directly and removes old pictures before it takes a chosen few.

## Round 2 of the upgrade

### Old checks that were replaced
39. **Riders no longer have percentages.** U6 asks for abilities instead, so "Kabir is faster than 1.0" can never be true again. The saves check now looks whether the chosen rider's ability still works after a restart, and `tests/test_again.gd` proves each ability against a rider who does not have it.

### New choices
40. **The rhythm of a long ride:** first big moment at about 600 to 700 m, then one every 900 m on average (540 to 1,300 m), never the same twice in a row, all six before one comes back. The storm and the bridge never come first: they want a warm rider. A duel sits between every second pair.
41. **The big moment of a new place comes just before its gate.** The Blue Town arrives with its rooftops, so a place is something she rides through and not a line on a counter.
42. **A place is reached at its gate, not at a landing.** It counts the moment she passes its gate, also when she falls right behind it. The postcard waits until the ride is over, because nothing may cover a running game.
43. **Calm ride has no places.** Nobody should earn the journey in a ride that cannot end.
44. **The daily ride is always Mira without the workshop,** so the same track really is the same for everybody. A try counts from its start. A try that is given up still counts for the best one.
45. **The last kite is the golden one.** It cannot be bought or won, only reached.
46. **Further out it gets harder sooner:** full difficulty at 3,600 m instead of 6,000 m, more rocks and pots, wider ravines, a faster storm and bridge. With the big moments a skilled player came too far (5,193 m in the middle, the target is 4,500 m at most). The start did not change.
47. **Every chase has its own piece of road.** With more obstacles the guard never found room for his short cut, and big moments scared him off after one second. The picture check found it: no strip of a short cut could be taken. Behind each post there is now an even road with a rope above it: ride high and he can do nothing.
48. **Whoever comes down from a long flight right behind the guard is let through.** She could not have done anything else.
49. **Rocks and pots have a thin light edge.** In front of the festival crowd a pot was just one more colour.
50. **No new sound files for round 2 beyond the reed, bells and calls.** The sound budget of 12 MB is nearly used, so arriving at a place plays the gong and the crowd that are already there.
51. **Every stretch of open country begins with what only its landscape has:** fort walls, awnings and ravines, or the water of the gardens. The big moments, duels and chases had pushed them almost out of the game: in 30 long rides not one ordinary fort wall was left. In the same way a piece she has not met in this ride is more likely than one she has.

## Detail round (DETAIL_SPEC.md)

52. **Goals are saved by name, not by place in the list.** Round 2 put new goals between the old ones, so an old "2-2" ticked a goal nobody had done. Saves are version 2 now; old place numbers are dropped, everything else stays.
53. **Top speed is 32 m/s instead of 36** and "Reach 34 m/s" became "Reach 30 m/s". With 1.2 seconds of warning, 36 m/s needs a picture so wide that she is under 11% of it. Close up, 32 looks faster than 36 did.
54. **The camera works out where she will be** instead of keeping a fixed reserve: it rolls her down the coming slope and shows that far. Empty sand may leave the picture when it has to, a danger never.
55. **In a high flight she may be smaller than 11%,** for about 1.5% of a ride: 15 to 20 m above falling ground the danger below must still be seen in time, and that is worth more.
56. **Distance and marigolds moved to the right,** next to the pause button (left-handed: as before, mirrored). With the closer camera she and her kite live in the top left.
57. **The storm no longer gets faster further out.** It did so by 12%, made for a top speed of 36 m/s. At 32 nobody could escape it at 4.6 km, and the `avoidable` check found that. Its speed at the start is unchanged and far out it is now 5% slower.
58. **The results wait for the end of the fall** (3.2 to 3.9 seconds), and a tap skips the rest. The simulation is over after one second as before, only the picture goes on.
59. **The board follows the ground with both ends** in the picture, while the simulation still has one point. Nothing about landings or speed changed.
60. **Which variation of a fall she gets comes from the seed and the place,** so the same ride always ends with the same joke.
61. **All shadows lie on the sand and are one draw call.** They follow the curve of the ground and know nothing of walls, which is what makes them cheap enough for phones.
62. **Sun, shade and rim come from the soft edge every shape already has.** Its corners store where outwards is, so no new pictures and no second pass are needed.
63. **The animals beside the track are only pictures.** The simulation does not know them, they keep 9 m before and 5 m behind every danger, and dusty colours keep them from looking like something to jump over.
64. **One wind for everything.** The same gusts move kite, scarf, hair, grass, flags, washing and dust.
65. **Sand is made of single grains, not recordings.** CC0 downloads were blocked or declined (the list is in `docs/AUDIO_SOURCES.md`), so the second way of the spec was taken.
66. **Two players take turns with every sliding layer** at random places. That removes the loop itself instead of hiding it.
67. **The `audio` check now looks for the sand layers** instead of the single `sand` loop, which no longer exists. It asks for more than before: three layers at once, a different mix at every speed, a sound for every moment of a fall.
68. **Falls into a ravine, into the storm and caught by a guard have no thud at the start,** because nothing hits the ground at that moment.
69. **Sliding loops are paused, not started again.** Starting inside an .ogg file took up to 18 ms in one frame. Now every loop is started once on the title screen and only paused and continued afterwards.
70. **The checks run at most one per processor, and the menu check no longer draws.** Before, time limits measured the queue and the speed test measured the drawing of its neighbour. No limit, button or rule changed. The menus themselves are still drawn by `tools/shots.sh`.
71. **Below 23 m/s only dangers widen the picture.** Empty sand further down may be cut off, she stays at 16 to 20%. (Decision 73 says how it also holds after flights.)
72. **A danger is fetched into the picture early.** Staying close over empty sand first cut one warning to 1.13 s. Now the camera widens 1.55 s before a danger is reached and reacts faster in a big launch. The shortest warning is 1.22 s again.
73. **The camera knows the landing before it happens.** It works out from her fall how fast she will ride on. For a calm landing it closes in while she is still falling, for a fast one it opens early. So she has her size when she touches the sand, and the picture never closes in by more than 2.5% in one frame. A hard limit alone reached the size too, but jumped by up to 27%.
74. **Small animals are larger than life.** A lizard in its true size is four pixels long at riding speed. Being noticed wins over being right.
75. **The flute never stays away longer than seven bars.** Before, only chance decided, and one ride of 75 seconds in a few had no flute at all. The sound check found it.
76. **The camera plays freely only over empty sand.** Pushing in, leaning back and moving her forward all cost sight. They run at full strength only while no danger is nearer than 2.3 seconds, so the 1.2 second warning and her size stay as they were.
77. **Tilt follows the slope slowly** (about 3 degrees, 5 at most, 16 degrees a second at most). The horizon says "down", but never swings with every bump.
78. **Short sounds are packed for the start of the game.** Starting an .ogg file costs about 0.6 ms, and a landing in 1.3.0 started up to five. They are stored in a light format (QOA) that starts at once. Only the long loops stay .ogg.
79. **Dune layers end where the next one covers them,** and the veil of dust is worked out per corner of a grid instead of per pixel. More triangles, far fewer pixels, the same picture.
80. **Goals are looked at ten times a second, and saving waits** for a pause or the end of the ride. Both used to happen in the middle of a jump.
81. **Every fall has its own ending, and most have a second one.** The ending seen last is never chosen again, also not after another kind of fall with the same ending. A forced second ending may take the place of the seed's choice: a joke told twice in a row is worse than one that is not repeatable. This refines decision 60; the fall itself still follows seed and place.
82. **Only two of the fifteen sit:** on the board as if it were a raft, and in the hay cart. The rest lie, hang, crawl, walk, bow or stand on their heads.
83. **The town steps back instead of getting an outline for her.** Its walls lose contrast, most of all behind her and her kite. An outline would look like a sticker, and the town stays blue.
84. **A rival kite slides down its own string to stay under the labels.** So the string she has to cut is drawn exactly where the simulation has it. Where no string is left to slide down, on a high crest, the kite fades out.
85. **The benchmark takes the lowest of three runs for every single frame.** The rides are the same every time, so what differs between runs is this machine, not the game.
86. **The pictures are drawn in eight parts, one for each free processor.** With the new checks `verify.sh` took 488 seconds; before, four parts waited until every other check was done. The same pictures and the same checks, only the queue changed.
87. **The camera looks 1.31 seconds ahead again, as in 1.3.0.** 1.33 was tried in this round. The bot looks as far as the camera, so it rode a little differently and the 400 random attempts of `avoidable` no longer found the way past one ravine (it exists, attempt 1,143 found it). The shortest warning holds with 1.31 as well, so the old value is the simpler answer.
88. **Real sand on top, grains below.** Five CC0 recordings are cut into random pieces, given the colour of the old layers and their rhythm. Without the rhythm slow sliding sounded even, like hiss: the variation fell from 0.56 to 0.27, now it is 0.53. This replaces decision 65.
89. **She is lifted out of the sand in one piece before a fall begins.** Upside down she is drawn with her head deep in the sand, and pushing the joints out one by one gave them over 100 m/s: she flew up to 183 metres and the camera lost her. No joint moves faster than 36 m/s any more.
90. **What she won is also written when the app is put away during a fall.** This closes a gap that decision 80 opened.
91. **She may not bounce off the sand faster than 6.5 m/s.** Real rides with a flip held into the ground (`tests/test_falls.gd`) showed that a fast spin still pushed her 7 metres up after decision 89. Only the pull of the kite in a ravine goes higher, on purpose.
92. **For the eye every fall starts from the pose she had before.** The body starts on top of the sand (decision 89), but drawn like that her trunk jumped 2.4 metres within one picture. The difference fades away over a third of a second.
93. **Every letter is painted behind the loading picture, in every size.** The engine paints a letter the first time it is shown and then sends the whole page to the graphics chip. In three rides of 1.3.1 that happened in 19 frames, once 21 pages (5.5 MB) at the same time. `tests/test_letters.gd` allows none.
94. **A far dune ends where the next one covers it.** The shader knows the shape of the next layer, so each strip stops half a metre below that crest, and the last one below the lowest sand in the picture. 160 pictures with and without: no value differs by more than 1 of 255.
95. **The sheet with the sunbeams has 5,376 triangles instead of 17,408.** The largest difference in a picture is 6 of 255 where a beam ends in a storm, too soft to see.
96. **She and the animals keep their triangles.** They are most of what is left of the difference to 1.2.0 (about 9,000 triangles): the round shading of 1.3.0 needs them, they cover few pixels and no upload grows with them.
97. **"Waiting" begins when the engine has given its last order.** Android hands the picture over after that, so waiting for the chip and the screen lands there. On a desktop the engine hands it over itself and the same time counts as "engine".
