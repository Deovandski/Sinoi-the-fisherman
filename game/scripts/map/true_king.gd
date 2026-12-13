class_name TrueKing
extends RefCounted
## The True Sanbi King's encounter (issue #690; Deovandski: "True Sanbi King
## will never 'fight' Sinoi. If the user catches 100 Sanbi fish, and filled
## his journal with all species, then let's have a special encounter"). Once
## both are true, his next bite on the Sanbi ocean is the King instead: a
## story scene, a sure Sanbi at the best quality, and the True King's
## blessing, every Sanbi landed after it one quality better.
##
## Kept in the save's `true_king` ({"met_day", "met_at"}), outside `play`, so
## a game over keeps it, like the styles. Data: game/data/true_king.json.
##
##   if TrueKing.due(save, trip): ...   # at the bite
##   TrueKing.meet(save)                # after the scene
##   TrueKing.blessed(save, fish)       # the blessing's quality step for this fish

const DATA := "res://data/true_king.json"

static var _config: Dictionary = {}


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func lines() -> Array:
	return config().get("lines", [])


## Sanbi caught in all, from the journal (its totals outlast the catch log).
static func sanbi_caught(save: Dictionary) -> int:
	var journal: Dictionary = save.get("journal", {})
	var n := 0
	for id in config().get("sanbi", []):
		n += int((journal.get(str(id), {}) as Dictionary).get("caught", 0))
	return n


## The species: every fish but the Hash variants (Deovandski: "Hash and
## legendary are variants of the fish. Just like the Shiny variant").
static func species() -> Array:
	return FishCatalog.entries().filter(func(f): return not f.has("hash_of"))


## The species still missing from his journal.
static func missing(save: Dictionary) -> Array:
	var journal: Dictionary = save.get("journal", {})
	return species().filter(func(f): return int((journal.get(str(f.id), {}) as Dictionary).get("caught", 0)) <= 0)


static func met(save: Dictionary) -> bool:
	return int((save.get("true_king", {}) as Dictionary).get("met_day", 0)) > 0


## Both conditions true and not met yet.
static func ready(save: Dictionary) -> bool:
	return not met(save) and sanbi_caught(save) >= int(config().get("sanbi_needed", 100)) and missing(save).is_empty()


## The King waits for this bite: ready, and fishing the Sanbi ocean.
static func due(save: Dictionary, trip: Dictionary) -> bool:
	return ready(save) and str(trip.get("place", "")) == str(config().get("place", "Sanbi")) \
			and str(trip.get("kind", "")) == str(config().get("kind", "ocean"))


## Remembers the meeting (the game day and the time), once.
static func meet(save: Dictionary) -> void:
	if met(save):
		return
	save["true_king"] = {"met_day": maxi(int(save.get("play", {}).get("day", 1)), 1), "met_at": Time.get_datetime_string_from_system(true)}
	Achievements.count(save, "true_king")


## The blessing's quality step for `fish` (a fish entry or id): 1 for a Sanbi
## once he's met the King, else 0. Never Dock Sanbi.
static func blessed(save: Dictionary, fish: Variant) -> int:
	if not met(save):
		return 0
	var id := str(fish.get("id", "")) if fish is Dictionary else str(fish)
	return int(config().get("quality_step", 1)) if (config().get("sanbi", []) as Array).has(id) else 0


## The gift: the Sanbi that bites at once, the deal's "dumb young one".
static func gift() -> Dictionary:
	return FishCatalog.entry(str(config().get("gift", "sanbi")))
