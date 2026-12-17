class_name DevMode
extends RefCounted
## Dev Mode's lock (issue #731; Deovandski: "have it so "dev mode" blocks
## archivements from being earned. Have the dev mode say that while hidding
## all the buttons, and if the user swipes a "switch" the dev mode unlocks. If
## the user starts a new game fresh the dev mode locks again since it tied to
## the saves, not the overall profile. That way the sample saves within the
## dev mode doesn't affect achievements.").
##
##   DevMode.on(save)       # unlocked for this game: no achievements
##   DevMode.unlock(save)   # the switch on Dev Mode's screen
##
##   DevMode.ready_made(save) # a ready-made save: starting again erases everything
##
## In the save, play.dev: true once Dev Mode is unlocked for this game. A new
## game (Trip.begin_game) starts it locked. While it's on, Achievements
## counts into play.dev_stats instead of the real record (so the first-step
## quests still tick) and unlocks nothing.


static func on(save: Dictionary) -> bool:
	return bool(save.get("play", {}).get("dev", false))


static func unlock(save: Dictionary) -> void:
	if save.has("play"):
		save.play.dev = true


## A game loaded from Dev Mode's ready-made saves (issue #726; Deovandski:
## "Dev mode games require a full fresh start (Hard reset) once one of its
## saves are loaded"): starting it again, from a game over or a soft reset,
## erases the whole save as the hard reset does, so nothing it holds (its
## Journal, XP, hearts or achievements) reaches a real game. play.ready_made.
static func ready_made(save: Dictionary) -> bool:
	return bool(save.get("play", {}).get("ready_made", false))
