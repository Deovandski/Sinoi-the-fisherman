class_name FightLayouts
extends RefCounted
## The fight-box layouts to compare (data/fight_layouts.json): the decided
## two boxes, or one box where the touch counts a little above the finger
## (an offset cursor) and the fight runs a little slower.
## The picked layout lasts while the game is open (both test screens share
## it); it isn't saved.

const PATH := "res://data/fight_layouts.json"

static var _data := {}
static var _current := ""


static func entries() -> Array:
	_load()
	return _data.get("layouts", [])


static func current() -> Dictionary:
	_load()
	var id := _current if _current != "" else str(_data.get("default", ""))
	for e in entries():
		if e.id == id:
			return e
	return entries()[0] if not entries().is_empty() else {"id": "two_boxes", "boxes": 2, "gap": 0, "speed": 1.0}


static func current_index() -> int:
	var id: String = current().get("id", "")
	for i in entries().size():
		if entries()[i].id == id:
			return i
	return 0


static func select(index: int) -> void:
	if index >= 0 and index < entries().size():
		_current = entries()[index].id


static func _load() -> void:
	if not _data.is_empty():
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		push_error("FightLayouts: can't open %s" % PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("layouts"):
		_data = parsed
	else:
		push_error("FightLayouts: %s has no 'layouts' list" % PATH)
