class_name Lighthouse
extends RefCounted
## A shift at Forway's lighthouse (issue #758; the World Lore's Lighthouse
## Keeper, Professions.md: "Easy job, but kinda boring, and slightly
## dangerous at times... Pump water into the Fost Stone, Replace Stone").
## Once a day Sinoi can work a shift: the land game "lighthouse_keeper_shift". It
## costs a timehunk of his time (and the energy a timehunk takes), won or
## lost, and a won shift pays `pay` pearls. Its numbers are land_games.json
## "lighthouse". One of the DayJob jobs.
##
##   Lighthouse.here("Forway")          # true where a lighthouse hires
##   Lighthouse.done_today(save)        # already worked today
##   Lighthouse.tired(save)             # no energy left for a shift
##   Lighthouse.begin(save)             # the shift starts: a timehunk spent
##   Lighthouse.finish(save, won)       # pays a won shift; returns the pay

const KEY := "lighthouse"


static func config() -> Dictionary:
	return DayJob.config(KEY)


## The land game it plays.
static func game() -> String:
	return str(config().get("game", "lighthouse_keeper_shift"))


static func here(place: String) -> bool:
	return DayJob.here(KEY, place)


static func pay() -> int:
	return int(config().get("pay", 12))


## True once Sinoi worked a shift today, won or lost: one a day.
static func done_today(save: Dictionary) -> bool:
	return DayJob.done_today(save, KEY)


## True when he has no energy left to work a shift.
static func tired(save: Dictionary) -> bool:
	return DayJob.tired(save)


## The shift starts: it counts for the day, and a timehunk of his time goes.
## Returns TimeKeeper.play's result (a dawn it brought, if any).
static func begin(save: Dictionary) -> Dictionary:
	return DayJob.begin(save, KEY)


## The shift is over: a won one pays. Returns what it paid.
static func finish(save: Dictionary, won: bool) -> int:
	var paid := pay() if won else 0
	DayJob.record(save, KEY, won, paid)
	return paid
