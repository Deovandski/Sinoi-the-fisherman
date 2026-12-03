class_name Achievements
extends RefCounted
## Achievements (issue #136; Deovandski, 2026-12-03). The list is
## data/achievements.json; this counts the stats behind them in the save
## (save.achievements: {"stats": {...}, "unlocked": {id: date}}) and unlocks
## each one when its stat reaches its goal. Achievements outlive a game over:
## starting again keeps them.
##
## The game calls the trackers where things happen (a catch, a sale, a trip,
## a night's sleep, a loan paid off, a bounty, a level):
##
##   Achievements.count(save, "fish_caught")        # +1 (or + n)
##   Achievements.highest(save, "level", 4)          # keeps the highest
##   Achievements.add_to_set(save, "places", "Forway")
##
## Each returns the ids it just unlocked, and also queues them in `pending`,
## which the AchievementToasts autoload shows on screen and hands to Google
## Play (PlayGames) when that's connected.

const DATA := "res://data/achievements.json"
## Stats that are sets of ids (their value is how many).
const SETS := ["species", "places", "trinkets"]

static var _config: Dictionary
## Newly unlocked ids not shown yet (AchievementToasts takes them).
static var pending: Array[String] = []


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func all() -> Array:
	return config().get("achievements", [])


static func entry(id: String) -> Dictionary:
	for a in all():
		if str(a.id) == id:
			return a
	return {}


static func new_record() -> Dictionary:
	return {"stats": {}, "unlocked": {}}


## The save's record, made if missing (older saves).
static func record(save: Dictionary) -> Dictionary:
	if typeof(save.get("achievements")) != TYPE_DICTIONARY:
		save.achievements = new_record()
	var r: Dictionary = save.achievements
	if typeof(r.get("stats")) != TYPE_DICTIONARY:
		r.stats = {}
	if typeof(r.get("unlocked")) != TYPE_DICTIONARY:
		r.unlocked = {}
	return r


# --- Trackers ------------------------------------------------------------------------

## Adds `n` to a count.
static func count(save: Dictionary, stat: String, n := 1) -> Array[String]:
	var s: Dictionary = record(save).stats
	s[stat] = int(s.get(stat, 0)) + n
	return _check(save)


## Keeps the highest value seen.
static func highest(save: Dictionary, stat: String, value: int) -> Array[String]:
	var s: Dictionary = record(save).stats
	if value > int(s.get(stat, 0)):
		s[stat] = value
	return _check(save)


## Adds an id to a set (the kinds of fish caught, the places visited).
static func add_to_set(save: Dictionary, stat: String, id: String) -> Array[String]:
	var s: Dictionary = record(save).stats
	if typeof(s.get(stat)) != TYPE_ARRAY:
		s[stat] = []
	if not (s[stat] as Array).has(id):
		(s[stat] as Array).append(id)
	return _check(save)


## A catch (trip screen): the counts, the kind of fish, and the purse.
static func caught(save: Dictionary, fish: Dictionary, night: bool) -> Array[String]:
	var out: Array[String] = []
	out.append_array(count(save, "fish_caught"))
	if night:
		out.append_array(count(save, "night_caught"))
	if fish.has("hash_of"):
		out.append_array(count(save, "hash_caught"))
	out.append_array(add_to_set(save, "species", str(fish.get("id", ""))))
	return out


## The purse, after anything that pays (a sale, a bounty, a loan).
static func purse(save: Dictionary) -> Array[String]:
	return highest(save, "pearls_held", int(save.get("pearls", 0)))


# --- Reading ---------------------------------------------------------------------------

static func is_unlocked(save: Dictionary, id: String) -> bool:
	return record(save).unlocked.has(id)


static func unlocked_count(save: Dictionary) -> int:
	return record(save).unlocked.size()


## The goal as a number ("all" is every fish, or every place Sinoi can go).
static func goal(a: Dictionary) -> int:
	var g: Variant = a.get("goal", 1)
	if str(g) == "all":
		match str(a.get("stat", "")):
			"species":
				return FishCatalog.entries().size()
			"places":
				return Travel.places().filter(func(p): return not Travel.off_limits(str(p.id))).size()
			"trinkets":
				return Roundies.trinkets().size()
	return int(g)


## How far along: the stat's value now (capped at the goal).
static func progress(save: Dictionary, a: Dictionary) -> int:
	var stats: Dictionary = record(save).stats
	var stat := str(a.get("stat", ""))
	var value := 0
	if a.has("fish"):
		value = 1 if (stats.get("species", []) as Array).has(str(a.fish)) else 0
	elif SETS.has(stat):
		value = (stats.get(stat, []) as Array).size()
	else:
		value = int(stats.get(stat, 0))
	return mini(value, goal(a))


## Google Play counts achievements with a goal over 1 step by step.
static func incremental(a: Dictionary) -> bool:
	return goal(a) > 1


## Unlocks what has reached its goal; returns (and queues) the new ones.
static func _check(save: Dictionary) -> Array[String]:
	var r := record(save)
	var fresh: Array[String] = []
	for a in all():
		var id := str(a.id)
		if r.unlocked.has(id):
			continue
		if progress(save, a) >= goal(a):
			r.unlocked[id] = Time.get_date_string_from_system()
			fresh.append(id)
			pending.append(id)
	return fresh
