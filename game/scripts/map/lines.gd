class_name Lines
extends RefCounted
## A line (or pots) set at a fishing spot from a boat, run on a later trip
## (issue #737, Run the Line). Deovandski, 2026-12-18: it waits until the next
## day, can be run from the next morning for `keep` days, and after that the
## catch has rotted: running it brings up only junk. One line a spot.
##
##   Lines.can_set(save, trip)        # from a boat, no line there yet
##   Lines.set_here(save, trip)       # sets it (the trip spends the time)
##   Lines.status(save, trip)         # "", "waiting", "ready" or "rotted"
##   Lines.clear(save, trip)          # run (or lost): gone
##
## In the save, play.lines: {"place|spot": {"set": the day it was set,
## "bait": the bait it took, if any (issue #938)}}.
## The rules are trips.json "lines".

const NONE := ""
const WAITING := "waiting"
const READY := "ready"
const ROTTED := "rotted"


static func rules() -> Dictionary:
	return Trip.config().get("lines", {})


static func key(trip: Dictionary) -> String:
	return "%s|%s" % [str(trip.get("place", "")), str(trip.get("spot", ""))]


static func state(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if typeof(play.get("lines")) != TYPE_DICTIONARY:
		play["lines"] = {}
	return play.lines


static func _day(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## A line can be set from a boat (the spot's 'boat' isn't the shore), where
## there's none yet.
static func can_set(save: Dictionary, trip: Dictionary) -> bool:
	var boat := str(SpotCatalog.spot(str(trip.get("spot", ""))).get("boat", "shore")) != "shore"
	return boat and not state(save).has(key(trip))


## Sets a line here, with `bait` on it (issue #938: a bait that picks the
## fish, taken off the hook) or none.
static func set_here(save: Dictionary, trip: Dictionary, bait := "") -> void:
	var line := {"set": _day(save)}
	if bait != "":
		line["bait"] = bait
	state(save)[key(trip)] = line


## The bait on the line here (issue #938), "" for none.
static func bait_of(save: Dictionary, trip: Dictionary) -> String:
	return str((state(save).get(key(trip), {}) as Dictionary).get("bait", ""))


## Where the line at this spot stands today.
static func status(save: Dictionary, trip: Dictionary) -> String:
	var line: Dictionary = state(save).get(key(trip), {})
	if line.is_empty():
		return NONE
	var age := _day(save) - int(line.get("set", 0))
	if age < int(rules().get("wait", 1)):
		return WAITING
	if age > int(rules().get("keep", 3)):
		return ROTTED
	return READY


static func clear(save: Dictionary, trip: Dictionary) -> void:
	state(save).erase(key(trip))


## Seconds of fishing setting a line takes, on the Time Keeper.
static func set_seconds() -> float:
	return float(rules().get("set_seconds", 20.0))


## How many hooks come up.
static func hook_count(rng: RandomNumberGenerator) -> int:
	var h: Array = rules().get("hooks", [4, 7])
	return rng.randi_range(int(h[0]), int(h[1]))
