class_name RoadGuards
extends RefCounted
## Who looks after Sinoi on the road (issue #1140; Deovandski, 2026-12-25: "it
## would be just an automatic event where Sinoi will be safe 95%+ of it", and
## on a bad roll he "has to fork over his money"). Numbers: road_events.json
## "protection".
## - Guards he pays for, or that come with his ride (a way's "escort": the
##   Private Wagon or Boat, Ride with Escort, a merchant's ride; and a booked
##   Forway escort, for the bandits it knows) meet trouble by themselves:
##   nearly always nothing happens to him.
## - The crew of the Half-Cruro guild's boat (a way's "crew"; an ordinary
##   Shared Boat's doesn't, #1162) isn't hired to fight: its card asks as ever, with one more choice, leaving it to them.
## The road rolls the same trouble either way; whether they hold is a roll of
## its own, of the day and the circle, the same in every game (#636).
##
##   RoadGuards.meets(save, "private", e)              # true: it plays out by itself
##   RoadGuards.holds(save, "private", e, day, leg)    # true: nothing lost
##   RoadGuards.loss(e)                                # else what it costs him


static func rules() -> Dictionary:
	return RoadEvents.config().get("protection", {})


## Trouble guards or a crew deal with: not a good event, nor people with
## something to say, nor one left to him ("asks").
static func is_trouble(e: Dictionary) -> bool:
	return not e.is_empty() and not RoadEvents.is_good(e) and (rules().get("kinds", []) as Array).has(str(e.get("kind", ""))) \
			and not (rules().get("asks", []) as Array).has(str(e.get("id", "")))


## Those who meet `e` for him: "escort" (the way's guards) and "forway".
## `planned`: before he leaves, a booked Forway escort counts.
static func who(save: Dictionary, way_id: String, e: Dictionary, planned := false) -> Array:
	var out := []
	if Travel.has_escort(way_id) and is_trouble(e):
		out.append("escort")
	if (ForwayEscort.booked(save) if planned else ForwayEscort.with_him(save)) and ForwayEscort.skips(str(e.get("id", ""))):
		out.append("forway")
	return out


static func meets(save: Dictionary, way_id: String, e: Dictionary, planned := false) -> bool:
	return not who(save, way_id, e, planned).is_empty()


## How often they hold: "guards" or "crew".
static func chance(kind: String) -> float:
	return float(rules().get(kind, 1.0))


## Whether his guards hold at the circle `leg` (RoadEvents.leg_at) on `day`:
## with two of them, both have to fail. Bandits who are his friends, or who
## find an empty purse, let him by.
static func holds(save: Dictionary, way_id: String, e: Dictionary, day: int, leg: Dictionary) -> bool:
	if _robs(e) and (int(save.get("pearls", 0)) <= 0 or Factions.is_friend(save, e)):
		return true
	return who(save, way_id, e).any(func(w): return _roll(str(w), day, leg) < chance("guards"))


## Whether the boat's crew holds there.
static func crew_holds(day: int, leg: Dictionary) -> bool:
	return _roll("crew", day, leg) < chance("crew")


static func _roll(by: String, day: int, leg: Dictionary) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("guards|%s|%d|%s|%s|%d" % [by, day, str(leg.get("from", "")), str(leg.get("to", "")), int(leg.get("k", 0))])
	return rng.randf()


static func _robs(e: Dictionary) -> bool:
	return str(e.get("kind", "")) == "bandits"


## What getting past the guards costs him: to bandits "takes" of the balls he
## carries (what Forway keeps for him is safe), to anything else what the
## event costs a Sinoi alone.
static func loss(e: Dictionary) -> Dictionary:
	if _robs(e):
		return {"pearls_pct": float(rules().get("takes", 1.0)), "says": TranslationServer.translate("They got past the guards. Sinoi has to hand over his balls.")}
	return alone(e).merged({"says": TranslationServer.translate("It was too much for the guards.")}, true)


## What `e` costs a Sinoi who loses to it, or gives in.
static func alone(e: Dictionary) -> Dictionary:
	for c in e.get("choices", []):
		if c.has("play"):
			return (c.get("lose", {}) as Dictionary).duplicate(true)
	var choices: Array = e.get("choices", [])
	return {} if choices.is_empty() else (choices[0].get("do", {}) as Dictionary).duplicate(true)
