# Fun review, round 1

Every new moment was saved as a strip of 8 frames with `bash tools/shots.sh`, opened and asked three questions:

1. What is the player deciding here?
2. What could go wrong?
3. Would someone show this to a friend?

The strips are replays of button presses in the real game (`strip_*.png` in `shots/`).

## U1 Feel

| Moment, strip | Deciding | What could go wrong | Show a friend? |
| :- | :- | :- | :- |
| Dune launch, `strip_launch` | Let the crest throw her onto the rope, or tap for more height and a flip | Too much flip for the air there is; too long and the rope passes below | Yes: the ground drops away and the festival rope waits underneath |
| Perfect landing on a downhill, `strip_perfect` | When to let go, so that the board meets the slope | A little late is only clean, much later is sloppy. A flat landing costs speed | Yes: short freeze, dust ring, bell and "Perfect! +160" |
| Close call, `strip_near` | Go over the pot with a hand's width, or play safe and jump early | The pot costs two ribbons, without them the ride | Yes: slow motion while the board brushes the pot |

## U2 Always something ahead

| Moment, strip | Deciding | What could go wrong | Show a friend? |
| :- | :- | :- | :- |
| Split route over the roofs, `strip_route` | Up on the houses with the rival between them, or safely below on the sand | The gap is long, and the string between the roofs takes the ribbons unless she flips | Yes: riding over the rooftops of a village |
| Split route over ropes, `strip_ropes` | Stay high for flowers and points, or drop down | She misses the second rope and the chain runs out | Yes, mostly for the flow from rope to rope |
| Low gate, `strip_beam` | Hold back the finger. Flowers right behind it tempt her to jump early | Jumping into the beam ends the ride | The laugh is in the fall: "Some gates are lower than they look" |
| Hay cart, `strip_cart` | Jump over it, or land on the hay and bounce much higher | Too short and she hits the wood | Yes: hay flies and she sails over the next rope |
| Rock pair, `strip_pair` | One big jump over both with a flip in it, or a short one that ends between them | A short jump lands on the second rock | Yes: a flip high above both rocks |
| Crumbling ground, `strip_crumble` | Jump off early, or ride on and risk it for a better take-off | Stay too long and the slabs drop from under her | Yes: the ground falls away as she leaves it |

## U3 Real risk, real reward

| Moment, strip | Deciding | What could go wrong | Show a friend? |
| :- | :- | :- | :- |
| Breaking a rock, `strip_break` | Save the ribbons, or pay two and keep the line | With fewer than two the same rock ends the ride | Yes: bits fly and the tail of the kite gets shorter |
| Sloppy landing, `strip_sloppy` | One more turn, or bank the points now | The points of this jump, every ribbon and a lot of speed are gone, but she stays on the board | A groan more than a cheer, and that is right |
| Lasso, `strip_lasso` | Hold the jump until the noose flies, or find a rope or roof | Jump too early and she is on the sand when it arrives, and it drags her back | Yes: the noose sails past, "Missed!" |
| Short cut, `strip_shortcut` | Over the camel with a jump, or up on the rope | He rides slower than she does, so waiting is no answer | Yes: the camel ducks under her board |
| Second rider, `strip_second` | Flip for speed with two camels behind her, or stay safe and slow | A bad landing in front of them ends the ride. The strip shows exactly that | Yes: two camels over the crest |

## U4 Kite fights

| Moment, strip | Deciding | What could go wrong | Show a friend? |
| :- | :- | :- | :- |
| Cutting a kite, `strip_cut` | Flip through the string, or stay on the ground | Not upside down at the right moment, and her ribbons are cut instead | Yes, the best moment of the game: "Kai po che!" |
| Losing ribbons to a string, `strip_snap` | She jumped the gap between two roofs and skipped the flip | Three ribbons gone, but the ride goes on | Yes, as in "look what he did to me" |
| Swaying kite, `strip_sway` | Jump now, or wait for the string to swing lower | The string moves away and the flip hits nothing | Yes |
| Hunter, `strip_hunter` | Meet him with a flip or stay low while he dives | He comes to her, so a jump without a flip is punished | Yes: the black kite with the eyes |
| Duel begins and first cut, `strip_duel_start` | Wait for the string to turn red and drop, then flip | A flip too early meets nothing and time runs | Yes |
| Duel won, `strip_duel` | The last cut with little time: a pot stands right in the way | The pot under the string, or 25 seconds gone | Yes: his large tiger kite is hers now |
| Duel lost, `strip_duel_lost` | Watch his string, or watch the ground | The strip shows it: she misses the pot in her way, falls, and the duel is over with the ride. If only the 25 seconds run out, she rides on without the prize | Yes: he is lifted away by his own kite with "Ha ha! Maybe next time" |

## What the strips changed

| Strip | Problem | What was done |
| :- | :- | :- |
| `strip_sway` | "Kai po che!" for a kite nobody could see | Cut kites gave no place back for later rivals. Fixed, and the strips now check it |
| `strip_near`, `strip_perfect` | Big words lay on top of each other and on Mira | One line with the points, always ahead of her |
| `strip_perfect` | The dust ring was missing | It could not be filled as one shape, drawn as arcs now |
| `strip_cut` | The hint covered the string it talks about | The hint sits on the sand |
| `strip_cut`, `strip_route` | Towers hung in front of the dune | They stand behind the sand |
| `strip_lasso` | The noose came from outside the picture | He throws only when he can be seen |
| `strip_second` | The guard and his friend were never visible | His face and the distance wait at the edge, and the news skips the queue |
| `strip_shortcut` | A rival's string and the guard asked two questions at once | The short cut needs an empty stretch |
| `workshop` | Nine kites did not fit, and prizes looked like dead buttons | Five columns or three small rows. Prizes say "Win it in a duel" |

Nothing is left open.
