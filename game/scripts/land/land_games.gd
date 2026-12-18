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


## Every land game, then the craft games (issue #351: crafting.json, a
## third family that runs the same way).
static func entries() -> Array:
	return (data().get("games", []) as Array) + Crafting.games()


static func entry(id: String) -> Dictionary:
	for e in entries():
		if str(e.id) == id:
			return e
	return {}


## Whether `id` is a craft game (crafting.json) rather than a land game.
static func is_craft(id: String) -> bool:
	return not Crafting.game(id).is_empty()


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


## The land game the road plays for `id` (#748): its `mounted` game when
## Sinoi owns an Egua (Run for It becomes Ride for It), else `id` itself.
static func road_game(id: String, save: Dictionary) -> String:
	var mounted := str(entry(id).get("mounted", ""))
	return mounted if mounted != "" and Egua.owns(save) else id


## Everything the road tells a land game about Sinoi's day: its season's
## tuning (#760) and, for a game with `load`, how full his backpack is, 0
## to 1 (#748: the Egua carries it).
static func road_tuning(id: String, save: Dictionary) -> Dictionary:
	var out := season_tuning(id, Seasons.now(save))
	if bool(entry(id).get("load", false)):
		var bag := Bags.backpack(save.get("play", {}))
		var all := bag.used_cells() + bag.free_cells()
		out["load"] = float(bag.used_cells()) / float(maxi(all, 1))
	return out


## The game's tuning for `season` (its "seasons", #760: Forage the Wilds'
## look-alikes come closer as the year goes on), to pass as overrides; {}
## when it has none.
static func season_tuning(id: String, season: String) -> Dictionary:
	return (entry(id).get("seasons", {}) as Dictionary).get(season, {}).duplicate()


## Whether land games (and craft games) play in the wide frame (#733;
## Deovandski approved "an optional wider frame for land games that breaks
## out of the fight box"): off until Dev Mode › Games › Wide frame turns it
## on, on this device (DevFlags).
static func wide_frame() -> bool:
	return DevFlags.on("land_frame")


## The marker a land game draws where its fish game draws the fish (issue
## #262): "sinoi", "boat" or "beast"; the illustrator's file when it exists,
## else the placeholder from tools/mock_art.py; null for "" (the engine's
## own picture, like Ride the Swell's skiff).
static func hero_art(hero: String) -> Texture2D:
	if hero == "":
		return null
	return _art("hero_%s_marker12" % hero)


## What a land game's thieves are after (#752): "sack" for Shoo the
## Soreno's grain sack (assets/land/prize_<prize>.png); null for "".
static func prize_art(prize: String) -> Texture2D:
	return null if prize == "" else _art("prize_%s" % prize)


## A land picture: the illustrator's, else the placeholder.
static func _art(name: String) -> Texture2D:
	for folder in ["res://assets/illustrations/land/", "res://assets/land/", "res://assets/placeholder/land/"]:
		var path := "%s%s.png" % [folder, name]
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Builds the land game `id` on its engine, for a pad of `side` pixels.
## `difficulty` < 0 uses the game's rules. `hero` replaces the game's own
## marker ("boat" for the sea fog's Sneak Across).
static func create(id: String, side: float, overrides := {}, difficulty := -1.0, hero := "") -> FightMode:
	var e := entry(id)
	if e.is_empty():
		push_error("LandGames: unknown land game '%s'" % id)
		return null
	var tuning: Dictionary = (e.get("tuning", {}) as Dictionary).duplicate()
	tuning.merge(overrides, true)
	if difficulty < 0.0:
		difficulty = float(rules(id).difficulty)
	var mode := FightCatalog.create(str(e.engine), side, tuning, difficulty)
	if mode != null:
		mode.hero = hero_art(hero if hero != "" else str(e.get("hero", "")))
		mode.prize = prize_art(str(e.get("prize", "")))
	return mode
