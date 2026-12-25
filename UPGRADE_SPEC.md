# Thar Drift: make it exciting

**Spec version 3. Builds on GAME_SPEC.md (version 2).** Where the two disagree, this file wins. Everything else in version 2 still applies: technology, structure, the Godot traps, originality, saves, and all checks in `tools/verify.sh`.

The game works and looks good. The problem is that riding it is boring. This upgrade is about play, not about more menus or more decoration.

**The most important change in direction:** version 2 said to choose the calmer option when in doubt. That is over. In a normal ride, choose the option that gives the player **a decision, a risk or a surprise**. Calm ride keeps today's gentle style. Update `CLAUDE.md` with this rule first.

## 1. What is wrong, measured

`fun_report.gd` rides 60 seeds with three automatic players. Results for version 1.0.0:

| Measure | Now | Target |
| :- | :- | :- |
| Time with nothing to ride, reach or avoid in the next 2 seconds | 53% | 20% or less |
| 9 of 10 gaps between moments are shorter than | 5.1 s | 2.5 s |
| Dunes that throw her into the air for 0.5 s or more, without a jump | 0 per km | 4 to 9 per km |
| Different things to play with in the first 1,000 m | 2.7 | 6 or more |
| Time boosted, so rocks cannot hurt | 52% | 25% or less |
| Time with the combo at its maximum | 27% | 8% or less |
| Skilled player, middle run | over 6,000 m | 2,200 to 4,500 m |
| Cautious player who does no tricks, middle run | 3,900 m | 700 to 1,500 m |
| Nobody touching the screen, middle run | 657 m | 400 m or less |

Other causes, found by reading the code:

- A fort wall appears about once every 3 km and an awning once every 2 km. Most players never see them.
- There is only ever one way to go, and one answer to every obstacle: jump.
- Every run starts with the same 340 m.
- The kite, the one thing that makes this game ours, is only a meter. The player never does anything with it.
- Goals mostly count things ("Travel 2,000 m"). They do not make anyone ride differently.

## 2. Round 1: make riding fun

### U1. Feel

- **Dunes that throw you.** Add at least 6 terrain pieces with a real lip: uphill, then a steep drop within about 8 m. A quick test of two such pieces with 8 m lips raised big launches from 0 to 1.4 per km. Keep `ground_stick` at 1.0; lowering it only produces tiny hops. The terrain check limits the bend to 0.14 per metre, which is too gentle for a lip: allow up to 0.22 for lips only, and keep the ground free of visible corners.
- **Pump the slopes.** Landing on a downhill gives speed, landing flat or uphill costs some. The player should feel the difference and start aiming for downhills.
- **More sense of speed.** Start closer to Mira (about 30 m wide at low speed) and widen as she gets faster, still keeping the 1.2 s warning rule. Add wind streaks above 28 m/s, longer sand trails and foreground objects that whip past.
- **Impact.** Perfect landing: 50 ms freeze, dust ring, short camera kick, bell, vibration. Hard landing: deep crouch and heavy thud. Near miss of a rock or pot: whoosh, small bonus and 0.3 s of slow motion, at most once every 6 s.
- Slow motion and freezes change only how fast time is shown, never the simulation, so runs stay repeatable. "Reduced motion" turns them off.

### U2. Always something ahead

- Fill the road until the targets in section 1 are met, mostly with things to **ride and reach**, not with more rocks.
- **Two routes.** At least once every 400 m the path splits for 100 to 250 m: a high route (rope to awning to rooftop to rope) with more marigolds and points, and the safe sand below. Falling off the high route is allowed and simply continues on the sand.
- **Combinations.** Pieces should flow into each other: a lip that throws her onto a rope, a rope that ends at a wall, a wall jump that reaches an awning.
- **Obstacles with different answers**, not only "jump": a low beam to stay under (do not jump), a cart that moves slowly along the slope (time it), a rock pair that needs a long jump off a lip, crumbling ground that must be left quickly.
- **Rhythm.** Build up for 20 to 30 s, reach a peak, then give about 5 s of open, beautiful riding. Use difficulty waves, not one slow line that levels off.
- **The first minute.** First launch within 6 s, first rope or awning within 15 s, first rival kite within 30 s, first split route within 45 s. Dangers may begin at 120 m. Use at least 5 different openings.

### U3. Real risk, real reward

- Ribbons become **something to spend**. Breaking a rock or pot costs 2 ribbons. With fewer than 2, she crashes. Boost alone no longer protects her.
- Shorten the boost and make ribbons fade sooner, so a combo must be kept alive with the next trick.
- Points for a chain are shown growing and are only banked on landing. Crashing loses them. One more flip must be a tempting question.
- Landing gets three clear results: perfect, clean and sloppy. Sloppy (25 to 35 degrees off) keeps her riding but loses speed and all ribbons.
- The guard gets three habits, so a chase is never the same: he throws a rope lasso she must jump, he takes a short cut and appears in front, or he brings a second rider. He appears from 900 m.

### U4. Kite fights: our signature

Kite fighting is a real tradition here, and no other game in this genre has it. It must be the thing people remember.

- **Rival kites** hang in the sky ahead. Each has a clearly visible bright string running down to a flyer on a roof or dune.
- **Cut:** Mira passes through a rival's string **while flipping**. Her own kite slices it. The rival kite tumbles away, 0.3 s of slow motion, the crowd shouts "Kai po che!", she gets 2 ribbons and a large bonus.
- **Get cut:** passing through the string **without flipping** snaps her ribbons away. No crash, but the combo is gone.
- **Avoid:** staying on the ground is always safe. So each kite asks: do I go for it, and can I time it?
- Three kinds: still, swaying up and down, and a hunter that follows her height for 3 seconds.
- **Duel:** every 1,500 to 2,000 m a master with a large, special kite appears. Cut the string 3 times within 25 s to win a new kite design. If time runs out, he flies off laughing and returns later.
- One touch only. Nothing here may need a second button.
- Teach it with one hint in the world, the first time only: "Flip through the string".

**End of round 1:** export both builds and push them, so the owner can play before round 2 begins.

## 3. Round 2: make every ride different

### U5. Big moments

One of these about every 700 to 900 m, never the same one twice in a row. Each lasts 20 to 35 s, has its own rules, music change and ending, and is recognisable in one screenshot.

1. **Rooftop run:** through a blue-painted old town, roof to roof, across lanes, laundry lines and market awnings.
2. **Storm wall:** a towering wall of sand closes in from behind and fills the left of the screen. Only tricks keep her ahead.
3. **Kite festival:** dozens of kites and strings, a cheering crowd, cuts chain into each other.
4. **Caravan:** bounce along the backs of a moving line of camels. Each camel's bell plays the next note of a tune.
5. **Falling bridge:** a rope bridge over a deep gorge breaks apart behind her.
6. **Stepwell plunge:** a huge drop down the steps of a giant well, through water, and out through a tunnel into the light.

### U6. A reason to ride again

- **A journey.** A hand-drawn map with 8 places. At the very start, a gust tears away the golden kite of Mira's grandfather. It is seen far ahead, a little closer at each place. Told only in pictures, under 10 seconds each time. Reaching a place unlocks its postcard and lets runs start there.
- **Daily ride:** the same track for everyone each day, taken from the date. Three tries. Mira's best try rides along as a soft ghost. Works offline.
- **Goals that change how you ride.** Rewrite all 60. No more than 15 may simply count distance or marigolds. Good examples: "Cut 2 kites in one jump", "Take the high route from start to end", "Outrun the storm wall without breaking a rock", "Land 3 sloppy landings and still win a duel".
- **Riders with abilities, not percentages**, all on the same one touch: Mira cuts kites from a little further away. Kabir gets a boost for landing on the drum beat. Tara can jump once more in the air. Dadi smashes rocks without paying, but flips slowly.
- **Results** always show one thing the player nearly reached: "Only 60 m from the Blue Town".

### U7. Sound and polish

- Music must react clearly: drums enter in a chase, everything drops to one note during slow motion, each big moment has its own theme.
- A crowd for kite cuts, a different call for each rival.
- One full visual review as in section 12 of version 2, for every new element and every big moment.

## 4. How to work

- Move `fun_report.gd` to `tests/fun_report.gd` and run it once before changing anything, to confirm the "Now" column.
- Add each new element and event to its lists, and add it to `tools/verify.sh` as the check `fun`, which passes only on `FUN: ALL PASS`.
- **Do not change its targets or the way it measures.** The skilled bot may be taught new elements, but it may only use the one-touch input and what is visible on screen. Do not make it play badly on purpose to hit a distance target; change the game instead.
- Some old checks describe the old game (for example no danger before 250 m, or the bot reaching 2,000 m on 90 of 100 seeds). Replace only those that this file contradicts, each in its own commit with the reason in `docs/DECISIONS.md`. For the bot, the new rule is 2,000 m on at least 55 of 100 seeds, and no crash may be unavoidable.
- Numbers are not enough. After each step, save strips of 8 frames for the new moments, look at them and ask in `docs/FUN_REVIEW.md`: What is the player deciding here? What could go wrong? Would someone show this to a friend? If there is no good answer, change it.
- Remove or rework anything that stays dull. Cutting is as good as adding.
- Continue `PROGRESS.md` with U1 to U7. Commit and push after each.
- Set the game version to 1.1.0 after round 1 and 1.2.0 after round 2. Show it in the settings screen.
