class_name Levels
## A place split in two levels (issue #848): Waterfall, divided by its cliff
## (World Lore, City.md › Waterfall). The Lower Docks face the Sanbi Kingdom,
## the Upper Docks the Tolerideme Sea. Sinoi fishes only the level he's on,
## and goes between them by the Elevator Guild's elevators (paid) or the Cliff
## Walk (free, but energy and time). The place's 'levels' in data/places.json
## holds the numbers; the level he's on is the save's play.level.
##
##   Levels.fishing_here(save, "Waterfall")   # the fishing entries of his level
##   Levels.ride(save)                         # {"ok": true} or {"ok": false, "reason": "pearls"}
##   Levels.crossings(save, trip)              # where a trip goes up or down on the way


## The place's levels ({} for a place that has none).
static func of(place: String) -> Dictionary:
	return Travel.place(place).get("levels", {})


static func has_levels(place: String) -> bool:
	return not of(place).is_empty()


## "lower" or "upper" at a place with levels, else "".
static func current(save: Dictionary, place: String) -> String:
	var lv := of(place)
	if lv.is_empty():
		return ""
	var s := str(save.get("play", {}).get("level", ""))
	return s if (lv.get("names", {}) as Dictionary).has(s) else str(lv.get("default", "lower"))


## The other level from `level`.
static func other(level: String) -> String:
	return "lower" if level == "upper" else "upper"


## The level's name, translated ("Lower docks").
static func name_of(place: String, level: String) -> String:
	return TranslationServer.translate(str(of(place).get("names", {}).get(level, level)))


## Where Sinoi fishes at `place`: every entry, or at a place with levels only
## those of the level he's on.
static func fishing_here(save: Dictionary, place: String) -> Array:
	var all := Travel.fishing(place)
	if not has_levels(place):
		return all
	var here := current(save, place)
	return all.filter(func(f): return str(f.get("level", here)) == here)


## Sinoi arrives at `place` from `from`: the level that side reaches
## (Waterfall from Tolerideme or Wingarest is the Upper Docks).
static func arrive(save: Dictionary, place: String, from: String) -> void:
	var lv := of(place)
	if lv.is_empty():
		return
	save.play.level = str(lv.get("from", {}).get(from, lv.get("default", "lower")))


## The goods on the elevator: the fish in his backpack, in kg by weight class.
static func goods_kg(save: Dictionary, place: String) -> float:
	var kg: Dictionary = of(place).get("elevator", {}).get("fish_kg", {})
	var total := 0.0
	var bag := Bags.backpack(save.play)
	for p in bag.pieces:
		var fish := FishCatalog.entry(str(p.item))
		if fish.is_empty() or str(p.item).begins_with(Junk.PREFIX):
			continue
		total += float(kg.get(Gear.fish_weight(fish), 1.0))
	return total


## What the elevator costs now: a person's fare plus his fish as goods.
static func fare(save: Dictionary, place: String) -> int:
	var e: Dictionary = of(place).get("elevator", {})
	var per := maxf(float(e.get("goods_kg", 3.0)), 0.1)
	return int(e.get("pearls", 20)) + int(ceilf(goods_kg(save, place) / per))


## Rides the elevator to the other level: pays the fare and the clock moves on
## (no energy). {"ok", "reason" ("pearls" | "none"), "outcome" (a new day's)}.
static func ride(save: Dictionary, place: String) -> Dictionary:
	if not has_levels(place):
		return {"ok": false, "reason": "none", "outcome": ""}
	var cost := fare(save, place)
	if int(save.get("pearls", 0)) < cost:
		return {"ok": false, "reason": "pearls", "outcome": ""}
	save.pearls = int(save.pearls) - cost
	var to := other(current(save, place))
	save.play.level = to
	var moved := TimeKeeper.advance(save, float(of(place).get("elevator", {}).get("minutes", 12)))
	return {"ok": true, "reason": "", "outcome": str(moved.get("outcome", ""))}


## The Cliff Walk's cost from the level he's on: {"minutes", "bars"}.
static func walk_cost(save: Dictionary, place: String) -> Dictionary:
	var way := "up" if current(save, place) == "lower" else "down"
	return of(place).get("walk", {}).get(way, {"minutes": 0, "bars": 0.0})


## Walks the Cliff Walk to the other level: free, but energy and time. Not
## with less energy than it takes. {"ok", "reason" ("energy" | "none"), "outcome"}.
static func walk(save: Dictionary, place: String) -> Dictionary:
	if not has_levels(place):
		return {"ok": false, "reason": "none", "outcome": ""}
	var cost := walk_cost(save, place)
	var bars := float(cost.get("bars", 0.0))
	var have := float(save.play.get("energy", 0)) - 1.0 + TimeKeeper.bar_left(save)
	if have < bars:
		return {"ok": false, "reason": "energy", "outcome": ""}
	TimeKeeper.spend(save, bars)
	save.play.level = other(current(save, place))
	var moved := TimeKeeper.advance(save, float(cost.get("minutes", 0)))
	return {"ok": true, "reason": "", "outcome": str(moved.get("outcome", ""))}


## The level a road from `place` to `neighbor` leaves from (and a road from
## `neighbor` arrives at): Waterfall's Upper Docks for Tolerideme and
## Wingarest, the Lower Docks for the rest. "" at a place with no levels.
static func side(place: String, neighbor: String) -> String:
	var lv := of(place)
	if lv.is_empty():
		return ""
	return str(lv.get("from", {}).get(neighbor, lv.get("default", "lower")))


## Where a trip goes up or down a place's cliff on the way (World Lore Q&A ›
## Travel, T9 and Q12; Deovandski, 2026-12-22: "Yes on this, with the stairs
## taking longer and costing energy"): at the start, when the road leaves
## from the other level than the one he's on, and at a place he passes
## through, when the road out leaves from the other level than the road in
## arrived at. [{"place", "to" (the level he goes to)}]; a trip that ends at
## the place changes nothing (he arrives where his road does).
static func crossings(save: Dictionary, trip: Dictionary) -> Array:
	var out := []
	var legs: Array = trip.get("legs", [])
	if legs.is_empty():
		return out
	var start := str(trip.get("from", ""))
	if has_levels(start):
		var leave := side(start, str(legs[0].to))
		if current(save, start) != leave:
			out.append({"place": start, "to": leave})
	for i in range(legs.size() - 1):
		var at := str(legs[i].to)
		if not has_levels(at):
			continue
		var came := side(at, str(legs[i].from))
		var goes := side(at, str(legs[i + 1].to))
		if came != goes:
			out.append({"place": at, "to": goes})
	return out


## The elevators' fares for a trip's crossings: his fare and his fish as
## goods at each (without a game under way, the person's fare alone).
static func crossing_fares(save: Dictionary, trip: Dictionary) -> int:
	var total := 0
	for c in crossings(save, trip):
		if save.has("play"):
			total += fare(save, str(c.place))
		else:
			total += int(of(str(c.place)).get("elevator", {}).get("pearls", 20))
	return total


## The Cliff Walk on foot for a trip's crossings: {"minutes", "bars"}, about
## 4 hours and 3 bars for each climb up, 2.5 hours and a bar down.
static func crossing_walk(save: Dictionary, trip: Dictionary) -> Dictionary:
	var minutes := 0.0
	var bars := 0.0
	for c in crossings(save, trip):
		var way := "up" if str(c.to) == "upper" else "down"
		var cost: Dictionary = of(str(c.place)).get("walk", {}).get(way, {})
		minutes += float(cost.get("minutes", 0))
		bars += float(cost.get("bars", 0.0))
	return {"minutes": minutes, "bars": bars}
