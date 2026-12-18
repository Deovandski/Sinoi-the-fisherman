class_name FishBallStall
extends RefCounted
## A day at a Fried Fish Balls stall in Sanbi (issue #763; Kingdoms.md ›
## Sanbi: ten balls on a stick, 5 pearls a stick). Once a day, a timehunk,
## the land game "fish_ball_stall": every stick sold pays, won or lost (a
## good one `price`, a poor one less). One of the DayJob jobs; its numbers
## are land_games.json "fish_balls".
##
##   FishBallStall.here("Sanbi")
##   FishBallStall.begin(save)
##   FishBallStall.finish(save, won, takings)   # pays the takings

const KEY := "fish_balls"


static func game() -> String:
	return str(DayJob.config(KEY).get("game", "fish_ball_stall"))


static func here(place: String) -> bool:
	return DayJob.here(KEY, place)


static func done_today(save: Dictionary) -> bool:
	return DayJob.done_today(save, KEY)


static func tired(save: Dictionary) -> bool:
	return DayJob.tired(save)


static func begin(save: Dictionary) -> Dictionary:
	return DayJob.begin(save, KEY)


## The day's takings go to Sinoi, won or lost. Returns them.
static func finish(save: Dictionary, won: bool, takings: int) -> int:
	DayJob.record(save, KEY, won, takings)
	return takings


## What the last day paid, for a screen opened again the same day.
static func paid_today(save: Dictionary) -> int:
	return int(DayJob.today(save, KEY).get("paid", 0))
