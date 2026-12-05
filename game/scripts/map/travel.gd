class_name Travel
extends RefCounted
## Travel on the world map by circles (issue #47; docs/white-paper/09-world-map.md).
##
## data/routes.json is generated from the Vraki West March campaign's route
## table (tools/world_map.py): each road and sea lane with how many circles it
## takes. A trip takes the fewest circles between two places, adding up legs
## through towns; the same search as the Vraki website's travel planner
## (site/js/map.js there). data/places.json says where each place is on the
## map, where a new game starts, and the flat price per circle.
##
##   var trip := Travel.find("Sanbi", "Deltacross")   # {"circles": 13, "legs": [...]}
##   var price := Travel.price(trip)                   # pearls

const ROUTES := "res://data/routes.json"
const PLACES := "res://data/places.json"

static var _routes: Array = []
static var _places: Array = []
static var _travel := {}
static var _kingdoms := {}


static func _load() -> void:
	if not _routes.is_empty():
		return
	var r := _read(ROUTES)
	_routes = r.get("routes", [])
	var p := _read(PLACES)
	_places = p.get("places", [])
	_travel = p.get("travel", {})
	_kingdoms = p.get("kingdoms", {})


static func routes() -> Array:
	_load()
	return _routes


## Where a road or lane runs on the map (issue #251): its towns and circles,
## as fractions of the map, from `from` to `to` (turned round when the route
## is listed the other way). Empty when it has no traced path.
static func path(from: String, to: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for r in routes():
		var forward: bool = str(r.from) == from and str(r.to) == to
		if not forward and not (str(r.from) == to and str(r.to) == from):
			continue
		for p in r.get("path", []):
			out.append(Vector2(float(p[0]), float(p[1])))
		if not forward:
			out.reverse()
		break
	return out


static func places() -> Array:
	_load()
	return _places


static func place(id: String) -> Dictionary:
	for p in places():
		if str(p.id) == id:
			return p
	return {}


## Where a new game starts.
static func start() -> String:
	_load()
	return str(_travel.get("start", "Sanbi"))


static func pearls_per_circle() -> int:
	_load()
	return int(_travel.get("pearls_per_circle", 5))


## A kingdom's colour (its name on the map), from the Forway logo's colour
## wheel; transparent for a place that isn't one of the four kingdoms.
static func kingdom_color(id: String) -> Color:
	_load()
	var hex := str(_kingdoms.get(id, ""))
	return Color(hex) if hex != "" else Color(0, 0, 0, 0)


## Places Sinoi never goes to or through: Hifuna, too dangerous (issue
## #131); Fuhrair and Old Fuhrair, too cold; Gandew and Sundeath, too hot
## (issue #200).
static func off_limits(id: String) -> bool:
	return off_limits_why(id) != ""


## Why Sinoi won't go to `id`: "danger", "cold" or "hot"; "" if he will.
static func off_limits_why(id: String) -> String:
	_load()
	var all: Variant = _travel.get("off_limits", {})
	if typeof(all) == TYPE_ARRAY:
		return "danger" if (all as Array).has(id) else ""
	return str((all as Dictionary).get(id, ""))


## The line that says why, for the map.
static func off_limits_text(id: String) -> String:
	match off_limits_why(id):
		"cold":
			return TranslationServer.translate("Too cold for Sinoi. He'll never go there.")
		"hot":
			return TranslationServer.translate("Too hot for Sinoi. He'll never go there.")
	return TranslationServer.translate("Too dangerous for Sinoi. He'll never go there.")


## The fewest circles from `from` to `to`: {"from", "to", "circles",
## "legs": [{"from", "to", "circles"}]}, or {} if no road or lane joins them
## (or `to` is off limits; routes never pass through an off-limits place).
static func find(from: String, to: String) -> Dictionary:
	if from == to or place(from).is_empty() or place(to).is_empty() or off_limits(to):
		return {}
	var dist := {from: 0}
	var prev := {}
	var done := {}
	while true:
		var u := ""
		for k in dist:
			if not done.has(k) and (u == "" or int(dist[k]) < int(dist[u])):
				u = k
		if u == "" or u == to:
			break
		done[u] = true
		for r in routes():
			var v := str(r.to) if str(r.from) == u else (str(r.from) if str(r.to) == u else "")
			if v == "" or done.has(v) or off_limits(v):
				continue
			var d := int(dist[u]) + int(r.circles)
			if not dist.has(v) or d < int(dist[v]):
				dist[v] = d
				prev[v] = [u, int(r.circles)]
	if not dist.has(to):
		return {}
	var legs := []
	var v := to
	while v != from:
		legs.push_front({"from": prev[v][0], "to": v, "circles": prev[v][1]})
		v = prev[v][0]
	return {"from": from, "to": to, "circles": int(dist[to]), "legs": legs}


## What a trip costs: each leg's circles at its price per circle (3 on a
## main road, 5 elsewhere; issue #260).
static func price(trip: Dictionary) -> int:
	var total := 0
	for leg in trip.get("legs", []):
		total += int(leg.circles) * pearls_per_circle_on(str(leg.from), str(leg.to))
	return total


## The ways to travel (issue #279): "walk", "wagon", "escort".
const WAYS := ["walk", "wagon", "escort"]


## A way's numbers (places.json travel.ways): {fare, per_circle, encounter_cut, night}.
static func way(id: String) -> Dictionary:
	_load()
	return _travel.get("ways", {}).get(id, {"fare": 1.0})


## What the trip costs Sinoi going `way_id`: the fare times his Egua's cut
## (eguas.json) times the way's, plus the way's per-circle extra (an escort's
## pay). Issue #279.
static func price_for(save: Dictionary, trip: Dictionary, way_id := "walk") -> int:
	var w := way(way_id)
	var fare := price(trip) * Egua.fare_factor(save) * float(w.get("fare", 1.0))
	return roundi(fare) + int(w.get("per_circle", 0)) * int(trip.get("circles", 0))


## The chance of an encounter is cut by this much on this way (the wagon's
## guards) and with an Egua (it's faster).
static func encounter_cut(save: Dictionary, way_id := "walk") -> float:
	return float(way(way_id).get("encounter_cut", 0.0)) + Egua.encounter_cut(save)


## True for the roads between the kingdoms ("main_roads" in places.json):
## cheaper, with a campfire and a road inn at every circle.
static func is_main_road(a: String, b: String) -> bool:
	_load()
	for r in _travel.get("main_roads", []):
		if (str(r[0]) == a and str(r[1]) == b) or (str(r[0]) == b and str(r[1]) == a):
			return true
	return false


## The price of a circle on the road from `a` to `b`.
static func pearls_per_circle_on(a: String, b: String) -> int:
	_load()
	return int(_travel.get("main_road_pearls", 3)) if is_main_road(a, b) else pearls_per_circle()


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	var data: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	return data if typeof(data) == TYPE_DICTIONARY else {}


## Travels to `to` from the save's current place, paying the price from its
## pearls: {"ok": true, "trip": ...} or {"ok": false, "reason": "no_route" |
## "here" | "pearls" | "off_limits", "trip": ...}. Changes `save`
## (SaveManager.data) only when ok.
static func go(save: Dictionary, to: String, way_id := "walk") -> Dictionary:
	var here := str(save.get("location", start()))
	if here == to:
		return {"ok": false, "reason": "here", "trip": {}}
	if off_limits(to):
		return {"ok": false, "reason": "off_limits", "trip": {}}
	var trip := find(here, to)
	if trip.is_empty():
		return {"ok": false, "reason": "no_route", "trip": {}}
	var cost := price_for(save, trip, way_id)
	if int(save.get("pearls", 0)) < cost:
		return {"ok": false, "reason": "pearls", "trip": trip}
	save["pearls"] = int(save.get("pearls", 0)) - cost
	save["location"] = to
	Achievements.count(save, "circles", int(trip.circles))
	Achievements.add_to_set(save, "places", to)
	return {"ok": true, "trip": trip}


## Where Sinoi can fish at a place: [{kind, spot}], kind = shore, lake, river
## or ocean; spot = the spots.json background it uses (issue #58).
static func fishing(id: String) -> Array:
	return place(id).get("fishing", [])


const KINDS := ["shore", "lake", "river", "ocean"]


## "Shore", "Lake"... translated.
static func kind_name(kind: String) -> String:
	match kind:
		"shore":
			return TranslationServer.translate("Shore")
		"lake":
			return TranslationServer.translate("Lake")
		"river":
			return TranslationServer.translate("River")
		"ocean":
			return TranslationServer.translate("Ocean")
	return kind.capitalize()

