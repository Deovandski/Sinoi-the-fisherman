class_name FightCatalog
extends RefCounted
## Reads data/fight_modes.json: the fight box's settings and the modes,
## and builds mode objects by id.

const PATH := "res://data/fight_modes.json"

static var _entries: Array = []
static var _fish: Array = []
static var _box := {}


## The fish games: every mode but a land game's own engine ("land_only",
## like Grill the Fish's spit, #602), which no fish plays, and the new fishing
## fight ("dev"), which is only in Dev Mode yet.
static func entries() -> Array:
	if _fish.is_empty():
		_fish = all_entries().filter(func(e): return not e.get("land_only", false) and not e.get("dev", false))
	return _fish


## Every mode, the land games' own engines too.
static func all_entries() -> Array:
	if _entries.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		if file == null:
			push_error("FightCatalog: can't open %s" % PATH)
			return []
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("modes"):
			_entries = parsed.modes
			_box = parsed.get("box", {})
		else:
			push_error("FightCatalog: %s has no 'modes' list" % PATH)
	return _entries


## The fight box's gap (pixels between the finger and the point it plays),
## the most any mode uses: the finger band under the box is this tall.
static func box_gap() -> float:
	entries()
	return maxf(float(_box.get("gap", 0)), 0.0)


## How fast every fight runs (1.0 = normal; 0.8 gives 20% leeway).
static func speed() -> float:
	entries()
	return clampf(float(_box.get("speed", 1.0)), 0.25, 1.0)


## How the fight box looks in `season` (issue #173): the "box" > "seasons"
## numbers for the season shader; {} for "" or an unknown season.
static func season_look(season: String) -> Dictionary:
	entries()
	var look: Variant = _box.get("seasons", {}).get(season, {})
	return look if typeof(look) == TYPE_DICTIONARY else {}


## The gap for one mode: its own "gap" if it has one, else the box's.
static func gap(id: String) -> float:
	var e := entry(id)
	return clampf(float(e.get("gap", box_gap())), 0.0, box_gap()) if not e.is_empty() else box_gap()


## The kind of touch mode `id` is (issue #333, white paper chapter 14):
## "follow", "slide", "tap", "timing", "swipe" or "shake" ("" if unknown).
## The fish game a land copy was made from (its "copy_of", #733), else `id`
## itself: settings kept per game (pad_play.json, access.json,
## hold_to_play.json) follow the original, so a copy plays the same.
static func base(id: String) -> String:
	var of := str(entry(id).get("copy_of", ""))
	return of if of != "" else id


## Whether `id` is a land game's own engine (#602, #733): no fish plays it.
static func land_only(id: String) -> bool:
	return bool(entry(id).get("land_only", false))


## The box's colour behind a land engine (its "ground", #733), or clear for
## a fish game (the box's water).
static func ground(id: String) -> Color:
	var g := str(entry(id).get("ground", ""))
	return Color(g) if g != "" else Color(0, 0, 0, 0)


## The pale screen colour a land engine's ground gives an LCD look
## ("ground_lcd", #733), or clear.
static func ground_lcd(id: String) -> Color:
	var g := str(entry(id).get("ground_lcd", ""))
	return Color(g) if g != "" else Color(0, 0, 0, 0)


static func kind(id: String) -> String:
	return str(entry(id).get("kind", ""))


const KINDS := ["follow", "slide", "tap", "timing", "swipe", "shake"]


static func entry(id: String) -> Dictionary:
	for e in all_entries():
		if e.id == id:
			return e
	return {}


## Builds and sets up the mode `id` for a pad of `side` pixels at
## `difficulty` (0 easiest .. 1 hardest). `overrides` replace tuning values
## (tests use it to fix the random seed).
static func create(id: String, side: float, overrides := {}, difficulty := 0.5) -> FightMode:
	var e := entry(id)
	if e.is_empty():
		push_error("FightCatalog: unknown mode '%s'" % id)
		return null
	var mode: FightMode = load(e.script).new()
	var tuning: Dictionary = e.get("tuning", {}).duplicate()
	tuning.merge(overrides, true)
	mode.setup(id, tuning, side, difficulty)
	return mode
