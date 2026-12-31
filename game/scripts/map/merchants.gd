class_name Merchants
extends RefCounted
## Merchant friendship and free rides (issue #282). Every pearl of fish sold
## at a place's market is a point with its merchants; points make hearts, as
## in Stardew Valley, and hearts make a free ride likelier:
## - in town, each new day, Sinoi may overhear merchants heading to a
##   neighbouring place, with room on their wagon (roll_town);
## - on the road, the travelling merchants' campfire may offer him the rest of
##   the way (campfire_offer).
## A ride is the "merchant" way (Travel.ways_for). Numbers: merchants.json.
## The save keeps play.hearts ({place: points}) and play.offer ({at, day, to}
## or {}), plus play.offer_rolled (the place and day last rolled).
##
##   Merchants.add_sale(save, "Sanbi", 40)   # -> hearts gained
##   Merchants.hearts(save, "Sanbi")         # 0..10
##   Merchants.roll_town(save)               # -> today's offer or {}

const DATA := "res://data/merchants.json"

static var _config: Dictionary


static func config() -> Dictionary:
	if _config.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_config = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _config


static func max_hearts() -> int:
	return int(config().get("max_hearts", 10))


static func points_per_heart() -> int:
	return maxi(int(config().get("points_per_heart", 100)), 1)


static func points(save: Dictionary, place: String) -> int:
	return int(save.get("play", {}).get("hearts", {}).get(place, 0))


## Hearts with `place`'s merchants, 0..max_hearts().
static func hearts(save: Dictionary, place: String) -> int:
	return mini(points(save, place) / points_per_heart(), max_hearts())


## How far into the next heart, 0..1 (1 at the most hearts).
static func progress(save: Dictionary, place: String) -> float:
	if hearts(save, place) >= max_hearts():
		return 1.0
	return float(points(save, place) % points_per_heart()) / points_per_heart()


## Fish worth `pearls` sold at `place`: points with its merchants. Returns
## how many hearts that filled.
static func add_sale(save: Dictionary, place: String, pearls: int) -> int:
	if pearls <= 0 or place == "":
		return 0
	var before := hearts(save, place)
	if not save.play.has("hearts") or typeof(save.play.hearts) != TYPE_DICTIONARY:
		save.play.hearts = {}
	save.play.hearts[place] = points(save, place) + pearls
	return hearts(save, place) - before


## The places whose merchants Sinoi can befriend (every market), A to Z.
static func places() -> Array:
	var out := []
	for p in Travel.places():
		var id := str(p.id)
		if Market.has_market(id) and not Travel.off_limits(id):
			out.append(id)
	out.sort_custom(func(a, b): return str(Travel.place(a).get("name", a)).naturalnocasecmp_to(str(Travel.place(b).get("name", b))) < 0)
	return out


## How far into the next heart, as a word's key (issue #462: hints, not
## numbers): "begun", "halfway", "almost", "any_sale" or "full".
static func next_hint(save: Dictionary, place: String) -> String:
	if hearts(save, place) >= max_hearts():
		return "full"
	return ["begun", "halfway", "almost", "any_sale"][_band(progress(save, place), "next")]


## How often `place`'s merchants offer a free ride, as a word's key (issue
## #462): "rare", "sometimes", "often" or "very_often".
static func ride_hint(save: Dictionary, place: String) -> String:
	return ["rare", "sometimes", "often", "very_often"][_band(town_chance(save, place), "rides")]


static func _band(value: float, which: String) -> int:
	var cuts: Array = config().get("hints", {}).get(which, [])
	var band := 0
	for cut in cuts:
		if value >= float(cut):
			band += 1
	return mini(band, 3)


## The chance of a free ride offered in `place`'s tavern on a given day.
static func town_chance(save: Dictionary, place: String) -> float:
	var t: Dictionary = config().get("town", {})
	return float(t.get("chance", 0.05)) + float(t.get("per_heart", 0.03)) * hearts(save, place)


## The chance that the travelling merchants' campfire offers the rest of the
## way to `to`.
static func campfire_chance(save: Dictionary, to: String) -> float:
	var c: Dictionary = config().get("campfire", {})
	return float(c.get("chance", 0.2)) + float(c.get("per_heart", 0.03)) * hearts(save, to)


## Where merchants in `place` may be heading: the places one road or lane
## away that Sinoi can go to (never one off the road: no trade there; and never
## Cruro, where they seldom go, #1175).
static func destinations(place: String) -> Array:
	var out := []
	for r in Travel.routes():
		var other := str(r.to) if str(r.from) == place else (str(r.from) if str(r.to) == place else "")
		if other != "" and not Travel.off_limits(other) and Travel.closed_road(place, other) == "" and not Travel.boats_only().has(place) and not Travel.boats_only().has(other) and not Travel.ends_early(place, other) and not out.has(other):
			out.append(other)
	out.sort()
	return out


## Rolls today's offer in town, once per place and day: {"at", "day", "to"},
## kept in play.offer, or {} (no offer, already rolled, or on the road). Like
## the weather, the roll comes from the place and the day, so reloading
## changes nothing.
static func roll_town(save: Dictionary) -> Dictionary:
	var play: Dictionary = save.get("play", {})
	if not play.get("journey", {}).is_empty():
		return {}
	var place := str(save.get("location", ""))
	var day := int(play.get("day", 1))
	var key := "%s|%d" % [place, day]
	if str(play.get("offer_rolled", "")) == key:
		return {}
	play.offer_rolled = key
	var to := town_offer(save, place, day)
	if to == "":
		return {}
	play.offer = {"at": place, "day": day, "to": to}
	return play.offer


## Where the merchants in `place` offer to take him on `day`, or "".
static func town_offer(save: Dictionary, place: String, day: int) -> String:
	if place == "" or Travel.place(place).is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("merchant-ride|%s|%d" % [place, day])
	if rng.randf() >= town_chance(save, place):
		return ""
	var to := destinations(place)
	return "" if to.is_empty() else str(to[rng.randi_range(0, to.size() - 1)])


## True when merchants have offered to take him to `to` today, from here.
static func offer_for(save: Dictionary, to: String) -> bool:
	var o: Dictionary = save.get("play", {}).get("offer", {})
	return not o.is_empty() and str(o.get("to", "")) == to \
		and str(o.get("at", "")) == str(save.get("location", "")) \
		and int(o.get("day", -1)) == int(save.get("play", {}).get("day", 1))


## Today's offer from here, or {}.
static func offer(save: Dictionary) -> Dictionary:
	var o: Dictionary = save.get("play", {}).get("offer", {})
	return o if not o.is_empty() and offer_for(save, str(o.get("to", ""))) else {}


## The offer is used up (he took the ride).
static func use_offer(save: Dictionary) -> void:
	save.play.offer = {}


## True when the travelling merchants' campfire after circle `i` offers him
## the rest of the way to `to` (rolled from the day and the circle).
static func campfire_offer(save: Dictionary, to: String, day: int, i: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("merchant-campfire|%s|%d|%d" % [to, day, i])
	return rng.randf() < campfire_chance(save, to)
