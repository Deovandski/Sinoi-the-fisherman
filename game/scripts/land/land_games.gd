class_name LandGames
extends RefCounted
## Land games (issue #257): what Sinoi plays himself, off the line, as
## opposed to the fish games of the fight box (FightCatalog). Each land game
## in data/land_games.json runs on a fish game's code, its "engine", with its
## own name, hint and tuning, so the two kinds are tuned apart.
##
##   var mode := LandGames.create("run_for_it", stage.pad_side())
##   var rules := LandGames.rules("run_for_it")   # {start, time, difficulty}

const PATH := "res://data/land_games.json"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("LandGames: can't read %s" % PATH)
			return {}
		_data = parsed
	return _data


static func entries() -> Array:
	return data().get("games", [])


static func entry(id: String) -> Dictionary:
	for e in entries():
		if str(e.id) == id:
			return e
	return {}


## How the game `id` is played: the shared rules with its own on top.
static func rules(id := "") -> Dictionary:
	var r: Dictionary = (data().get("rules", {}) as Dictionary).duplicate()
	var e := entry(id)
	for key in ["start", "time", "difficulty"]:
		if e.has(key):
			r[key] = e[key]
	return {
		"start": clampf(float(r.get("start", 0.35)), 0.05, 0.95),
		"time": maxf(float(r.get("time", 20.0)), 1.0),
		"difficulty": clampf(float(r.get("difficulty", 0.3)), 0.0, 1.0),
	}


## Builds the land game `id` on its engine, for a pad of `side` pixels.
## `difficulty` < 0 uses the game's rules.
static func create(id: String, side: float, overrides := {}, difficulty := -1.0) -> FightMode:
	var e := entry(id)
	if e.is_empty():
		push_error("LandGames: unknown land game '%s'" % id)
		return null
	var tuning: Dictionary = (e.get("tuning", {}) as Dictionary).duplicate()
	tuning.merge(overrides, true)
	if difficulty < 0.0:
		difficulty = float(rules(id).difficulty)
	return FightCatalog.create(str(e.engine), side, tuning, difficulty)
