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
	return float(data().get("easier", {}).get(FightCatalog.base(id), 0.0))


## How many times faster than usual a stick's cursor crosses the box in `id`.
static func cursor_speed(id: String) -> float:
	return float(data().get("cursor_speed", {}).get(FightCatalog.base(id), 1.0))


## Whether `id`'s sticks play with no button held.
static func no_hold(id: String) -> bool:
	return (data().get("no_hold", []) as Array).has(FightCatalog.base(id))


## Whether the mouse helper stays out of `id` (#600).
## No flashing ring on a fixed-spot game's spot for a mouse player (#676).
static func no_mouse_ring(id: String) -> bool:
	return (data().get("no_mouse_ring", []) as Array).has(FightCatalog.base(id))


static func no_helper(id: String) -> bool:
	return (data().get("no_helper", []) as Array).has(FightCatalog.base(id))


## Whether aim assist works in `id` (its kind is listed).
static func assists(id: String) -> bool:
	return (data().get("aim_assist", {}).get("kinds", []) as Array).has(FightCatalog.kind(id))


## The cursor at `at` (pad space) nudged towards where the game wants finger
## `order` of `count`, when it's within reach. It coaches, it doesn't play
## (#612; Deovandski: "The idea is to not replace user input, but to coach
## the user towards it"): only while the stick is pushed (`move`), as strong
## as the push, and more when the push is already heading for the target.
## A resting stick gets no help at all.
static func assist(mode: FightMode, at: Vector2, order: int, count: int, side: float, delta: float, move := Vector2.ZERO) -> Vector2:
	if mode == null or not assists(mode.id):
		return at
	var aim := mode.finger_aim(at, order, count)
	if not aim.has("to"):
		return at
	var to: Vector2 = aim.to
	var set: Dictionary = data().get("aim_assist", {})
	if at.distance_to(to) > float(set.get("reach", 0.3)) * side or at.distance_to(to) < 0.5:
		return at
	var push := clampf(move.length(), 0.0, 1.0)
	if push < 0.15:
		return at
	var heading := move.normalized().dot((to - at).normalized())   # -1 away .. 1 straight at it
	var pull := float(set.get("pull", 0.35)) * push * (0.4 + 0.6 * maxf(heading, 0.0))
	return at.move_toward(to, pull * side * delta)
