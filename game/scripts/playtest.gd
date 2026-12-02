class_name Playtest
extends RefCounted
## Where the test screens keep their results in the save: per fight-box layout
## (data/fight_layouts.json), so two boxes and one box can be compared
## (playtest.layouts.<layout id>.<kind>, save format v8, docs/SAVE_FORMAT.md).
## `kind` is "fight_modes" (fight-box test) or "fish" (fish test).


## The saved results of `kind` for one layout (a copy; empty if none yet).
static func results(kind: String, layout_id: String) -> Dictionary:
	var layouts: Variant = _playtest().get("layouts", {})
	if typeof(layouts) != TYPE_DICTIONARY or typeof(layouts.get(layout_id)) != TYPE_DICTIONARY:
		return {}
	var saved: Variant = layouts[layout_id].get(kind, {})
	return saved.duplicate(true) if typeof(saved) == TYPE_DICTIONARY else {}


## Replaces the results of `kind` for one layout and saves.
static func store(kind: String, layout_id: String, values: Dictionary) -> void:
	var playtest := _playtest()
	if typeof(playtest.get("layouts")) != TYPE_DICTIONARY:
		playtest["layouts"] = {}
	if typeof(playtest.layouts.get(layout_id)) != TYPE_DICTIONARY:
		playtest.layouts[layout_id] = {}
	playtest.layouts[layout_id][kind] = values
	_save().save_local()


## Every layout with results of `kind`, in the order of data/fight_layouts.json:
## [[layout entry, results], ...].
static func by_layout(kind: String) -> Array:
	var out := []
	for layout in FightLayouts.entries():
		var saved := results(kind, str(layout.id))
		if not saved.is_empty():
			out.append([layout, saved])
	return out


static func _playtest() -> Dictionary:
	var data: Dictionary = _save().data
	if typeof(data.get("playtest")) != TYPE_DICTIONARY:
		data["playtest"] = {}
	return data.playtest


static func _save() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("SaveManager")
