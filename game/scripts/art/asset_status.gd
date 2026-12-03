class_name AssetStatus
extends RefCounted
## Where each asset stands (issue #75): AI placeholder, the illustrator's
## work in progress, or done. Read from data/asset_status.json; shown by
## StatusLights in Debug › Assets and Debug › Sounds.
##
##   AssetStatus.state("characters/sinoi")   # "ai", "wip" or "done"

const PATH := "res://data/asset_status.json"
const STATES := ["ai", "wip", "done"]

static var _data := {}


static func all() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed.get("assets", {}) if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## The state of `key` ("ai" if it isn't listed: everything starts as AI).
static func state(key: String) -> String:
	var s := str(all().get(key, "ai"))
	return s if STATES.has(s) else "ai"


static func has(key: String) -> bool:
	return all().has(key)


## How many assets are in each state, for `keys` (all listed ones if empty).
static func counts(keys: Array = []) -> Dictionary:
	var out := {"ai": 0, "wip": 0, "done": 0}
	var list: Array = keys if not keys.is_empty() else all().keys()
	for k in list:
		out[state(str(k))] += 1
	return out
