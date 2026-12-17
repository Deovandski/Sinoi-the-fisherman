class_name HoldToPlay
extends RefCounted
## Hold to play (issue #541; white paper chapter 15): an accessibility
## setting, like Dave the Diver's "Automate button tapping". In the games
## listed in game/data/hold_to_play.json, a finger held down anywhere plays
## the tiring part of the game:
##
## - "rub": the held finger rubs back and forth by itself (a good, steady
##   rub), and on a phone it stands in for shaking.
## - "follow": the held finger glides towards where the game wants it; the
##   player can still steer.
##
## FightStage applies it to the fingers it hands the game, so no game's own
## script changes. The setting lives with the controls (PadInput.hold_to_play,
## user://controls.json), so it needs no save version.
##
##   var kind := HoldToPlay.kind_for(mode.id)   # "", "rub" or "follow"

const PATH := "res://data/hold_to_play.json"
const RUB_HZ := 2.5       # back and forth, a second
const RUB_REACH := 0.15   # of the box's width, each way

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {"games": {}}
	return _data


## True when the player has Hold to play on.
static func on() -> bool:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return false
	var pad := (loop as SceneTree).root.get_node_or_null("/root/PadInput")
	return pad != null and bool(pad.hold_to_play)


## What Hold to play does in game `id` ("" when it doesn't apply).
static func kind(id: String) -> String:
	return str(data().get("games", {}).get(FightCatalog.base(id), ""))   # a land copy follows its original (#733)


## What it does right now: the game's kind, if the setting is on.
static func kind_for(id: String) -> String:
	return kind(id) if on() else ""


## How fast a following finger glides, in box widths a second.
static func pull() -> float:
	return float(data().get("pull", 0.9))


## A rubbing finger at `time`, around the held point `at`, in a box `side` wide.
static func rub(at: Vector2, time: float, side: float) -> Vector2:
	return at + Vector2(sin(time * TAU * RUB_HZ) * side * RUB_REACH, 0.0)
