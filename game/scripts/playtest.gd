class_name Playtest
extends RefCounted
## Where the test screens keep their results in the save
## (playtest.<kind>, docs/SAVE_FORMAT.md). `kind` is "fight_modes"
## (fight-box test) or "fish" (fish test).


## The saved results of `kind` (a copy; empty if none yet).
static func results(kind: String) -> Dictionary:
	var saved: Variant = _playtest().get(kind, {})
	return saved.duplicate(true) if typeof(saved) == TYPE_DICTIONARY else {}


## Replaces the results of `kind` and saves.
static func store(kind: String, values: Dictionary) -> void:
	_playtest()[kind] = values
	_save().save_local()


static func _playtest() -> Dictionary:
	var data: Dictionary = _save().data
	if typeof(data.get("playtest")) != TYPE_DICTIONARY:
		data["playtest"] = {}
	return data.playtest


static func _save() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("SaveManager")
