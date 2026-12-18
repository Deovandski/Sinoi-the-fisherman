class_name DayJob
extends RefCounted
## A day's work in a town (issues #758, #763): a land game Sinoi can play
## once a day at the places that hire, costing a timehunk of his time (and
## the energy a timehunk takes) as soon as it starts. Each job is a block in
## land_games.json named by its key ("lighthouse", "fish_balls"): its
## `game`, its `places`, and what it pays. Its day is kept in play[key].
## Lighthouse and FishBallStall are its two jobs.
##
##   DayJob.here("fish_balls", "Sanbi")     # true where the job hires
##   DayJob.done_today(save, "fish_balls")  # already worked today
##   DayJob.begin(save, "fish_balls")       # it starts: a timehunk spent
##   DayJob.record(save, "fish_balls", won, paid)   # the day's result, paid


static func config(key: String) -> Dictionary:
	return LandGames.data().get(key, {})


static func game(key: String) -> String:
	return str(config(key).get("game", ""))


static func here(key: String, place: String) -> bool:
	return (config(key).get("places", []) as Array).has(place)


static func _today(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## True once Sinoi worked it today, won or lost: once a day.
static func done_today(save: Dictionary, key: String) -> bool:
	var p: Dictionary = save.get("play", {}).get(key, {})
	return int(p.get("day", 0)) == _today(save)


## The day's result so far: {"day", "won", "paid"}.
static func today(save: Dictionary, key: String) -> Dictionary:
	return save.get("play", {}).get(key, {}) if done_today(save, key) else {}


## True when he has no energy left to work.
static func tired(save: Dictionary) -> bool:
	return int(save.get("play", {}).get("energy", 0)) <= 0


## It starts: it counts for the day, and a timehunk of his time goes
## (TimeKeeper.play: the clock moves on and the energy a timehunk takes).
## Returns TimeKeeper.play's result (a dawn it brought, if any).
static func begin(save: Dictionary, key: String) -> Dictionary:
	save.play[key] = {"day": _today(save), "won": false, "paid": 0}
	return TimeKeeper.play(save, TimeKeeper.timehunk_seconds())


## It's over: `paid` pearls go to Sinoi, and the day's result is kept.
static func record(save: Dictionary, key: String, won: bool, paid: int) -> void:
	var p: Dictionary = save.play.get(key, {})
	p["won"] = won
	p["paid"] = paid
	save.play[key] = p
	save["pearls"] = int(save.get("pearls", 0)) + maxi(paid, 0)
