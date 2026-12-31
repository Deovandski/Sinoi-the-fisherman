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
## Places are drawn at the foot of their town's drawing (issue #460;
## Deovandski, 2026-12-09: "move all points down ~5px … I want the points to
## appear at the base of the respective simbolic point"): a place's 'foot'
## in places.json, in pixels of the 720 x 360 map (he marked the towns that go
## lower, like Forway), or POINT_DROP pixels down. places.json keeps the lore
## map's own points; only the drawing moves.
const POINT_DROP := 5.0
const FOOT_MAP := Vector2(720, 360)   # the map the feet are measured on

static var _routes: Array = []
static var _factions: Array = []   # the lore map's factions (Sinoi #983)
static var _places: Array = []
static var _travel := {}
static var _kingdoms := {}
static var _looks := {}
## The lands past the map's edge (Sinoi #1002, HusbandOutWorld #439): routes.json
## "edge_lands", from the lore map's places with 'off_map'. Not places he can
## travel to: the map shows them at its edge, and picking one shows why not.
static var _edges: Array = []


static func _load() -> void:
	if not _routes.is_empty():
		return
	var r := _read(ROUTES)
	_routes = r.get("routes", [])
	_looks = r.get("looks", {})
	_factions = r.get("factions", [])
	_edges = r.get("edge_lands", [])
	var p := _read(PLACES)
	_travel = p.get("travel", {})
	_kingdoms = p.get("kingdoms", {})
	# Places the game leaves out (places.json travel.left_out; Deovandski,
	# 2026-12-22: "Remove ForkPoint as a travel option on the map."): not on
	# the map, and their roads are dropped, so no trip goes to or through them.
	var gone: Dictionary = _travel.get("left_out", {})
	_places = (p.get("places", []) as Array).filter(func(pl): return not gone.has(str(pl.id)))
	var through := _pass_through(_routes, gone)
	_routes = _routes.filter(func(rt): return not gone.has(str(rt.from)) and not gone.has(str(rt.to)))
	_routes.append_array(through)


## The roads on through a place the game leaves out (Deovandski, 2026-12-22,
## HusbandOutWorld World Lore Q&A › World Map, M28: the boat from Minala to
## Forway "passes Fork Point without stopping, so it stays 4"): a place left
## out with two roads gets one road joining their other ends, its circles the
## two roads' circles in order, so the trip keeps its length. It names the place
## it passes ("passes") and takes the region of the longer part.
static func _pass_through(all: Array, gone: Dictionary) -> Array:
	var out := []
	for id in gone:
		var mine := all.filter(func(rt): return str(rt.from) == str(id) or str(rt.to) == str(id))
		if mine.size() != 2:
			continue
		var a: Dictionary = _toward(mine[0], str(id), true)
		var b: Dictionary = _toward(mine[1], str(id), false)
		if str(a.from) == str(b.to):
			continue
		var r := {"from": a.from, "to": b.to, "circles": int(a.circles) + int(b.circles),
			"look": "%s, then %s" % [a.get("look", ""), b.get("look", "")], "passes": str(id),
			"region": a.get("region", "") if int(a.circles) >= int(b.circles) else b.get("region", "")}
		if a.get("village", false) or b.get("village", false):
			r.village = true
		var pa: Array = a.get("path", [])
		var pb: Array = b.get("path", [])
		if not pa.is_empty() and not pb.is_empty():
			r.path = pa.slice(0, pa.size() - 1) + pb.slice(1)
		for k in ["looks", "danger", "hash", "factions", "reaches", "water", "lands"]:
			if a.has(k) and b.has(k):
				r[k] = (a[k] as Array) + (b[k] as Array)
		r.zones = _tables(a) + _tables(b)   # the shorter road's circles keep their own table
		out.append(r)
	return out


## The encounter table each circle of road `r` rolls: its zone's, else the road's.
static func _tables(r: Dictionary) -> Array:
	var zones: Array = r.get("zones", [])
	return range(int(r.circles)).map(func(k): return str(zones[k]) if k < zones.size() and str(zones[k]) != "" else str(r.get("region", "")))


## Route `r` turned so that it ends at `id` (`to_it`) or starts there: its
## path and every list kept circle by circle are turned round with it.
static func _toward(r: Dictionary, id: String, to_it: bool) -> Dictionary:
	if (str(r.to) == id) == to_it:
		return r
	var t := r.duplicate(true)
	t.from = r.to
	t.to = r.from
	for k in ["path", "looks", "danger", "hash", "factions", "reaches", "water", "lands", "zones"]:
		if t.has(k):
			(t[k] as Array).reverse()
	return t


static func routes() -> Array:
	_load()
	return _routes


## Whether route `r` is the road from `a` to `b` that passes `via` (issue #987:
## two roads can join the same places, Triangle to Endlessfog by the north or
## by Sandwich; "" is the one without a via): 1 listed that way round, -1 the
## other way, 0 not this road.
static func _ends(r: Dictionary, a: String, b: String, via: String) -> int:
	if str(r.get("via", "")) != via:
		return 0
	if str(r.from) == a and str(r.to) == b:
		return 1
	return -1 if str(r.from) == b and str(r.to) == a else 0


## Where a road or lane runs on the map (issues #251, #456): its first town,
## one point per circle, then its other town, as fractions of the map, from
## `from` to `to` (turned round when the route is listed the other way). The
## circles come from the lore site's map data. Empty when there's no path.
## `via` picks one of two roads between the same places (a leg's "via").
static func path(from: String, to: String, via := "") -> Array[Vector2]:
	var out: Array[Vector2] = []
	for r in routes():
		var way := _ends(r, from, to, via)
		if way == 0:
			continue
		var forward := way == 1
		for p in r.get("path", []):
			out.append(Vector2(float(p[0]), float(p[1])))
		# The towns at its ends, where the map draws them (POINT_DROP); a
		# lane off the map's edge has no town at its far end.
		if not out.is_empty():
			out[0] = point(str(r.from))
			if out.size() >= int(r.circles) + 2:
				out[out.size() - 1] = point(str(r.to))
		if not forward:
			out.reverse()
		break
	return out


## What circle `k` (0-based, in the order he meets them) of the road from
## `from` to `to` holds on the lore map (Sinoi #983, HusbandOutWorld #426):
## {"danger": [bandits, nature], each 1 to 3, "off_road": true past the end of the roads, "hash": its Hash band, 1 Most to
## 5 Rarest (HusbandOutWorld #435, which replaced beasts), "factions": [lore
## ids] whose ground it's on, "reaches": those of them that only reach into it, "lands": the World Lore's land areas it touches
## (issue #999, HusbandOutWorld's habitats.json)} and, on a circle in a zone, "region": the
## table it rolls instead of the road's (the desert's edge). {} when the road has no such data.
static func circle_at(from: String, to: String, k: int, via := "") -> Dictionary:
	for r in routes():
		var way := _ends(r, from, to, via)
		if way == 0:
			continue
		var danger: Array = r.get("danger", [])
		if danger.is_empty():
			return {}
		var n := danger.size()
		var i := clampi(k if way == 1 else n - 1 - k, 0, n - 1)
		var groups: Array = r.get("factions", [])
		var reaches: Array = r.get("reaches", [])   # met there less often (the lore's zones)
		var bands: Array = r.get("hash", [])
		var levels: Array = danger[i]
		if levels.size() == 3:   # [bandits, beasts, nature], before #435
			levels = [levels[0], levels[2]]
		var lands: Array = r.get("lands", [])   # the World Lore's land areas (#999)
		var off: Array = r.get("off_road", [])   # past the end of the roads (Aldemeri)
		var out := {"danger": levels, "off_road": i < off.size() and int(off[i]) == 1, "hash": int(bands[i]) if i < bands.size() else 5, "factions": groups[i] if i < groups.size() else [], "reaches": reaches[i] if i < reaches.size() else [], "lands": lands[i] if i < lands.size() else []}
		# A circle in a zone of the lore map rolls that zone's table, not the road's (routes.json
		# "zones": the desert's edge, HusbandOutWorld M29).
		var zones: Array = r.get("zones", [])
		if i < zones.size() and str(zones[i]) != "":
			out["region"] = str(zones[i])
		return out
	return {}


## The factions on the lore map's Factions layer (routes.json "factions").
static func factions() -> Array:
	_load()
	return _factions


## Where the map draws place `id`, as fractions of the map: its point, moved
## to the foot of the town's drawing (its 'foot', or POINT_DROP down; #460).
static func point(id: String) -> Vector2:
	var p := place(id)
	var foot: Array = p.get("foot", [0.0, POINT_DROP])
	return Vector2(float(p.get("x", 0.5)), float(p.get("y", 0.5))) + Vector2(float(foot[0]), float(foot[1])) / FOOT_MAP


## The circles of the road from `from` to `to` (issue #456), in the order he
## meets them (path points 1 to n: the first is the town, and a lane that runs
## off the map's edge has no town at its end): [{"at": Vector2 (fractions of the map), "color": Color}], one
## per circle the road takes. Empty when the road has no circles on the map.
## `via` picks one of two roads between the same places (a leg's "via").
static func circles(from: String, to: String, via := "") -> Array:
	var out := []
	for r in routes():
		var way := _ends(r, from, to, via)
		if way == 0:
			continue
		var forward := way == 1
		var pts: Array = r.get("path", [])
		var looks: Array = r.get("looks", [])
		var n := int(r.circles)
		if pts.size() < n + 1 or looks.size() != n:   # a lane off the map's edge has no last town
			return out
		for k in n:
			var p: Array = pts[k + 1]
			out.append({"at": Vector2(float(p[0]), float(p[1])), "color": look_color(str(looks[k]))})
		if not forward:
			out.reverse()
		break
	return out


## A circle's colour by its name on the map ("blue", "light blue"), from the
## lore site's colours.
static func look_color(name: String) -> Color:
	_load()
	return Color(str(_looks.get(name, "#575757")))


static func places() -> Array:
	_load()
	return _places


static func place(id: String) -> Dictionary:
	for p in places():
		if str(p.id) == id:
			return p
	return edge_land(id)


## The lands past the map's edge (#1002): [{"id", "name", "toward" (east,
## south, south-west, north-west), "x", "y" (fractions of the map, where the
## lore map writes its name), "nature" (the lore's level, 1 to 3; 0 if none)}].
## Travel.place() finds them too, drawn right on their point (no 'foot'), and
## they're always off limits (Deovandski, 2026-12-22: "let the user pick it,
## but show the \"Too dangerous for Sinoi\" warning"), each for its own reason
## (off_limits_why).
static func edge_lands() -> Array:
	_load()
	return _edges


## One land past the edge, as Travel.place() gives a place, or {}.
static func edge_land(id: String) -> Dictionary:
	for e in edge_lands():
		if str(e.id) == id:
			var out: Dictionary = e.duplicate()
			out["foot"] = [0.0, 0.0]
			out["edge"] = true
			return out
	return {}


static func is_edge(id: String) -> bool:
	return not edge_land(id).is_empty()


## A line on a land past the edge: which way it lies and, when the lore gives
## one, how dangerous its nature is (the lore map's words: Low, Watch out,
## High). A hook, not a summary ("Nudge the lore, don't dump it").
static func edge_text(id: String) -> String:
	var e := edge_land(id)
	if e.is_empty():
		return ""
	var way := ""
	match str(e.get("toward", "")):
		"east":
			way = TranslationServer.translate("A land past the map's edge, to the east.")
		"south":
			way = TranslationServer.translate("A land past the map's edge, to the south.")
		"north-west":
			way = TranslationServer.translate("A land past the map's edge, to the north-west.")
		"south-west":
			way = TranslationServer.translate("A land past the map's edge, to the south-west.")
		_:
			way = TranslationServer.translate("A land past the map's edge.")
	match int(e.get("nature", 0)):
		1:
			way += " " + TranslationServer.translate("Nature there: Low danger.")
		2:
			way += " " + TranslationServer.translate("Nature there: Watch out.")
		3:
			way += " " + TranslationServer.translate("Nature there: High danger.")
	return way


## Where a new game starts.
static func start() -> String:
	_load()
	return str(_travel.get("start", "Sanbi"))


## Where a save that stands at `id` is: `id` itself, or for a place the game
## leaves out (places.json travel.left_out) the place it names, or for one
## it has no entry for at all, where a new game starts.
static func here(id: String) -> String:
	_load()
	var gone: Dictionary = _travel.get("left_out", {})
	if gone.has(id):
		return str(gone[id])
	return id if not place(id).is_empty() else start()


static func pearls_per_circle() -> int:
	_load()
	return int(_travel.get("pearls_per_circle", 5))


## A kingdom's colour (its name on the map), from the Forway logo's colour
## wheel; transparent for a place that isn't one of the four kingdoms.
static func kingdom_color(id: String) -> Color:
	_load()
	var hex := str(_kingdoms.get(id, ""))
	return Color(hex) if hex != "" else Color(0, 0, 0, 0)


## A village (places.json 'kind', issue #710): a market only, no embassy,
## loan shark or tailor, and only the inns its lore names.
static func is_village(id: String) -> bool:
	return str(place(id).get("kind", "")) == "village"


## Places Sinoi never goes to or through (places.json travel.off_limits):
## only the very obvious ones (Deovandski, 2026-12-25: "I want to give more
## free will to the player to control Sinoi with that character only really
## speaking up … on very obvious choices"). The map still lets the player pick
## them, and Sinoi says why not.
static func off_limits(id: String) -> bool:
	return off_limits_why(id) != ""


## Why Sinoi won't go to `id`: "danger", "cold" or "hot"; "" if he will.
static func off_limits_why(id: String) -> String:
	_load()
	# Past the map's edge (#1002) he never goes: "danger" unless the list says otherwise.
	return str((_travel.get("off_limits", {}) as Dictionary).get(id, "danger" if is_edge(id) else ""))


## Energy bars a circle of travel takes (places.json travel.energy_per_circle;
## Deovandski, 2026-12-13, #783: "spend half/bar energy with every travel
## circle"), so where he sleeps on the road matters.
static func energy_per_circle() -> float:
	_load()
	return float(_travel.get("energy_per_circle", 0.5))


## A road Sinoi doesn't take on game day `day` (places.json
## travel.closed_roads; Deovandski, 2026-12-13): its "why" ("sinoi": Sinoi
## himself does not travel there), or "" if it's open. The desert between
## Sundeath and Flatland never is. The road past Bahyum, from Forway to
## Tolerideme, is while the castle isn't moody ("calm"; CastleMood, #1174):
## with no day, it's closed.
static func closed_road(a: String, b: String, day := 0) -> String:
	_load()
	for c in _travel.get("closed_roads", []):
		var pair: Array = c.get("between", [])
		if pair.size() == 2 and ((pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a)):
			if bool(c.get("calm", false)) and day > 0 and CastleMood.calm(day):
				return ""
			return str(c.get("why", "sinoi"))
	return ""


## Whether `trip` goes by Bahyum's castle.
static func past_castle(trip: Dictionary) -> bool:
	return (trip.get("legs", []) as Array).any(func(leg): return str(leg.to) == "Bahyum")


## The line that says why, for the map.
static func off_limits_text(id: String) -> String:
	match off_limits_why(id):
		"cold":
			return TranslationServer.translate("Too cold for Sinoi. He'll never go there.")
		"hot":
			return TranslationServer.translate("Too hot for Sinoi. He'll never go there.")
	return TranslationServer.translate("Too dangerous for Sinoi. He'll never go there.")


## The fewest circles from `from` to `to`: {"from", "to", "circles",
## "legs": [{"from", "to", "circles", "via"}]}, or {} if no road or lane joins them
## (a leg's "via" names which of two roads between the same places it takes,
## "" for the only or the unnamed one; the shorter is taken, issue #987)
## (or `to` is off limits; routes never pass through an off-limits place or
## along a closed road, but for the road past Bahyum on a calm day). `shared`
## keeps to the roads a shared wagon or boat runs on (private_only()), `day` is
## the day he sets out (kept in the trip: a road can be open on some days
## only), and `avoid` lists places not to go to or through; trip_for() picks by
## the way he travels.
static func find(from: String, to: String, shared := false, day := 0, avoid := []) -> Dictionary:
	if from == to or place(from).is_empty() or place(to).is_empty() or off_limits(to) or avoid.has(from) or avoid.has(to):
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
			if v == "" or done.has(v) or avoid.has(v) or closed_road(u, v, day) != "" or (shared and private_only(u, v)):
				continue
			if off_limits(v) and not _passes(v, day):
				continue
			var d := int(dist[u]) + int(r.circles)
			if not dist.has(v) or d < int(dist[v]):
				dist[v] = d
				prev[v] = [u, int(r.circles), str(r.get("via", ""))]
	if not dist.has(to):
		return {}
	var legs := []
	var v := to
	while v != from:
		legs.push_front({"from": prev[v][0], "to": v, "circles": prev[v][1], "via": prev[v][2]})
		v = prev[v][0]
	var trip := {"from": from, "to": to, "circles": int(dist[to]), "legs": legs}
	if day > 0:
		trip["day"] = day
	return trip


## Whether a road may lead on through off-limits `id` on `day`: past Bahyum's
## castle while it isn't moody. He never stops there.
static func _passes(id: String, day: int) -> bool:
	return id == "Bahyum" and day > 0 and CastleMood.calm(day)


## True for a road or lane no shared wagon or boat runs on (places.json
## travel.private_only, issue #1130): to and from Aldemeri, a ruin, Cruro,
## which has no embassy, and Hifuna.
static func private_only(a: String, b: String) -> bool:
	_load()
	var ends: Array = _travel.get("private_only", [])
	return ends.has(a) or ends.has(b)


## The trip from `from` to `to` the way `way_id` goes. A guarded way
## ("private_roads") takes the shortest road there is; the others keep to
## the roads the shared boat runs on (Sanbi to Tastyleaf by the ocean, not
## through Cruro) and take a private one only when nothing else gets there,
## which the shared wagon and boat never do ({} then).
## `day` is the day he sets out. Merchants and an Egua don't go to Cruro or
## through it ("boats_only"; Deovandski, #1175: "Merchants don't really go
## there often enough for this to make sense and neither it makes sense for
## Sinoi to go there with his Egua").
static func trip_for(from: String, to: String, way_id := DEFAULT_WAY, day := 0) -> Dictionary:
	var avoid := boats_only() if way_id == "merchant" or bool(way(way_id).get("egua", false)) else []
	if not bool(way(way_id).get("private_roads", false)):
		var trip := find(from, to, true, day, avoid)
		if not trip.is_empty() or way_id == "shared":
			return trip
	return find(from, to, false, day, avoid)


## The places only a private boat or the Half-Cruro guild's reaches
## (places.json travel.boats_only, #1175).
static func boats_only() -> Array:
	_load()
	return _travel.get("boats_only", [])


## Whether `way_id` takes the very road of `trip`.
static func same_road(trip: Dictionary, way_id: String) -> bool:
	return trip_for(str(trip.get("from", "")), str(trip.get("to", "")), way_id, int(trip.get("day", 0))).get("legs", []) == trip.get("legs", [])


## True for a way that's shown but not open to him yet: the Half-Cruro
## guild's boats, until he's its friend (HalfCruros).
static func locked(save: Dictionary, way_id: String) -> bool:
	return bool(way(way_id).get("guild", false)) and not HalfCruros.friend(save)


## True when the Half-Cruro guild's boats go from `from` to `to`, between the
## towns they call at.
static func half_cruro_goes(from: String, to: String) -> bool:
	var between: Array = way("half_cruro").get("between", [])
	var legs: Array = trip_for(from, to, "half_cruro").get("legs", [])
	return not legs.is_empty() and legs.all(func(leg): return between.has([str(leg.from), str(leg.to)]) or between.has([str(leg.to), str(leg.from)]))


## What a trip costs: each leg's circles at its price per circle (3 on a
## main road, 5 elsewhere; issue #260). Off the road nobody takes a fare (the
## World Lore's Economy.md › Travel › Off the Roads: "for free and sleeping outside").
static func price(trip: Dictionary) -> int:
	var total := 0
	for leg in trip.get("legs", []):
		total += (int(leg.circles) - _off_road_of(leg)) * pearls_per_circle_on(str(leg.from), str(leg.to))
	return total


## How many circles of `trip` are off the road (routes.json "off_road": the
## way to Aldemeri, which no road reaches).
static func off_road(trip: Dictionary) -> int:
	var n := 0
	for leg in trip.get("legs", []):
		n += _off_road_of(leg)
	return n


static func _off_road_of(leg: Dictionary) -> int:
	for r in routes():
		if _ends(r, str(leg.from), str(leg.to), str(leg.get("via", ""))) != 0:
			return (r.get("off_road", []) as Array).filter(func(x): return int(x) == 1).size()
	return 0


## True when the road from `a` to `b` ends before it gets there.
static func ends_early(a: String, b: String) -> bool:
	return _off_road_of({"from": a, "to": b}) > 0


## How many circles of `trip` roll the table of `region` ("Gandew Desert").
static func circles_in(trip: Dictionary, region: String) -> int:
	return range(int(trip.get("circles", 0))).filter(func(i): return str(RoadEvents.leg_at(trip, i).region) == region).size()


## The ways to travel (issue #279, reworked in #282): the Shared Wagon (or
## Boat), walking, the Private Wagon with its escort, riding his Egua with or
## without an escort, a merchant's free ride, and the Half-Cruro guild's
## boats (locked until he's its friend). places.json travel.ways.
const WAYS := ["walk", "shared", "private", "half_cruro", "ride", "ride_escort", "merchant"]
const DEFAULT_WAY := "shared"


## A way's numbers (places.json travel.ways): {fare, per_circle,
## encounter_cut, fewer_bandits, escort, crew, bunk, water_bunk, night,
## inn_discount, extra_night_every, land_only, egua}.
static func way(id: String) -> Dictionary:
	_load()
	return _travel.get("ways", {}).get(id, {"fare": 1.0})


## True for a road or lane on the water all the way: the Shared Boat runs it.
static func is_water(a: String, b: String, via := "") -> bool:
	for r in routes():
		if _ends(r, a, b, via) != 0:
			var w := _water_of(r)
			return not w.is_empty() and w.all(func(x): return x)
	return false


## True when circle `k` (0-based, counted from `a`) of the road from `a` to
## `b` is on the water (#994; Deovandski, 2026-12-19: the lore map's deep
## blue circles are "by boat"): no campfires or camps there, a night on deck,
## and only a road inn the World Lore names (a harbour stop).
static func water_on(a: String, b: String, k: int, via := "") -> bool:
	for r in routes():
		var way := _ends(r, a, b, via)
		if way == 0:
			continue
		var w := _water_of(r)
		if w.is_empty():
			return false
		return w[clampi(k if way == 1 else w.size() - 1 - k, 0, w.size() - 1)]
	return false


## Each circle of route `r`, true on the water: routes.json "water", from the
## lore map; a road without it goes by its region ("water_regions" in
## places.json, as before #994).
static func _water_of(r: Dictionary) -> Array:
	_load()
	var w: Array = r.get("water", [])
	if w.size() == int(r.get("circles", 0)) and not w.is_empty():
		return w.map(func(x): return int(x) == 1)
	var wet := (_travel.get("water_regions", []) as Array).has(str(r.get("region", "")))
	var out := []
	out.resize(int(r.get("circles", 0)))
	out.fill(wet)
	return out


## How much of the trip is on the water, circle by circle: "none", "some" or
## "all".
static func water(trip: Dictionary) -> String:
	var wet := 0
	var all := 0
	for leg in trip.get("legs", []):
		for k in int(leg.get("circles", 0)):
			all += 1
			if water_on(str(leg.from), str(leg.to), k, str(leg.get("via", ""))):
				wet += 1
	return "none" if wet == 0 else ("all" if wet == all else "some")


## The ways Sinoi can pick for `trip`, in the reel's order: without an Egua
## the Shared Wagon, walking (land only) and the Private Wagon; with one,
## Ride and Ride with Escort; and a merchant's free ride when one is on offer
## for this trip (Merchants.offer_for). No shared boat to a private_only()
## place, and no Egua or merchant to a boats_only() one: his Egua's rider takes
## the private boat there. Only the trip's two ends and its day count: each way
## has a road of its own (trip_for).
static func ways_for(save: Dictionary, trip: Dictionary) -> Array:
	var out := []
	var from := str(trip.get("from", ""))
	var to := str(trip.get("to", ""))
	var day := int(trip.get("day", 0))
	var shared := trip_for(from, to, "shared", day)
	if Egua.owns(save) and not trip_for(from, to, "ride", day).is_empty():
		out.append_array(["ride", "ride_escort"])
	else:
		if not shared.is_empty():
			out.append("shared")
			if water(shared) == "none" and not Egua.owns(save):
				out.append("walk")
		out.append("private")
	if Merchants.offer_for(save, to) and not trip_for(from, to, "merchant", day).is_empty():
		out.append("merchant")
	if half_cruro_goes(from, to):
		out.append("half_cruro")
	if not out.has("walk") and stranded(save, trip, out):
		out.append("walk")
	return out


## True when he's somewhere with nothing to earn a ball from (no market and no
## embassy: Aldemeri, Endlessboil) and none of `ways` is one he can pay: he
## then works his passage, on foot's terms, boats too, so nowhere the player
## sends him is a place he can't leave.
static func stranded(save: Dictionary, trip: Dictionary, ways: Array) -> bool:
	var from := str(trip.get("from", ""))
	if Market.has_market(from) or Loans.has_embassy(from):
		return false
	return ways.all(func(w): return locked(save, str(w)) or price_for(save, trip_for(from, str(trip.get("to", "")), str(w), int(trip.get("day", 0))), str(w)) > int(save.get("pearls", 0)))


## What carries him on `trip`: water() without the circles off the road,
## where nothing does ("all" to Aldemeri: a boat, then on foot).
static func carried(trip: Dictionary) -> String:
	var wet := water(trip)
	if wet != "some" or off_road(trip) == 0:
		return wet
	for i in int(trip.get("circles", 0)):
		var leg := RoadEvents.leg_at(trip, i)
		var via := str(leg.get("via", ""))
		if not water_on(str(leg.from), str(leg.to), int(leg.k), via) and not bool(circle_at(str(leg.from), str(leg.to), int(leg.k), via).get("off_road", false)):
			return "some"
	return "all"


## A way's name for `trip`: wagons become boats on the water. Each name is a
## literal inside translate(), so tools/game_pot.py finds it.
static func way_name(id: String, trip := {}) -> String:
	var wet := carried(trip)
	match id:
		"walk":
			return TranslationServer.translate("Walk") if wet == "none" else TranslationServer.translate("Work his passage")
		"shared":
			return {"none": TranslationServer.translate("Shared Wagon"), "some": TranslationServer.translate("Shared Wagon and Boat"), "all": TranslationServer.translate("Shared Boat")}[wet]
		"private":
			return {"none": TranslationServer.translate("Private Wagon"), "some": TranslationServer.translate("Private Wagon and Boat"), "all": TranslationServer.translate("Private Boat")}[wet]
		"half_cruro":
			return TranslationServer.translate("Half-Cruro Boat")
		"ride":
			return TranslationServer.translate("Ride")
		"ride_escort":
			return TranslationServer.translate("Ride with Escort")
		"merchant":
			return TranslationServer.translate("Merchant's Boat") if wet == "all" else TranslationServer.translate("Merchant's Wagon")
	return id


## True when hired adventurers travel with him on this way: trouble can be
## left to them.
static func has_escort(id: String) -> bool:
	return bool(way(id).get("escort", false))


## The share of the road's bandits who let this way's wagon by (#1162): on the
## Shared Wagon, adventurers and guards often ride along.
static func fewer_bandits(id: String) -> float:
	return float(way(id).get("fewer_bandits", 0.0))


## True when the way's boats have a crew to leave trouble to: the Half-Cruro
## guild's, not an ordinary Shared Boat (#1140, #1162).
static func has_crew(id: String) -> bool:
	return bool(way(id).get("crew", false))


## True when he sleeps in a bunk on the way's wagon or boat every night (a
## merchant's ride with his own Egua has none).
static func has_bunk(save: Dictionary, id: String, at_sea := false) -> bool:
	if at_sea and bool(way(id).get("water_bunk", false)):   # the Shared Boat (#1140)
		return true
	if id == "merchant" and Egua.owns(save):
		return false
	return bool(way(id).get("bunk", false))


## True when the night picks itself on this way (#624): the Private Wagon or
## Boat, and riding with an escort. The road then stops only for trouble.
static func auto_nights(id: String) -> bool:
	return bool(way(id).get("auto_nights", false))


## True when, on a way whose nights pick themselves, he's still asked where
## there's a road inn (#630: riding with an escort).
static func asks_at_inns(id: String) -> bool:
	return bool(way(id).get("ask_at_inns", false))


## What a road inn costs on this way, as a share of its price.
static func inn_share(id: String) -> float:
	return float(way(id).get("inn_discount", 1.0))


## Every how many circles walking takes one more night (0: never).
static func extra_night_every(id: String) -> int:
	return int(way(id).get("extra_night_every", 0))


## What the trip costs Sinoi going `way_id`: the fare times the way's (and,
## riding, his Egua's cut: eguas.json), plus the way's per-circle extra (an
## escort's pay, the Half-Cruro guild's fare). Issues #279 and #282. Going up or down Waterfall's cliff on
## the way, the elevator's fare too (Levels.crossings; on foot he climbs the
## Cliff Walk for free, and a merchant's ride is free).
static func price_for(save: Dictionary, trip: Dictionary, way_id := DEFAULT_WAY) -> int:
	return price_on_road(save, trip, way_id) + elevator_fares(save, trip, way_id)


## The trip's fare without the elevators (what the ways' fares multiply).
static func price_on_road(save: Dictionary, trip: Dictionary, way_id := DEFAULT_WAY) -> int:
	var w := way(way_id)
	var fare := price(trip) * float(w.get("fare", 1.0))
	if bool(w.get("egua", false)):
		fare *= Egua.fare_factor(save)
	var escort := ForwayEscort.price(trip) if ForwayEscort.booked(save) else 0   # issue #968
	var each := HalfCruros.per_circle(save) if bool(w.get("guild", false)) else int(w.get("per_circle", 0))
	return roundi(fare) + each * int(trip.get("circles", 0)) + escort


## The elevators' fares on the trip going `way_id` (0 on foot or with a merchant).
static func elevator_fares(save: Dictionary, trip: Dictionary, way_id := DEFAULT_WAY) -> int:
	if way_id == "walk" or way_id == "merchant":
		return 0
	return Levels.crossing_fares(save, trip)


## On foot, the Cliff Walk's climb on the trip: {"minutes", "bars"} (zeros
## otherwise, or with no cliff on the way).
static func cliff_walk(save: Dictionary, trip: Dictionary, way_id := DEFAULT_WAY) -> Dictionary:
	if way_id != "walk":
		return {"minutes": 0.0, "bars": 0.0}
	return Levels.crossing_walk(save, trip)


## Whether he has the energy for the trip's Cliff Walk (true with none).
static func can_climb(save: Dictionary, trip: Dictionary, way_id := DEFAULT_WAY) -> bool:
	var bars := float(cliff_walk(save, trip, way_id).bars)
	if bars <= 0.0 or not save.has("play"):
		return true
	return float(save.play.get("energy", 0)) - 1.0 + TimeKeeper.bar_left(save) >= bars


## The chance of an encounter is cut by this much on this way (the guards;
## below 0 on foot, which adds to it) and with an Egua (it's faster).
static func encounter_cut(save: Dictionary, way_id := DEFAULT_WAY) -> float:
	return float(way(way_id).get("encounter_cut", 0.0)) + Egua.encounter_cut(save)


## True for the roads between the kingdoms ("main_roads" in places.json):
## cheaper (its road inns: only where the World Lore names one, #806).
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
## "here" | "pearls" | "energy" | "off_limits" | "locked", "trip": ...}. Changes `save`
## (SaveManager.data) only when ok. On foot past Waterfall's cliff he climbs
## the Cliff Walk first: its energy is spent and its hours pass ("energy" if
## he hasn't enough for it; the result's "outcome" is what a new day brought).
static func go(save: Dictionary, to: String, way_id := DEFAULT_WAY) -> Dictionary:
	var here := str(save.get("location", start()))
	if here == to:
		return {"ok": false, "reason": "here", "trip": {}}
	if off_limits(to):
		return {"ok": false, "reason": "off_limits", "trip": {}}
	var trip := trip_for(here, to, way_id, int(save.get("play", {}).get("day", 0)))
	if trip.is_empty():
		return {"ok": false, "reason": "no_route", "trip": {}}
	if locked(save, way_id):
		return {"ok": false, "reason": "locked", "trip": trip}
	var cost := price_for(save, trip, way_id)
	if int(save.get("pearls", 0)) < cost:
		return {"ok": false, "reason": "pearls", "trip": trip}
	if not can_climb(save, trip, way_id):
		return {"ok": false, "reason": "energy", "trip": trip}
	var climb := cliff_walk(save, trip, way_id)
	var outcome := ""
	DayLedger.start_trip(save, "road", here)   # its card at the end counts the fare too
	if save.has("play") and float(climb.bars) > 0.0:
		TimeKeeper.spend(save, float(climb.bars))
		outcome = str(TimeKeeper.advance(save, float(climb.minutes)).get("outcome", ""))
	save["pearls"] = int(save.get("pearls", 0)) - cost
	ForwayEscort.set_off(save)   # a booked Forway escort goes with him (issue #968)
	if way_id == "merchant":
		Merchants.use_offer(save)
	save["location"] = to
	if save.has("play"):
		Levels.arrive(save, to, here)   # Waterfall: the docks that side reaches (#848)
	Achievements.count(save, "circles", int(trip.circles))
	Achievements.add_to_set(save, "places", to)
	# Sea Legs and Saddled Up (issue #513): a trip by sea, a trip on an Egua.
	if water(trip) != "none":
		Achievements.count(save, "boat_trips")
	if not (save.get("play", {}).get("egua", {}) as Dictionary).is_empty():
		Achievements.count(save, "egua_rides")
	return {"ok": true, "trip": trip, "outcome": outcome}


## Where Sinoi can fish at a place: [{kind, spot}], kind = shore, lake, river
## or ocean; spot = the spots.json background it uses (issue #58).
static func fishing(id: String) -> Array:
	return place(id).get("fishing", [])


const KINDS := ["shore", "lake", "river", "ocean"]


## "Shore", "Lake"... translated.
## A fishing spot's name: its own ("End Lake", issue #349), else its kind's.
static func fishing_name(f: Dictionary) -> String:
	if str(f.get("name", "")) != "":
		return TranslationServer.translate(str(f.name))
	return kind_name(str(f.get("kind", "")))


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

