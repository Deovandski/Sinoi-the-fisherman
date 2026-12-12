class_name CatchLog
extends RefCounted
## The catch log (`catches` in the save) stays short (#636): the newest
## KEEP catches are kept whole, and older ones are rolled into each day's
## totals (`catch_days`, the shape DayLog.days() gives) and a count
## (`catches_rolled`). The calendar, the journal's first day and the home
## screen's count still add up; only an old day's catch-by-catch list goes.
## Every save is written after a catch, so a log that only grew made a long
## game's saves slower and slower (10,000 catches: 2.3 MB and about 70 ms).

const KEEP := 1000
## Rolled a hundred at a time, so most catches roll nothing.
const SLACK := 100


## Adds a catch to the log, rolling the oldest ones into the days' totals once
## there are too many.
static func add(save: Dictionary, entry: Dictionary) -> void:
	if typeof(save.get("catches")) != TYPE_ARRAY:
		save["catches"] = []
	(save.catches as Array).append(entry)
	if (save.catches as Array).size() > KEEP + SLACK:
		roll(save, KEEP)


## Rolls all but the newest `keep` catches into `catch_days` and `catches_rolled`.
static func roll(save: Dictionary, keep := KEEP) -> void:
	var entries: Array = save.get("catches", [])
	var n := entries.size() - keep
	if n <= 0:
		return
	if typeof(save.get("catch_days")) != TYPE_DICTIONARY:
		save["catch_days"] = {}
	var days: Dictionary = save.catch_days
	for i in n:
		var c = entries[i]
		if c is Dictionary and c.has("day"):
			_count(days, c)
	save["catches_rolled"] = int(save.get("catches_rolled", 0)) + n
	save["catches"] = entries.slice(n)


## Every catch ever made in this game, rolled or not.
static func total(save: Dictionary) -> int:
	return (save.get("catches", []) as Array).size() + int(save.get("catches_rolled", 0))


## A game over (or a ready-made save) empties the log and its totals.
static func clear(save: Dictionary) -> void:
	save["catches"] = []
	save["catch_days"] = {}
	save["catches_rolled"] = 0


## The first game day `fish` was caught on, rolled days included; -1 if none.
static func first_day(save: Dictionary, fish: String) -> int:
	var first := Journal.first_day(save.get("catches", []), fish)
	var days = save.get("catch_days", {})
	if days is Dictionary:
		for key in days:
			var d = days[key]
			if d is Dictionary and (d.get("fish", {}) as Dictionary).has(fish):
				var day := int(key)
				if first < 0 or day < first:
					first = day
	return first


## Adds one catch to the days' totals (a key per day, as text: JSON's keys are).
static func _count(days: Dictionary, c: Dictionary) -> void:
	var key := str(int(c.day))
	var d: Dictionary = days.get(key, {"count": 0, "fish": {}, "places": [], "night": 0})
	d.count = int(d.get("count", 0)) + 1
	var fish: Dictionary = d.get("fish", {})
	var id := str(c.get("fish", ""))
	fish[id] = int(fish.get(id, 0)) + 1
	d.fish = fish
	var places: Array = d.get("places", [])
	var place := str(c.get("place", ""))
	if place != "" and not places.has(place):
		places.append(place)
	d.places = places
	if bool(c.get("night", false)):
		d.night = int(d.get("night", 0)) + 1
	days[key] = d
