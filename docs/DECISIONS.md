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
