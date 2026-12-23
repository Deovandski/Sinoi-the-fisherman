class_name PrayerBeats
extends RefCounted
## The Safe Fishing Prayer's beats (issue #1063), from data/prayer_beats.json:
## three rhythms, each with its bars and the groove under them.
##
##   var beat := PrayerBeats.pick("tide", rng)   # "any" draws one
##   PrayerBeats.hits("L...R...B.......")        # [[0.0, "L"], [1.0, "R"], [2.0, "B"]]

const PATH := "res://data/prayer_beats.json"
const STEPS_A_BEAT := 4.0

static var _beats: Array = []


static func all() -> Array:
	if _beats.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("PrayerBeats: can't read %s" % PATH)
			return []
		_beats = parsed.get("beats", [])
	return _beats


static func ids() -> Array[String]:
	var out: Array[String] = []
	for b in all():
		out.append(str(b.id))
	return out


## The beat called `id`, or one drawn with `rng` for "any".
static func pick(id: String, rng: RandomNumberGenerator) -> Dictionary:
	for b in all():
		if str(b.id) == id:
			return b
	return all()[rng.randi_range(0, all().size() - 1)] if not all().is_empty() else {}


## A bar's hits: [beats from its start, "L", "R" or "B"].
static func hits(bar: String) -> Array:
	var out := []
	for i in bar.length():
		if bar[i] != ".":
			out.append([i / STEPS_A_BEAT, bar[i]])
	return out
