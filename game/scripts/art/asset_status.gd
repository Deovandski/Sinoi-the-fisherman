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
## The illustrator's file in assets/illustrations/ makes an "ai" asset
## "wip" by itself (issue #433): her merged PR lights Illustrator WIP, and Deo
## marks it "done" here when he approves it.
static func state(key: String) -> String:
	var s := str(all().get(key, "ai"))
	if not STATES.has(s):
		s = "ai"
	if s == "ai" and Art.has_illustration(key):
		return "wip"
	return s


static func has(key: String) -> bool:
	return all().has(key)


## A picker's light for `key` (issue #838; Deovandski: "add a yellow light on
## all these backgrounds. They will become green when the illustrator
## finishes overriding them"): yellow while it's a placeholder or her work in
## progress, green once Deo marks her final version "done". The same LED as
## the mini-games' lights (GameStatus).
static func light(key: String) -> Texture2D:
	return GameStatus.icon("ready" if state(key) == "done" else "testing")


## The asset_status key of a spots.json background ("spots/sanbi_docks/bg_sanbi_docks").
static func spot_key(spot: Dictionary) -> String:
	return str(spot.get("art", "")).trim_prefix("res://assets/placeholder/")


## How many assets are in each state, for `keys` (all listed ones if empty).
static func counts(keys: Array = []) -> Dictionary:
	var out := {"ai": 0, "wip": 0, "done": 0}
	var list: Array = keys if not keys.is_empty() else all().keys()
	for k in list:
		out[state(str(k))] += 1
	return out
