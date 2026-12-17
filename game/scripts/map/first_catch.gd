class_name FirstCatch
extends RefCounted
## A light nudge at the start of a new game (issue #724; Deovandski: "On the
## first startup of a new game, the fish button within Sanbi will be flashing
## yellow So that we are guiding the user to just go fish. And then once
## they're done catching their first fish, we're going to give a pop-up "Fish
## until you drop" or " Go to the market" or "sleep" And then from there we
## just let the user "loose""). No first-week goals: once it's done, no more
## guidance.
##
##   FirstCatch.flash(save)     # the Go fishing button flashes (in Sanbi, before his first trip)
##   FirstCatch.started(save)   # Trip.start: he's gone fishing
##   FirstCatch.due(save)       # after a catch: the three suggestions
##   FirstCatch.done(save)      # they were shown; no more guidance
##
## In the save, play.guide: 0 before his first trip, 1 once he's gone
## fishing, 2 once the suggestions have shown (or for a game that doesn't
## need them, like Dev Mode's ready-made saves).

const NEW := 0
const FISHING := 1
const DONE := 2


static func stage(save: Dictionary) -> int:
	return int(save.get("play", {}).get("guide", DONE))


static func flash(save: Dictionary) -> bool:
	return stage(save) == NEW and str(save.get("location", "")) == ItanemaCare.HOME


## Does the place card's Market button glow at `place` for the first step
## "Sell a fish" (#880)? Not while Go fishing glows on the same card (issue
## #885; Deovandski: "don't flash market if fishing is flashing on the
## city/kingdom screen"): one nudge at a time.
static func market_glows(save: Dictionary, place: String) -> bool:
	if flash(save) and place == str(save.get("location", "")):
		return false
	return IntroQuests.glows(save, "market", place)


static func started(save: Dictionary) -> void:
	if stage(save) == NEW:
		save.play.guide = FISHING


## True once he's gone fishing and has a fish in his log, until done().
static func due(save: Dictionary) -> bool:
	return stage(save) == FISHING and CatchLog.total(save) > 0


static func done(save: Dictionary) -> void:
	if save.has("play"):
		save.play.guide = DONE
