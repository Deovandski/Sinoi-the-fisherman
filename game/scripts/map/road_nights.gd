class_name RoadNights
extends RefCounted
## Nights between towns (issue #260; Deovandski, 2026-12-04: "1 circle = 1
## night", "add campfires and more inns on main roads … On other routes have
## inns every other circle. Also on the road only a few inns are of higher
## quality and they are a bit more expensive compared to city ones").
## After every circle Sinoi sleeps at one of:
## - a campfire: free, on every road on land (Deovandski, 2026-12-13, #783:
##   "standardize campfire always available and remove Rough as option");
## - a road inn: only where the World Lore names one (inns.json "road" ›
##   "names"; Deovandski, 2026-12-13, #806: "remove the inns as an option if
##   there is no name attached to them"); mostly pearl inns, a few amethyst
##   or aquamarine at a markup. (Before #806 one stood at every circle of a
##   main road and every other circle elsewhere.)
## - the travelling merchants' campfire, when that event invited him: free,
##   as good as an amethyst inn;
## - on deck, out at sea (issue #282: no inns, campfires or camps there),
##   circle by circle (#994: the lore map's water circles); a road inn the
##   World Lore names on the water is a harbour stop the boat calls at.
## Off the road (Aldemeri) he always sleeps outside.
## A private or merchant's wagon (or boat) gives him a bunk every night, the
## Shared Boat one on the water (#1140), and
## on a merchant's ride road inns cost less (Travel.inn_share).
## Where the road inns stand never changes, whichever way he walks the road.
## Numbers: inns.json "road".
##
##   RoadNights.options(save, trip, i)   # [{"id", "price"(, "name")}] after circle i
##   RoadNights.sleep(save, "campfire", 0)

const ROUGH := Inn.ROUGH
const CAMPFIRE := Inn.CAMPFIRE
const MERCHANTS := Inn.MERCHANTS
const DECK := Inn.DECK


## The road inn at circle `k` (0-based, counted from `a`) of the road from
## `a` to `b`: an inn tier id, or "" for none.
static func inn_on(a: String, b: String, k: int) -> String:
	var r := _route(a, b)
	if r.is_empty():
		return ""
	var n := int(r.circles)
	var ck := k if str(r.from) == a else n - 1 - k   # counted the way routes.json lists the road
	if ck < 0 or ck >= n:
		return ""
	# Only an inn the World Lore names (#806).
	if _named(str(r.from), str(r.to), ck) == "":
		return ""
	var road := Inn.road()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("road-inn|%s|%s|%d" % [str(r.from), str(r.to), ck])
	var x := rng.randf()
	var better: Dictionary = road.get("better", {})
	# The best tiers first: aquamarine's chance, then amethyst's.
	var tiers: Array = (Inn.config().get("tiers", []) as Array).map(func(t): return str(t.id))
	tiers.reverse()
	for t in tiers:
		var p := float(better.get(t, 0.0))
		if x < p:
			return t
		x -= p
	return "pearl"


## The World Lore's name for the road inn at circle `k` (counted from `a`)
## of the road from `a` to `b` (inns.json "road" › "names", issue #360), or
## "" when it has none.
static func name_on(a: String, b: String, k: int) -> String:
	var r := _route(a, b)
	if r.is_empty():
		return ""
	var ck := k if str(r.from) == a else int(r.circles) - 1 - k
	return _named(str(r.from), str(r.to), ck)


static func _named(from: String, to: String, ck: int) -> String:
	for n in Inn.road().get("names", []):
		if str(n.from) == from and str(n.to) == to and int(n.k) == ck:
			return str(n.name)
	return ""


## The road inn's lore name after circle `i` of `trip`, or "".
static func name_at(trip: Dictionary, i: int) -> String:
	var leg := RoadEvents.leg_at(trip, i)
	return "" if leg.is_empty() else name_on(str(leg.from), str(leg.to), int(leg.k))


## The road inn after circle `i` of `trip`.
static func inn_at(trip: Dictionary, i: int) -> String:
	var leg := RoadEvents.leg_at(trip, i)
	return "" if leg.is_empty() else inn_on(str(leg.from), str(leg.to), int(leg.k))


## What a night at a road inn of tier `id` costs: the city price, times the
## markup for the better ones.
static func price(id: String) -> int:
	var p := Inn.price(id)
	return p if id == "pearl" else roundi(p * float(Inn.road().get("markup", 1.5)))


## Tonight's choices after circle `i` of `trip`, best first: [{"id", "price"}].
## `camp` is "merchants" when that event invited him tonight. `save` adds his
## best camp from the backpack (issue #279) and the way's bunk (issue #282);
## out at sea there's only the bunk or the deck.
static func options(trip: Dictionary, i: int, camp := "", save := {}, way_id := Travel.DEFAULT_WAY) -> Array:
	var out := []
	var leg := RoadEvents.leg_at(trip, i)
	var at_sea := not leg.is_empty() and Travel.water_on(str(leg.from), str(leg.to), int(leg.k), str(leg.get("via", "")))
	var off_road := not leg.is_empty() and bool(RoadEvents.ground(leg).get("off_road", false))   # no wagon gets there
	# The merchants' campfire: after meeting them on the road, or every night
	# of a merchant's ride when he has no bunk (with his own Egua): he sleeps
	# with the merchants the whole way (#630).
	if (camp == MERCHANTS or (way_id == "merchant" and not Travel.has_bunk(save, way_id))) and not at_sea:
		out.append({"id": MERCHANTS, "price": 0})
	if Travel.has_bunk(save, way_id, at_sea) and not off_road:
		out.append({"id": Inn.WAGON, "price": 0})
	var inn := inn_at(trip, i)
	if at_sea:
		out.append({"id": DECK, "price": 0})
		if inn == "":
			return out
	if inn != "":
		var o := {"id": inn, "price": roundi(price(inn) * Travel.inn_share(way_id))}
		var lore := name_at(trip, i)
		if lore != "":
			o["name"] = lore
		out.append(o)
	if at_sea:   # a harbour stop: the inn ashore, or the deck (#994)
		return out
	# A campfire on every road on land, so his camp is always pitched by one;
	# rough is no longer a road night (#783).
	if not save.is_empty():
		var best := Gear.best_camp(Bags.backpack(save.play))
		if not best.is_empty():
			out.append({"id": Inn.CAMP + str(best.id) + Inn.FIRE, "price": 0})
	out.append({"id": CAMPFIRE, "price": 0})
	return out


## True when tonight has a road inn among `options`: only then does the
## night's card ask (#783; Deovandski: "If there is no inn on a given
## circle, it auto selected campfire and moves on. Like it does bunk").
static func has_inn(options: Array) -> bool:
	return options.any(func(o): return kind(str(o.id)) == "inn")


## What kind of night an option is ("tent", "inn", or its own id), for
## remembering it.
static func kind(id: String) -> String:
	if id.begins_with(Inn.CAMP):
		return "tent"
	return id if id in [MERCHANTS, CAMPFIRE, ROUGH, Inn.WAGON, DECK] else "inn"


## Tonight's pick on a way whose nights pick themselves (#624, Travel.
## auto_nights): the bunk on board (the Private Wagon or Boat, a merchant's
## wagon or boat), or the merchants' campfire on a merchant's ride (#630);
## otherwise, riding with an escort, the best free night: his own camp (by a
## fire when there is one), a campfire, the deck at sea, or rough. Riding with
## an escort asks instead wherever there's an inn (#630; Deovandski: "For
## Ride with escort, have it only be auto option if there is no inn
## available"): {} then.
static func auto_night(options: Array, save: Dictionary, way_id := "") -> Dictionary:
	for o in options:
		if str(o.id) == Inn.WAGON or str(o.id) == MERCHANTS:
			return o
	if Travel.asks_at_inns(way_id):
		for o in options:
			if kind(str(o.id)) == "inn":
				return {}
	var best := {}
	var rank := 99
	for o in options:
		var id := str(o.id)
		var r := 99
		if id.begins_with(Inn.CAMP):
			r = 0 if id.ends_with(Inn.FIRE) else 1
		elif id == MERCHANTS:
			r = 0
		elif id == CAMPFIRE:
			r = 2
		elif id == DECK:
			r = 3
		elif id == ROUGH:
			r = 4
		if r < rank:
			rank = r
			best = o
	return best


## Sleeps the night (see Inn.sleep_as).
static func sleep(save: Dictionary, id: String, cost: int) -> String:
	return Inn.sleep_as(save, id, cost)


## Every road inn on the map: [{"from", "to", "k", "tier", "main", "name"}] (for
## Debug › Inns).
static func all() -> Array:
	var out := []
	for r in Travel.routes():
		for k in int(r.circles):
			var t := inn_on(str(r.from), str(r.to), k)
			if t != "":
				out.append({"from": str(r.from), "to": str(r.to), "k": k, "tier": t, "main": Travel.is_main_road(str(r.from), str(r.to)), "name": _named(str(r.from), str(r.to), k)})
	return out


static func _route(a: String, b: String) -> Dictionary:
	for r in Travel.routes():
		if (str(r.from) == a and str(r.to) == b) or (str(r.from) == b and str(r.to) == a):
			return r
	return {}
