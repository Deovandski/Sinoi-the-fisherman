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
##
## In a game with Dev Mode unlocked (DevMode.on, issue #731) nothing is
## earned: the trackers count into play.dev_stats, a scratch copy that the
## quests read, and nothing unlocks.

const DATA := "res://data/achievements.json"
## Stats that are sets of ids (their value is how many). Issue #513 added
## the weathers and seasons a fish was caught in, the fish games that landed
## one, the treasures reeled in, the recipes made, the land games won, the
## sapphire pieces owned (rod, reel, net) and the camps owned.
const SETS := ["species", "places", "trinkets", "weathers", "seasons", "modes_won", "treasures", "recipes", "land_games", "sapphire_gear", "camps", "cleaned", "craft_games"]
## The pieces of Fully Rigged's set.
const SAPPHIRE := ["rod", "reel", "net"]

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


## The Achievements screen's tabs (issue #678): [{"id", "name", "icon"}...].
static func groups() -> Array:
	return config().get("groups", [])


## The achievements in a group, in the list's order.
static func in_group(group: String) -> Array:
	return all().filter(func(a): return str(a.get("group", "")) == group)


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

## The stats the trackers count into and progress() reads: the record's, or
## in Dev Mode its scratch copy (issue #731).
static func stats(save: Dictionary) -> Dictionary:
	if not DevMode.on(save):
		return record(save).stats
	if typeof(save.play.get("dev_stats")) != TYPE_DICTIONARY:
		save.play.dev_stats = {}
	return save.play.dev_stats


## Adds `n` to a count.
static func count(save: Dictionary, stat: String, n := 1) -> Array[String]:
	var s: Dictionary = stats(save)
	s[stat] = int(s.get(stat, 0)) + n
	return _check(save)


## Keeps the highest value seen.
static func highest(save: Dictionary, stat: String, value: int) -> Array[String]:
	var s: Dictionary = stats(save)
	if value > int(s.get(stat, 0)):
		s[stat] = value
	return _check(save)


## Adds an id to a set (the kinds of fish caught, the places visited).
static func add_to_set(save: Dictionary, stat: String, id: String) -> Array[String]:
	var s: Dictionary = stats(save)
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


## The rest of a catch (issue #513): its quality, a shiny or a legend, the
## weather and season it bit in, and the fish game that landed it.
## `info`: {"quality", "shiny", "legend", "weather", "season", "mode"}.
static func landed(save: Dictionary, info: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var top := maxi(FishCatalog.rewards().get("quality_names", [0, 0, 0, 0]).size() - 1, 1)
	if int(info.get("quality", 0)) >= top:
		out.append_array(count(save, "prime_caught"))
	if bool(info.get("shiny", false)):
		out.append_array(count(save, "shiny_caught"))
	if bool(info.get("legend", false)):
		out.append_array(count(save, "legends_caught"))
	for key in [["weather", "weathers"], ["season", "seasons"], ["mode", "modes_won"]]:
		var id := str(info.get(key[0], ""))
		if id != "":
			out.append_array(add_to_set(save, key[1], id))
	return out


## Junk or a treasure on the line (issue #513).
static func junk_landed(save: Dictionary, item: String) -> Array[String]:
	if Junk.is_treasure(item):
		var out := count(save, "treasure_caught")
		out.append_array(add_to_set(save, "treasures", item))
		return out
	return count(save, "junk_caught")


## A piece of gear bought (issue #513): the legend rod, the sapphire pieces,
## the camps.
static func bought(save: Dictionary, id: String) -> Array[String]:
	var out: Array[String] = []
	var kind := Gear.kind_of(id)
	if bool(Gear.entry(id).get("legend", false)):
		out.append_array(count(save, "legend_rod"))
	if id.ends_with("_sapphire") and SAPPHIRE.has(kind):
		out.append_array(add_to_set(save, "sapphire_gear", kind))
	if kind == "camp":
		out.append_array(add_to_set(save, "camps", id))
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
			"weathers":
				return Weather.kinds().size()
			"seasons":
				return Seasons.ALL.size()
			"modes_won":
				return FightCatalog.entries().size()
			"treasures":
				return Junk.items().filter(func(j): return str(j.get("kind", "")) == "treasure").size()
			"recipes":
				return Crafting.recipes().size()
			"land_games":   # the land games, not the craft games
				return (LandGames.data().get("games", []) as Array).size()
			"cleaned":   # every kind of fish with parts (#745), or roe (#938)
				return FishCatalog.entries().filter(func(f): return Crafting.can_clean_piece({"item": str(f.id)})).size()
			"craft_games":
				return Crafting.games().size()
			"sapphire_gear":
				return SAPPHIRE.size()
	return int(g)


## How far along: the stat's value now (capped at the goal).
static func progress(save: Dictionary, a: Dictionary) -> int:
	var stats: Dictionary = record(save).stats   # the real record: Dev Mode's scratch counts never show here
	var stat := str(a.get("stat", ""))
	var value := 0
	if a.has("fish"):
		value = 1 if (stats.get("species", []) as Array).has(str(a.fish)) else 0
	elif a.has("member"):   # one id of a set (a weather, a camp)
		value = 1 if (stats.get(stat, []) as Array).has(str(a.member)) else 0
	elif stat == "modes_won":
		# Only games still on the line: one that moved to land (#733) no longer counts.
		var fish_games := FightCatalog.entries().map(func(e): return str(e.id))
		value = (stats.get(stat, []) as Array).filter(func(m): return fish_games.has(str(m))).size()
	elif stat == "places":
		# Only places still on the map: one the game left out (Fork Point, places.json travel.left_out) no longer counts.
		value = (stats.get(stat, []) as Array).filter(func(id): return not Travel.place(str(id)).is_empty()).size()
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
	if DevMode.on(save):   # nothing is earned in Dev Mode (issue #731)
		return fresh
	for a in all():
		var id := str(a.id)
		if r.unlocked.has(id):
			continue
		if progress(save, a) >= goal(a):
			r.unlocked[id] = Time.get_date_string_from_system()
			fresh.append(id)
			pending.append(id)
	return fresh
