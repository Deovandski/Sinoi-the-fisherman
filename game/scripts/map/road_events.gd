class_name RoadEvents
extends RefCounted
## Events on the road between towns (issue #253; data/road_events.json).
## Like the West March campaign's travel, every circle of a trip rolls once:
## an encounter from the region's table, an omen (a sign or a rumour), or
## nothing. Like the weather (issue #145), a roll comes from the day, the road
## and the circle, never from chance at the moment, so reloading changes
## nothing and Danger sense (skills.json "danger") can see it coming. A circle
## is a day and a night (issue #260): Sinoi sleeps at every circle (a
## campfire, a road inn or rough: RoadNights). The season sets the odds: a
## little more trouble in summer, less in winter, and one kind of event more
## likely in each season (fauna in spring, bandits in summer...).
##
##   var plan := RoadEvents.plan(day, Travel.find("Sanbi", "Forway"))   # [{"i", "kind", "id"}]
##   var lines := RoadEvents.apply(save, choice.do, rng)                  # what it cost or gave

const PATH := "res://data/road_events.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## Nights on the road for a trip of `circles`: one at every circle
## (Deovandski, 2026-12-04: "1 circle = 1 night").
static func nights_for(circles: int) -> int:
	return maxi(circles, 0)


## The season's odds: {"rate": encounter chance multiplier, "kinds": {kind: weight}}.
static func season_odds(season: String) -> Dictionary:
	var s: Dictionary = config().get("seasons", {}).get(season, {})
	return {"rate": float(s.get("rate", 1.0)), "kinds": s.get("kinds", {})}


## The chance of an encounter at a circle in `season`.
static func encounter_chance(season: String) -> float:
	return float(config().get("chances", {}).get("encounter", 0.1)) * float(season_odds(season).rate)


## How likely event `e` is to be the one met in `season` (its kind's weight).
static func weight(e: Dictionary, season: String) -> float:
	return float(season_odds(season).kinds.get(str(e.get("kind", "")), 1.0)) * float(e.get("weight", 1.0))


## True for an event that's no trouble (the music plays on).
static func is_good(e: Dictionary) -> bool:
	return bool(e.get("good", false))


static func event(id: String) -> Dictionary:
	for e in config().get("events", []):
		if str(e.id) == id:
			return e
	return {}


static func omen(id: String) -> Dictionary:
	for o in config().get("omens", []):
		if str(o.id) == id:
			return o
	return {}


## The encounters that can happen in `region`.
static func events_in(region: String) -> Array:
	return (config().get("events", []) as Array).filter(func(e): return (e.get("regions", []) as Array).has(region))


## Which leg circle `i` (0-based, counted over the whole trip) is on:
## {"from", "to", "region", "k"} (k: the circle's place on its leg).
static func leg_at(trip: Dictionary, i: int) -> Dictionary:
	var left := i
	for leg in trip.get("legs", []):
		var n := int(leg.circles)
		if left < n:
			return {"from": str(leg.from), "to": str(leg.to), "region": _region(str(leg.from), str(leg.to)), "k": left}
		left -= n
	return {}


static func _region(a: String, b: String) -> String:
	for r in Travel.routes():
		if (str(r.from) == a and str(r.to) == b) or (str(r.from) == b and str(r.to) == a):
			return str(r.get("region", ""))
	return ""


## What circle `i` of `trip` holds on game day `day`: {} (nothing),
## {"kind": "encounter", "id"} or {"kind": "omen", "id"}.
## `cut` comes off the encounter chance (an Egua, a wagon: issue #279).
static func roll(day: int, trip: Dictionary, i: int, cut := 0.0) -> Dictionary:
	var leg := leg_at(trip, i)
	if leg.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("road|%d|%s|%s|%d" % [day, leg.from, leg.to, int(leg.k)])
	var season := Seasons.of(day)
	var chance := maxf(encounter_chance(season) - cut, 0.0)
	var r := rng.randf()
	var pool := events_in(str(leg.region))
	if r < chance and not pool.is_empty():
		var total := 0.0
		for e in pool:
			total += weight(e, season)
		var pick := rng.randf() * total
		for e in pool:
			pick -= weight(e, season)
			if pick <= 0.0:
				return {"kind": "encounter", "id": str(e.id)}
		return {"kind": "encounter", "id": str(pool[pool.size() - 1].id)}
	var omens: Array = config().get("omens", [])
	if r < chance + float(config().get("chances", {}).get("omen", 0.07)) and not omens.is_empty():
		return {"kind": "omen", "id": str(omens[rng.randi() % omens.size()].id)}
	return {}


## Every circle that holds something on a trip set out on `start_day` (circle
## i is reached on day start_day + i): [{"i", "kind", "id"}].
static func plan(start_day: int, trip: Dictionary, cut := 0.0) -> Array:
	var out := []
	for i in int(trip.get("circles", 0)):
		var r := roll(start_day + i, trip, i, cut)
		if not r.is_empty():
			r["i"] = i
			out.append(r)
	return out


## The encounters only.
static func encounters(start_day: int, trip: Dictionary, cut := 0.0) -> Array:
	return plan(start_day, trip, cut).filter(func(r): return r.kind == "encounter")


# --- Effects ---------------------------------------------------------------------------------

## Applies an event's effects to the save; returns what happened, for the
## screen to say: [{"what": "pearls" | "fish" | "tackle" | "xp" | "energy" |
## "days" | "trinket" | "camp" | "egua" | "nothing", "amount": int, "name": String}].
## A night lost ("days") and tonight's camp ("camp") are only reported: the
## journey screen sleeps them.
static func apply(save: Dictionary, effects: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var play: Dictionary = save.play
	if effects.has("pearls_pct"):
		var purse := int(save.get("pearls", 0))
		var take := mini(purse, maxi(roundi(purse * float(effects.pearls_pct)), int(effects.get("min", 0))))
		save.pearls = purse - take
		out.append({"what": "pearls", "amount": -take})
	if effects.has("pearls"):
		var amount := int(effects.pearls)
		if amount < 0:
			amount = -mini(-amount, int(save.get("pearls", 0)))
		save.pearls = int(save.get("pearls", 0)) + amount
		out.append({"what": "pearls", "amount": amount})
	for key in ["fish", "fish_any"]:
		if int(effects.get(key, 0)) < 0:
			var bag := Bags.backpack(play)
			var fish := bag.fish()
			if fish.is_empty():
				out.append({"what": "nothing", "name": "fish"})
				continue
			var piece: Dictionary = fish[rng.randi() % fish.size()]
			if key == "fish":   # the best one
				for p in fish:
					if float(p.get("data", {}).get("value", 0)) > float(piece.get("data", {}).get("value", 0)):
						piece = p
			var name := FishCatalog.piece_name(piece)
			bag.remove(piece)
			play.backpack = bag.to_dict()
			out.append({"what": "fish", "amount": -1, "name": name})
	if int(effects.get("tackle", 0)) < 0:
		var bag := Bags.backpack(play)
		var tackle := bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "tackle")
		if tackle.is_empty():
			out.append({"what": "nothing", "name": "tackle"})
		else:
			var piece: Dictionary = tackle[rng.randi() % tackle.size()]
			bag.remove(piece)
			play.backpack = bag.to_dict()
			out.append({"what": "tackle", "amount": -1, "name": TranslationServer.translate(str(Gear.entry(str(piece.item)).get("name", piece.item)))})
	if effects.has("xp"):
		var n := int(effects.xp)
		if n > 0:
			Skills.add_xp(save, n)
		else:
			var p := Skills.progress(save)   # never below the level's start
			n = -mini(-n, int(p.xp))
			p.xp = int(p.xp) + n
		out.append({"what": "xp", "amount": n})
	if effects.has("energy"):
		var before := int(play.get("energy", 0))
		play.energy = clampi(before + int(effects.energy), 0, maxi(Skills.max_energy(save), before))
		out.append({"what": "energy", "amount": int(play.energy) - before})
	if int(effects.get("days", 0)) > 0:
		out.append({"what": "days", "amount": int(effects.days)})
	# A tamed Egua left behind (issue #279): his if he has none.
	if str(effects.get("egua", "")) != "" and not Egua.owns(save) and not Egua.entry(str(effects.egua)).is_empty():
		Egua.give(save, str(effects.egua))
		out.append({"what": "egua", "name": str(Egua.entry(str(effects.egua)).name)})
	if str(effects.get("camp", "")) != "":
		out.append({"what": "camp", "name": str(effects.camp)})
	if int(effects.get("trinket", 0)) > 0:
		var all := Roundies.trinkets()
		if not all.is_empty():
			var t: Dictionary = all[rng.randi() % all.size()]
			var mine: Dictionary = play.get("trinkets", {})
			mine[str(t.id)] = int(mine.get(str(t.id), 0)) + 1
			play.trinkets = mine
			out.append({"what": "trinket", "amount": 1, "name": TranslationServer.translate(str(t.name))})
	return out
