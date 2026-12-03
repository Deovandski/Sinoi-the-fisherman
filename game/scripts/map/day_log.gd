class_name DayLog
extends RefCounted
## The calendar's view of the catch log (issue #146): trip catches carry the
## game day they were caught on (`day`, save v22). Fish-test catches and
## catches from older saves have no day and aren't on the calendar.


## Every day with catches: {day: {"count", "fish": {id: n}, "places": [..],
## "night": n}}.
static func days(save: Dictionary) -> Dictionary:
	var out := {}
	for c in save.get("catches", []):
		if not (c is Dictionary) or not c.has("day"):
			continue
		var day := int(c.day)
		var d: Dictionary = out.get(day, {"count": 0, "fish": {}, "places": [], "night": 0})
		d.count = int(d.count) + 1
		var id := str(c.get("fish", ""))
		d.fish[id] = int(d.fish.get(id, 0)) + 1
		var place := str(c.get("place", ""))
		if place != "" and not d.places.has(place):
			d.places.append(place)
		if bool(c.get("night", false)):
			d.night = int(d.night) + 1
		out[day] = d
	return out


## The catches made on one game day, in the order they were caught.
static func on(save: Dictionary, day: int) -> Array:
	return save.get("catches", []).filter(func(c): return c is Dictionary and c.has("day") and int(c.day) == day)


## Where Sinoi fished on a day (its first catch), else "".
static func place_on(save: Dictionary, day: int) -> String:
	var list := on(save, day)
	return str(list[0].get("place", "")) if not list.is_empty() else ""
