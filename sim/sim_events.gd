class_name SimEvents
extends RefCounted
## A small reusable queue. The simulation writes, the picture and sound read.

enum Type {
	JUMP, LAUNCH, LAND, LAND_CLEAN, LAND_PERFECT, FLIP, ROPE_ON, ROPE_OFF,
	WALL_ON, WALL_OFF, AWNING, WATER_ON, WATER_OFF, RAVINE, FLOWER, POT,
	ROCK_BREAK, CRASH, GLIDE_ON, GLIDE_OFF, BELL, CHASE_ON, CHASE_OFF,
	RIBBON, BANK, KITE_FULL, RECOVER, PUSH_OFF,
	LAND_SLOPPY, NEAR_MISS, PUMP, SPEND, ROOF_ON, BEAM, CART, CART_BREAK, CRUMBLE_CRACK, CRUMBLE,
	CUT, SNAP, HUNT, DUEL_ON, DUEL_STRIKE, DUEL_CUT, DUEL_WON, DUEL_LOST,
	LASSO_SPIN, LASSO_THROW, LASSO_HIT, LASSO_MISS, SHORTCUT, SHORTCUT_PASSED, SECOND_RIDER,
	MOMENT_ON, MOMENT_DONE, CAMEL, STORM_BACK, PLANKS, BONK, CALL,
	BEAT, AIR_JUMP, PLACE,
}

const CAPACITY: int = 128

var count: int = 0
var types: PackedInt32Array = PackedInt32Array()
var values: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	types.resize(CAPACITY)
	values.resize(CAPACITY)


func add(type: Type, value: float = 0.0) -> void:
	if count < CAPACITY:
		types[count] = type
		values[count] = value
		count += 1


func clear() -> void:
	count = 0
