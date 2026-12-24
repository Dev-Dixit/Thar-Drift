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
