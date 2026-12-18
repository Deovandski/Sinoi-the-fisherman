class_name Lighthouse
extends RefCounted
## A shift at Forway's lighthouse (issue #758; the World Lore's Lighthouse
## Keeper, Professions.md: "Easy job, but kinda boring, and slightly
## dangerous at times... Pump water into the Fost Stone, Replace Stone").
## Once a day Sinoi can work a shift: the land game "lighthouse_keeper_shift". It
## costs a timehunk of his time (and the energy a timehunk takes), won or
## lost, and a won shift pays `pay` pearls. Its numbers are land_games.json
## "lighthouse".
##
##   Lighthouse.here("Forway")          # true where a lighthouse hires
##   Lighthouse.done_today(save)        # already worked today
##   Lighthouse.tired(save)             # no energy left for a shift
##   Lighthouse.begin(save)             # the shift starts: a timehunk spent
##   Lighthouse.finish(save, won)       # pays a won shift; returns the pay

const KEY := "lighthouse"


static func config() -> Dictionary:
	return LandGames.data().get(KEY, {})


## The land game it plays.
static func game() -> String:
	return str(config().get("game", "lighthouse_keeper_shift"))


static func here(place: String) -> bool:
	return (config().get("places", []) as Array).has(place)


static func pay() -> int:
	return int(config().get("pay", 12))


static func _today(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## True once Sinoi worked a shift today, won or lost: one a day.
static func done_today(save: Dictionary) -> bool:
	var p: Dictionary = save.get("play", {}).get(KEY, {})
	return int(p.get("day", 0)) == _today(save)


## True when he has no energy left to work a shift.
static func tired(save: Dictionary) -> bool:
	return int(save.get("play", {}).get("energy", 0)) <= 0


## The shift starts: it counts for the day, and a timehunk of his time goes
## (TimeKeeper.play: the clock moves on and the energy a timehunk takes).
## Returns TimeKeeper.play's result (a dawn it brought, if any).
static func begin(save: Dictionary) -> Dictionary:
	save.play[KEY] = {"day": _today(save), "won": false}
	return TimeKeeper.play(save, TimeKeeper.timehunk_seconds())


## The shift is over: a won one pays. Returns what it paid.
static func finish(save: Dictionary, won: bool) -> int:
	var p: Dictionary = save.play.get(KEY, {})
	p["won"] = won
	save.play[KEY] = p
	if not won:
		return 0
	save["pearls"] = int(save.get("pearls", 0)) + pay()
	return pay()
