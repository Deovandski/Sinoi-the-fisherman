class_name Winga
extends RefCounted
## Winga mail takes time (issue #680). The days between every two places are
## the World Lore's, the same in every game (issue #1148;
## data/winga_days.json, written by tools/winga_days.py): two road circles a
## day (Deovandski: "it would take half as many circles/days for a winga to
## travel the distance"), over places Sinoi won't go too. Every letter in the
## game goes through here: a plea flies to the loan shark's home and back,
## taking out stored balls flies to Forway and back ("Forway is always back to
## Forway for 'crosscheck'"), Forway's notices fly to where Sinoi is, and his
## gifts fly home.
##
##   Winga.days("Forway", "Sanbi")        # one way, in days (0 in the same place)
##   Winga.round_trip("Forway", "Sanbi")  # there and back, at least a day

const PATH := "res://data/winga_days.json"
const UNKNOWN := 20   # a place the lore's map doesn't have: a long flight

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## Days a Winga takes one way (0 in the same place).
static func days(from: String, to: String) -> int:
	if from == to:
		return int(_rule("same_town_days", 0))
	var places: Array = config().get("places", [])
	var a := places.find(from)
	var b := places.find(to)
	return int(config().days[a][b]) if a >= 0 and b >= 0 else UNKNOWN


## Days for a letter there and an answer back; in the same place, the next day.
static func round_trip(from: String, to: String) -> int:
	return int(_rule("same_town_answer_days", 1)) if from == to else 2 * days(from, to)


static func _rule(id: String, fallback: int) -> Variant:
	return config().get("rule", {}).get(id, fallback)
