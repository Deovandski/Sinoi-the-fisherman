class_name PadPlay
extends RefCounted
## How a controller plays the mini-games a stick alone plays badly (issue #590;
## data/pad_play.json): aim assist in the Follow and Slide games, a point
## easier where it says, and sticks with no button to hold. FightStage asks
## it; no game's own script does.
##
##   cursor = PadPlay.assist(mode, cursor, order, count, side, delta)

const PATH := "res://data/pad_play.json"
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## How much easier `id` plays on a controller (0.1 is a point).
static func easier(id: String) -> float:
	return float(data().get("easier", {}).get(id, 0.0))


## Whether `id`'s sticks play with no button held.
static func no_hold(id: String) -> bool:
	return (data().get("no_hold", []) as Array).has(id)


## Whether the mouse helper stays out of `id` (#600).
static func no_helper(id: String) -> bool:
	return (data().get("no_helper", []) as Array).has(id)


## Whether aim assist works in `id` (its kind is listed).
static func assists(id: String) -> bool:
	return (data().get("aim_assist", {}).get("kinds", []) as Array).has(FightCatalog.kind(id))


## The cursor at `at` (pad space) drawn towards where the game wants finger
## `order` of `count`, when it's within reach: a gentle pull, so the stick
## still steers and a far cursor isn't snatched.
static func assist(mode: FightMode, at: Vector2, order: int, count: int, side: float, delta: float) -> Vector2:
	if mode == null or not assists(mode.id):
		return at
	var aim := mode.finger_aim(at, order, count)
	if not aim.has("to"):
		return at
	var to: Vector2 = aim.to
	var set: Dictionary = data().get("aim_assist", {})
	if at.distance_to(to) > float(set.get("reach", 0.3)) * side:
		return at
	return at.move_toward(to, float(set.get("pull", 1.4)) * side * delta)
