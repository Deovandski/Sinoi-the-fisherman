class_name Tavern
extends RefCounted
## Tavern games (issue #744): the World Lore's games "usually done in
## taverns" (Sports, Games and Passtime.md), played in the tavern of any
## place with an inn Sinoi can pay for (the inn screen's Tavern card opens
## TavernScreen). Each is a land game, played once a night, won or lost; won,
## it pays its prize in pearls. land_games.json "tavern" lists them.
##
##   Tavern.here(save)                       # a tavern where he is
##   Tavern.games()                          # [{game, prize}]
##   Tavern.played(save, "wood_hammering")   # already tonight
##   Tavern.record(save, "wood_hammering", won)

const KEY := "tavern"


static func games() -> Array:
	return LandGames.data().get(KEY, {}).get("games", [])


static func prize(game: String) -> int:
	for g in games():
		if str(g.game) == game:
			return int(g.get("prize", 0))
	return 0


## A tavern wherever there's an inn to pay for.
static func here(save: Dictionary) -> bool:
	return not Inn.tiers_at(str(save.get("location", ""))).is_empty()


static func _today(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## The games played tonight (a new day clears them).
static func _tonight(save: Dictionary) -> Array:
	var t: Dictionary = save.get("play", {}).get(KEY, {})
	return t.get("played", []) if int(t.get("day", 0)) == _today(save) else []


static func played(save: Dictionary, game: String) -> bool:
	return _tonight(save).has(game)


## Marks `game` played tonight; won, pays its prize. Returns the pearls won.
static func record(save: Dictionary, game: String, won: bool) -> int:
	var done := _tonight(save).duplicate()
	if not done.has(game):
		done.append(game)
	save.play[KEY] = {"day": _today(save), "played": done}
	if not won:
		return 0
	var paid := prize(game)
	save["pearls"] = int(save.get("pearls", 0)) + paid
	return paid
