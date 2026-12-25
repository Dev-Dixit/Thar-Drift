class_name Journey
extends RefCounted
## The way from Mira's home to the golden kite: eight places, a number of
## metres apart. A ride may begin at every place she has reached.

const PATH: String = "res://content/places.json"
## This many metres before a place the golden kite can be seen.
const SEEN_FROM: float = 260.0

var places: Array = []


func _init() -> void:
	places = Content.read(PATH)["places"]


func count() -> int:
	return places.size()


func title(place: int) -> String:
	return places[clampi(place, 0, places.size() - 1)]["name"]


## Metres from home.
func metres(place: int) -> float:
	return float(places[clampi(place, 0, places.size() - 1)]["at"])


## The place she is at or has passed, this many metres from home.
func place_at(from_home: float) -> int:
	var found: int = 0
	for i: int in places.size():
		if from_home >= metres(i):
			found = i
	return found


## Metres from one place to the next one, or -1 at the end of the way.
func leg(place: int) -> float:
	return metres(place + 1) - metres(place) if place < places.size() - 1 else -1.0
