class_name SpotCatalog
extends RefCounted
## Reads data/spots.json: the fishing spots (backgrounds) and the boats.

const PATH := "res://data/spots.json"

static var _data := {}


static func _load() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {"spots": [], "boats": []}
	return _data


static func spots() -> Array:
	return _load().get("spots", [])


static func boats() -> Array:
	return _load().get("boats", [])


static func spot(id: String) -> Dictionary:
	for s in spots():
		if s.id == id:
			return s
	return spots()[0] if not spots().is_empty() else {}


static func boat(id: String) -> Dictionary:
	for b in boats():
		if b.id == id:
			return b
	return {}


## The spot a fish region is shown at in the test screens (the default if none).
static func for_region(region: String) -> String:
	for s in spots():
		if region in s.get("regions", []):
			return str(s.id)
	return str(_load().get("default", "sanbi_docks"))


## The spot after `id`, wrapping (tapping the view in the test screens).
static func next_after(id: String) -> String:
	var list := spots()
	for i in list.size():
		if list[i].id == id:
			return str(list[(i + 1) % list.size()].id)
	return str(list[0].id) if not list.is_empty() else ""
