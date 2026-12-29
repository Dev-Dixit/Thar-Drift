# Progress

- [x] **M1** Movement prototype: riding, jumping, flipping and landing pass the simulation tests
- [x] **M2** Terrain, all rideable elements, fairness, phone test build
- [x] **M3** Look: sky, layers, rider, kite, particles, weather
- [x] **M4** Full screen flow, from loading to results
- [x] **M5** Audio
- [x] **M6** Goals, riders, workshop, saves
- [x] **M7** Android and web builds, safe areas, performance
- [x] **M8** Polish pass (visual review, section 12)

## Upgrade round 1 (UPGRADE_SPEC.md)

- [x] **U1** Feel: throwing dunes, pumping slopes, speed, impact
- [x] **U2** Always something ahead: split routes, combinations, new obstacles, rhythm, first minute
- [x] **U3** Real risk, real reward: ribbons to spend, points at stake, three landings, guard habits
- [x] **U4** Kite fights and duels

Round 1 is complete: version 1.1.0. The review of every new moment is in `docs/FUN_REVIEW.md`.

## Upgrade round 2 (UPGRADE_SPEC.md)

- [x] **U5** Big moments: rooftops, storm wall, kite festival, camel caravan, falling bridge, stepwell
- [x] **U6** A reason to ride again: journey, daily ride with ghost, riders with abilities, new goals, "Only 60 m from the Blue Town"
- [x] **U7** Sound and polish: drums in a chase, one note in slow motion, a theme for every big moment, crowd and calls, visual review

Round 2 is complete: version 1.2.0, all checks pass, both builds are in `release/`.

## Detail round (DETAIL_SPEC.md)

- [x] **D0** Goals have names of their own, old saves stay correct
- [x] **D1** Closer camera
- [x] **D2** Riders with character and faces
- [x] **D3** Movement with weight
- [x] **D4** Funny, believable falls
- [x] **D5** Light and shadows
- [x] **D6** A living world
- [x] **D7** Sound that is not synthetic, version 1.3.0

Before pictures of 1.2.0 are taken with the same `tools/shots.sh` from commit `26f5158`.

The detail round is complete: version 1.3.0, all checks pass, both builds are in `release/`.

## Round F (after the first test of 1.3.0 on a phone)

- [x] **F1** Camera that acts: tilt, room to move, look into drops, weight, pushes, own framing for chase, duel and glide
- [x] **F2** Fifteen falls, fifteen different last poses, each with a small loop
- [x] **F3** The whole kite stays in the picture
- [ ] **F4** Smooth riding: measured and fixed here, **open until it is tested on the phone**
- [x] **F5** She and her kite stand out from the walls of the Blue Town
- [x] **F6** No rival kite behind a label
- [x] **F7** Sliding on five real CC0 sand recordings (`docs/AUDIO_SOURCES.md`)

Version 1.3.1. The review with numbers is in `docs/ROUND_F_REVIEW.md`. On the phone: five taps in the top left corner open the tuning panel, its first lines show late frames, the longest frame and its slowest system.

## Round G, version 1.3.2 (after the test of 1.3.1 on a phone)

The review with numbers is in `docs/ROUND_G_REVIEW.md`.

- [x] **G1** A head first landing no longer throws her out of the picture
- [x] **G2** A kite won just before a fall is saved when the app is closed during the fall
- [x] **G3** The new checks fail on 1.3.1 and pass now; `falls` watches 225 real falls
- [x] **G4** All 15 falls looked at before and after: she comes up out of the sand smoothly
- [ ] **G5** Late frames on the phone, normal ride 0.1 to 1.7% in 1.3.1. Causes found and removed here: letters painted in the middle of a ride (up to 5.5 MB sent in one frame) and far dunes painted behind each other. The picture costs a third less than in 1.3.1 and less than in 1.2.0. **Open until it is measured on the phone.**
- [x] **G6** The tuning panel splits a frame into scripts, engine and waiting, names the cause of late frames and has a switch for sunbeams, dust, shadows, far dunes and foreground
- [x] **G7** APK and web build 1.3.2, version code 6
