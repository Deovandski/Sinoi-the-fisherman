class_name Tavern
extends RefCounted
## Tavern games (issues #744, #743, #742, #746): the World Lore's games "usually
## done in taverns" (Sports, Games and Passtime.md), played in the tavern of
## any place with an inn Sinoi can pay for (the inn screen's Tavern card
## opens TavernScreen). Each is a land game, played once a night, won or
## lost. land_games.json "tavern" lists them: a game has a `prize` (pearls
## for a win), or a `stake` (put up to play; a win pays it back twice), may
## be kept to some towns (`places`), and may play on one of its engine's
## tables (`tables`: the engine whose "tables" to pick from; the night's
## table is the same roll for everyone, #636), and may have `rivals`: each
## town has its own regular, with his own habit, the same every night (#746).
##
##   Tavern.here(save)                         # a tavern where he is
##   Tavern.games_here(save)                   # the games in this tavern
##   Tavern.can_play(save, "stealball_game")   # not played tonight, and the stake in his purse
##   Tavern.start(save, "stealball_game")      # marks it played, takes the stake
##   Tavern.finish(save, "stealball_game", won)  # pays a win; returns what it paid
##   Tavern.overrides(save, "flat_steel_game") # tonight's table (and the town's regular)

const KEY := "tavern"


static func games() -> Array:
	return LandGames.data().get(KEY, {}).get("games", [])


static func _entry(game: String) -> Dictionary:
	for g in games():
		if str(g.game) == game:
			return g
	return {}


static func prize(game: String) -> int:
	return int(_entry(game).get("prize", 0))


static func stake(game: String) -> int:
	return int(_entry(game).get("stake", 0))


## A tavern wherever there's an inn to pay for.
static func here(save: Dictionary) -> bool:
	return not Inn.tiers_at(str(save.get("location", ""))).is_empty()


## The games this town's tavern has (a game with `places` only there).
static func games_here(save: Dictionary) -> Array:
	var place := str(save.get("location", ""))
	return games().filter(func(g): return not g.has("places") or (g.places as Array).has(place))


static func _today(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## The games played tonight (a new day clears them).
static func _tonight(save: Dictionary) -> Array:
	var t: Dictionary = save.get("play", {}).get(KEY, {})
	return t.get("played", []) if int(t.get("day", 0)) == _today(save) else []


static func played(save: Dictionary, game: String) -> bool:
	return _tonight(save).has(game)


static func can_play(save: Dictionary, game: String) -> bool:
	return not played(save, game) and int(save.get("pearls", 0)) >= stake(game)


## The game starts: played tonight from now, and the stake put up.
static func start(save: Dictionary, game: String) -> void:
	var done := _tonight(save).duplicate()
	if not done.has(game):
		done.append(game)
	save.play[KEY] = {"day": _today(save), "played": done}
	save["pearls"] = int(save.get("pearls", 0)) - stake(game)


## The game is over: a win pays the prize, or the stake back twice.
static func finish(save: Dictionary, game: String, won: bool) -> int:
	if not won:
		return 0
	var paid := prize(game) + stake(game) * 2
	save["pearls"] = int(save.get("pearls", 0)) + paid
	return paid


## Tonight's table for a game played on tables, the same roll for everyone
## that night in that town; and for a game with `rivals`, this town's regular
## (his habit), the same every night (#746).
static func overrides(save: Dictionary, game: String) -> Dictionary:
	var out := {}
	var rivals := int(_entry(game).get("rivals", 0))
	if rivals > 0:
		out["habit"] = regular(save, game)
	var engine := str(_entry(game).get("tables", ""))
	if engine == "":
		return out
	var tables: Array = FightCatalog.entry(engine).get("tuning", {}).get("tables", [])
	if tables.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tavern-table|%s|%d|%s" % [game, _today(save), str(save.get("location", ""))])
	out["table"] = rng.randi() % tables.size()
	return out


## This town's regular at a game with `rivals`: which habit he plays with.
static func regular(save: Dictionary, game: String) -> int:
	var rivals := int(_entry(game).get("rivals", 0))
	if rivals <= 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tavern-rival|%s|%s" % [game, str(save.get("location", ""))])
	return rng.randi() % rivals
