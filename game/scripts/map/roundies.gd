class_name Roundies
extends RefCounted
## White Roundies (issue #161; data/roundies.json): in winter a White Roundie
## may be on the shore at Freeish, or sometimes Sanbi. Sinoi can give it fish
## from his backpack; the better the fish, the likelier it pays him back with
## a trinket (World Lore: "the better the meat, the higher chances they will
## try to payback the goodness"). Trinkets are kept (play.trinkets) and sell
## at markets. Pure functions on the save, like Trip and Market.
##
##   Roundies.here(save, "Sanbi")            # is one on the shore today?
##   var got := Roundies.give(save, catch_data, rng)   # {"trinket": id or ""}
##   Roundies.sell(save, "winga_feather")     # pearls kept
##   Roundies.festival_on(day)                # the White Roundie festival (issue #164)
##   Roundies.understood(save, place)         # won Roundie Trade on this visit (issue #756)
##   Roundies.due_notice(save)                # a heads-up to show today, or {}

const PATH := "res://data/roundies.json"

static var _data := {}


static func config() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


static func _day(save: Dictionary) -> int:
	return int(save.get("play", {}).get("day", 1))


## Is a White Roundie on the shore at `place` today? Only in winter, and the
## same all day (seeded by the day and the place).
static func here(save: Dictionary, place: String) -> bool:
	var day := _day(save)
	if Seasons.of(day) != "winter":
		return false
	if festival_on(day) and place == festival_place():
		return true   # the festival: always one on the shore
	var chance := float(config().get("visits", {}).get(place, 0.0))
	if chance <= 0.0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("roundie|%d|%s" % [day, place])
	return rng.randf() < chance


## Today's visit at a place: {"day", "place", "given"} (a fresh one if the
## saved one is from another day or place).
static func visit(save: Dictionary, place: String) -> Dictionary:
	var play: Dictionary = save.play
	var v: Dictionary = play.get("roundie", {})
	if int(v.get("day", 0)) != _day(save) or str(v.get("place", "")) != place:
		v = {"day": _day(save), "place": place, "given": 0}
		play["roundie"] = v
	return v


static func gifts_left(save: Dictionary, place: String) -> int:
	var per_visit := int(config().get("gifts_per_visit", 3))
	if festival_on(_day(save)) and place == festival_place():
		per_visit = int(_festival().get("gifts_per_visit", per_visit))
	return maxi(per_visit - int(visit(save, place).given), 0)


## The chance a fish worth `value` pearls brings a trinket back (more during
## the festival).
static func payback_chance(value: int, festival := false) -> float:
	var p: Dictionary = config().get("payback", {})
	var bonus := float(_festival().get("payback_bonus", 0.0)) if festival else 0.0
	return minf(float(p.get("base", 0.3)) + bonus + value * float(p.get("per_pearl", 0.025)), float(p.get("max", 0.95)))


static func trinkets() -> Array:
	return config().get("trinkets", [])


## Everything kept in play.trinkets: the Roundies' trinkets and the Cruros'
## treasures (issue #206). Markets buy them all.
static func keepsakes() -> Array:
	return trinkets() + Barter.treasures()


static func trinket(id: String) -> Dictionary:
	for t in keepsakes():
		if str(t.id) == id:
			return t
	return {}


## Which trinket a fish worth `value` brings: better fish, rarer trinkets.
static func pick_trinket(value: int, rng: RandomNumberGenerator) -> String:
	var weights := []
	var total := 0.0
	for t in trinkets():
		var w := float(t.get("weight", 1)) * (1.0 + value * float(t.get("better_fish", 0.0)))
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return str(trinkets()[i].id)
	return str(trinkets()[-1].id) if not trinkets().is_empty() else ""


## Roundie Trade (issue #756): the numbers for a Roundie that understood
## Sinoi's gestures (data/roundies.json "gestures").
static func _gestures() -> Dictionary:
	return config().get("gestures", {})


## What a fish worth `value` counts as when the Roundie understood him: more,
## so the trinket it brings is rarer.
static func gesture_value(value: int) -> int:
	return int(round(value * float(_gestures().get("value_times", 1.5))))


## Whether Sinoi and the Roundie on this visit understood each other (won
## Roundie Trade): its next payback is likelier and rarer.
static func understood(save: Dictionary, place: String) -> bool:
	return bool(visit(save, place).get("understood", false))


## Whether Sinoi already tried talking with it on this visit (once a visit).
static func talked(save: Dictionary, place: String) -> bool:
	return visit(save, place).has("understood")


static func record_talk(save: Dictionary, place: String, won: bool) -> void:
	visit(save, place)["understood"] = won


## Keeps a trinket: play.trinkets, and the Trinkets achievement's set.
static func keep(save: Dictionary, id: String) -> void:
	var mine: Dictionary = save.play.get("trinkets", {})
	mine[id] = int(mine.get(id, 0)) + 1
	save.play["trinkets"] = mine
	Achievements.add_to_set(save, "trinkets", id)


## The roll for the next fish Sinoi gives at `place` today: the same in every
## game for the day, the place and how many he has given (#636), so loading the
## game again doesn't bring a better thank-you.
static func gift_rng(save: Dictionary, place: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("roundie-gift|%d|%s|%d" % [_day(save), place, int(visit(save, place).given)])
	return rng


## Gives the Roundie at Sinoi's place one fish (its catch data from the
## backpack: "value" is what it was worth). Returns {"ok", "trinket"} (""
## when it just eats it happily). The caller takes the fish out of the bag.
static func give(save: Dictionary, catch_data: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var place := str(save.get("location", ""))
	if not here(save, place) or gifts_left(save, place) <= 0:
		return {"ok": false, "trinket": ""}
	visit(save, place).given = int(visit(save, place).given) + 1
	Achievements.count(save, "roundie_fed")
	var festival := festival_on(_day(save)) and place == festival_place()
	if festival:
		Achievements.count(save, "festival_fed")
	var value := int(catch_data.get("value", 0))
	# Understood (Roundie Trade, #756): likelier, and rarer, for the next fish.
	var bonus := 0.0
	if understood(save, place):
		bonus = float(_gestures().get("payback_bonus", 0.25))
		value = gesture_value(value)
		visit(save, place)["understood"] = false
	if rng.randf() >= minf(payback_chance(value, festival) + bonus, 1.0):
		return {"ok": true, "trinket": ""}
	var id := pick_trinket(value, rng)
	keep(save, id)
	return {"ok": true, "trinket": id}


## Sinoi's trinkets: {id: how many}.
static func owned(save: Dictionary) -> Dictionary:
	return save.get("play", {}).get("trinkets", {})


## Sells one trinket at a market: returns the pearls he keeps (Forway takes
## its share while he owes it), or -1 if he has none.
static func sell(save: Dictionary, id: String) -> int:
	var mine := owned(save)
	if int(mine.get(id, 0)) <= 0:
		return -1
	mine[id] = int(mine[id]) - 1
	if int(mine[id]) <= 0:
		mine.erase(id)
	var price := int(trinket(id).get("pearls", 0))
	var split := Loans.garnish(save, price)
	save.pearls = int(save.get("pearls", 0)) + int(split.kept)
	Achievements.purse(save)
	return int(split.kept)


# --- The White Roundie festival (issue #164) --------------------------------------

static func _festival() -> Dictionary:
	return config().get("festival", {})


static func festival_place() -> String:
	return str(_festival().get("place", "Freeish"))


static func festival_days() -> int:
	return int(_festival().get("days", 5))


## The festival's first game day in `year` (it can be before day 1): the
## first `on` weekday (Forrday) on or after the month's `from` day, when the
## White Roundies have shown up (Deovandski, issue #272).
static func festival_start(year: int) -> int:
	var start := VrakiDate.day_of(year, str(_festival().get("month", "Adrian")), int(_festival().get("from", 1)))
	var on := str(_festival().get("on", ""))
	if on != "" and on in VrakiDate.weekdays():
		for i in VrakiDate.weekdays().size():
			if str(VrakiDate.of(start + i).weekday) == on:
				return start + i
	return start


## Is the festival on, on game day `day`?
static func festival_on(day: int) -> bool:
	var year := int(VrakiDate.of(day).year)
	for y in [year - 1, year]:
		var start := festival_start(y)
		if day >= start and day < start + festival_days():
			return true
	return false


## The first day of the next festival that hasn't ended by `day` (today's,
## if it's on).
static func next_festival(day: int) -> int:
	var year := int(VrakiDate.of(day).year)
	for y in [year - 1, year, year + 1]:
		var start := festival_start(y)
		if day < start + festival_days():
			return start
	return festival_start(year + 1)


## The heads-up to give today, if there's one not given yet: {"key", "days"
## (until it starts), "start"} or {}. Twenty days before, then ten
## (Deovandski); one missed while he was away still shows inside its window.
static func due_notice(save: Dictionary) -> Dictionary:
	var day := _day(save)
	var start := next_festival(day)
	var left := start - day
	if left <= 0:
		return {}
	var seen: Array = save.get("play", {}).get("news_seen", [])
	var marks: Array = (_festival().get("notices", [20, 10]) as Array).duplicate()
	marks.sort()
	# The nearest mark he's within: 10 days out shows the ten-day one.
	for m in marks:
		if left <= int(m):
			var key := "festival|%d|%d" % [start, int(m)]
			return {} if seen.has(key) else {"key": key, "days": left, "start": start}
	return {}


static func mark_seen(save: Dictionary, key: String) -> void:
	var seen: Array = save.play.get("news_seen", [])
	if not seen.has(key):
		seen.append(key)
	save.play["news_seen"] = seen
