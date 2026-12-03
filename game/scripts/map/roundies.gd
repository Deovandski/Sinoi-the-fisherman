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
	return maxi(int(config().get("gifts_per_visit", 3)) - int(visit(save, place).given), 0)


## The chance a fish worth `value` pearls brings a trinket back.
static func payback_chance(value: int) -> float:
	var p: Dictionary = config().get("payback", {})
	return minf(float(p.get("base", 0.3)) + value * float(p.get("per_pearl", 0.025)), float(p.get("max", 0.95)))


static func trinkets() -> Array:
	return config().get("trinkets", [])


static func trinket(id: String) -> Dictionary:
	for t in trinkets():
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


## Gives the Roundie at Sinoi's place one fish (its catch data from the
## backpack: "value" is what it was worth). Returns {"ok", "trinket"} (""
## when it just eats it happily). The caller takes the fish out of the bag.
static func give(save: Dictionary, catch_data: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var place := str(save.get("location", ""))
	if not here(save, place) or gifts_left(save, place) <= 0:
		return {"ok": false, "trinket": ""}
	visit(save, place).given = int(visit(save, place).given) + 1
	Achievements.count(save, "roundie_fed")
	var value := int(catch_data.get("value", 0))
	if rng.randf() >= payback_chance(value):
		return {"ok": true, "trinket": ""}
	var id := pick_trinket(value, rng)
	var mine: Dictionary = save.play.get("trinkets", {})
	mine[id] = int(mine.get(id, 0)) + 1
	save.play["trinkets"] = mine
	Achievements.add_to_set(save, "trinkets", id)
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
