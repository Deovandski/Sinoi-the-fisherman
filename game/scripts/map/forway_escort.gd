class_name ForwayEscort
extends RefCounted
## A Forway escort for the road (issue #968; Deovandski picked it from West
## March's road, #253). At a Forway embassy Sinoi books one for his next
## trip; it costs balls for each circle, added to the fare and paid when he
## leaves (Travel.price_for, Travel.go). On that trip the bandits who stop
## travellers (road_events.json forway_escort.skips) still come, the same
## rolls as ever (#636), but the escort waves them off, nearly always
## (RoadGuards, #1140).
##
## The save keeps play.forway_escort: "" (none), "booked" (for the next
## trip) or "on" (with him on the road; gone when he arrives).


static func rules() -> Dictionary:
	return RoadEvents.config().get("forway_escort", {})


static func state(save: Dictionary) -> String:
	return str(save.get("play", {}).get("forway_escort", ""))


static func booked(save: Dictionary) -> bool:
	return state(save) == "booked"


## With him on this trip.
static func with_him(save: Dictionary) -> bool:
	return state(save) == "on"


static func book(save: Dictionary, on: bool) -> void:
	save.play["forway_escort"] = "booked" if on else ""


static func per_circle() -> int:
	return int(rules().get("per_circle", 6))


## What the escort costs on `trip`.
static func price(trip: Dictionary) -> int:
	return per_circle() * int(trip.get("circles", 0))


## True when the escort waves off encounter `id`.
static func skips(id: String) -> bool:
	return (rules().get("skips", []) as Array).has(id)


## He leaves: a booked escort goes with him, and any old one is gone.
static func set_off(save: Dictionary) -> void:
	if save.has("play"):
		save.play["forway_escort"] = "on" if booked(save) else ""


## He arrived: the escort's job is done.
static func done(save: Dictionary) -> void:
	if save.has("play") and with_him(save):
		save.play["forway_escort"] = ""
