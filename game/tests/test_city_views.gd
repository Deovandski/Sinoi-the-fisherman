extends SceneTree
## The city views (issue #1103; white paper chapter 9, "The city view"): every
## town of the game has its picture and its spots from the World Lore
## (tools/city_views.py), nothing he can do in a town is missing from it, the
## pins leave each other a finger's room, a controller reaches every one, and
## the type of background is a line of data.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
const DIRS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var _failures := 0


func _init() -> void:
	_test_every_town()
	_test_nothing_missing()
	_test_shops()
	_test_room_and_reach()
	_test_ways()
	_test_boats()
	_test_closed_and_done()
	_test_waterfall()
	_test_backgrounds()
	_test_illustrators()
	_test_off_the_road()
	_test_forway_waters()
	_test_off()
	if _failures == 0:
		print("CITY VIEWS OK")
	quit(1 if _failures > 0 else 0)


func _save_at(place: String) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = place
	save.play.intro_seen = true
	save.play.day = 2
	return save


func _towns() -> Array:
	return Travel.places().map(func(p): return str(p.id)).filter(func(id): return not Travel.is_edge(id))


func _test_every_town() -> void:
	for id in _towns():
		_check(CityViews.has(id), "%s has a view" % id)
		var pic := CityViews.picture(id)
		_check(pic.get("texture") is Texture2D, "%s has its picture" % id)
		if pic.get("texture") is Texture2D:
			var s: Vector2 = (pic.texture as Texture2D).get_size()
			_check(absf(s.x / s.y - CityViews.size(id).x / CityViews.size(id).y) < 0.01, "%s's picture has its view's shape" % id)
		_check(CityViews.of(id).points.size() + CityViews.of(id).exits.size() > 0, "%s has spots" % id)


## Aldemeri has no road of its own: it's on the way out he takes to get there,
## never a sign in the middle of a town.
func _test_off_the_road() -> void:
	for ways in [["Cruro", "Sanbi"], ["Waterfall", "Cruro"]]:
		var town: String = ways[0]
		var to: String = ways[1]
		var roads := CityPoints.everywhere(_save_at(town), town).filter(func(p): return (p.leads as Array).has("Aldemeri"))
		_check(roads.size() == 1 and roads[0].placed and (roads[0].leads as Array).has(to), "%s: Aldemeri is by the way to %s" % [town, to])
		_check(roads.size() == 1 and str(roads[0].leads.back()) == "Aldemeri", "%s: and comes last on its sign" % town)


## Forway's docks and End Lake have spots of their own in the lore: neither is a
## made-up one in the palace's moat, the water nearest the middle of town.
func _test_forway_waters() -> void:
	var fish := CityPoints.pins(_save_at("Forway"), "Forway").filter(func(p): return p.service == "fish")
	var kinds := {}
	for p in fish:
		kinds[str(p.id)] = str(Travel.fishing("Forway")[p.fish].kind)
	_check(kinds == {"forway-docks": "shore", "forway-end-lake": "lake"}, "Forway's waters are at their own spots (%s)" % kinds)


## Whatever the town offers, any day, is a pin: a service, each of its inns,
## each of its waters.
func _test_nothing_missing() -> void:
	for id in _towns():
		var save := _save_at(id)
		for day in [2, 11, 30, 77]:
			save.play.day = day
			var pins := CityPoints.everywhere(save, id)   # in one of its views (test_inside_views.gd: and in no other)
			var there := pins.map(func(p): return str(p.behind) if str(p.behind) != "" else str(p.service))
			for s in TownServices.at(save, id):
				# A market's stall with no building here is sold on its square; not
				# every region has one (test_town_markets.gd).
				if str(s.id) == "market" and not TownMarkets.has_square(id):
					continue
				_check(there.has(str(s.id)) or pins.any(func(p): return CityPoints.offers(p, str(s.id))) or TownShops.on_square(str(s.id)) and there.has("market"), "%s, day %d: %s is on the picture" % [id, day, s.id])
			if not Inn.at_home(save):
				for t in Inn.tiers_at(id):
					_check(pins.any(func(p): return str(p.tier) == str(t.id)) or pins.any(func(p): return str(p.service) == "inn" and str(p.tier) == ""), "%s: its %s inn is on the picture" % [id, t.id])
			for i in Travel.fishing(id).size():
				_check(pins.any(func(p): return str(p.service) == "fish" and (int(p.fish) == i or str(p.sub).contains(Travel.fishing_name(Travel.fishing(id)[i])))), "%s: a dock for its water %d" % [id, i])
			for p in pins:
				_check(str(p.title) != "" and str(p.go) != "" and (p.icon != null or str(p.label) != ""), "%s: %s has its words and its picture" % [id, p.id])
				for to in p.leads:
					_check(not Travel.place(str(to)).is_empty(), "%s: a road goes to a place (%s)" % [id, to])
			for r in Travel.routes():
				var to := str(r.to) if str(r.from) == id else str(r.from) if str(r.to) == id else ""
				_check(to == "" or pins.any(func(p): return (p.leads as Array).has(to)), "%s: a way out to %s" % [id, to])
			for one in CityViews.all(id):
				var ids := CityPoints.pins(save, id, one).map(func(p): return str(p.id))
				_check(ids.all(func(i): return ids.count(i) == 1), "%s: no pin twice" % one)
	# Only what the lore draws has a spot from it: the rest says so.
	var sanbi := CityPoints.pins(_save_at("Sanbi"), "Sanbi")
	_check(sanbi.any(func(p): return str(p.id) == "sanbi-old-wharf" and p.placed and str(p.service) == "fish"), "Sanbi's Old Wharf is the lore's spot")


## Each shop in a building of its own, where the lore puts it (Deovandski,
## 2026-12-31). Which share a button, and where there's a square: test_town_markets.gd.
func _test_shops() -> void:
	var sanbi := CityPoints.pins(_save_at("Sanbi"), "Sanbi")
	for id in TownShops.at("Sanbi"):
		_check(sanbi.any(func(p): return CityPoints.offers(p, id) and bool(p.placed)), "Sanbi: %s has a door of its own" % id)
	for id in _towns().filter(func(t): return Market.has_market(t)):
		var pins := CityPoints.everywhere(_save_at(id), id)
		_check(pins.filter(func(p): return CityPoints.offers(p, "fishmonger") and bool(p.placed)).size() == 1, "%s: one fishmonger, in his building" % id)
		for s in TownShops.SECTIONS:
			if TownMarkets.has_square(id):
				_check(pins.filter(func(p): return CityPoints.offers(p, s)).all(func(p): return bool(p.placed)), "%s: %s is never put on a street by the game, with a square to sell it" % [id, s])
			else:
				_check(pins.filter(func(p): return CityPoints.offers(p, s)).size() == 1, "%s: %s has a door, with or without a building" % [id, s])


func _test_room_and_reach() -> void:
	var view := CityView.new()
	var views := []
	for id in _towns():
		views.append_array(CityViews.all(id).map(func(one): return [id, one]))
	for pair in views:
		var id: String = pair[1]
		var pins := CityPoints.pins(_save_at(pair[0]), pair[0], id)
		var all := Rect2(Vector2.ZERO, CityViews.size(id))
		for i in pins.size():
			var half := Vector2(float(pins[i].wide), CityPoints.PIN) / 2.0
			_check(all.encloses(Rect2(pins[i].at - half, half * 2.0)), "%s: %s is on the picture" % [id, pins[i].id])
			for j in range(i + 1, pins.size()):
				var d: Vector2 = (pins[i].at - pins[j].at).abs()
				_check(d.x >= 22.0 or d.y >= 22.0, "%s: %s and %s have a finger's room (%s)" % [id, pins[i].id, pins[j].id, d])
		view.pins = pins
		var seen := {view.start(): true}
		var next: Array = [view.start()]
		while not next.is_empty():
			var from: int = next.pop_back()
			for dir in DIRS:
				var to := view.toward(from, dir)
				if to >= 0 and not seen.has(to):
					seen[to] = true
					next.append(to)
		_check(seen.size() == pins.size(), "%s: the d-pad reaches every pin (%d of %d)" % [id, seen.size(), pins.size()])
	view.free()


## Sinoi's way from pin to pin: it starts where he is, ends at the pin and
## never jumps.
func _test_ways() -> void:
	for id in ["Sanbi", "Forway", "Waterfall", "Endlessfog"]:
		var pins := CityPoints.pins(_save_at(id), id)
		for i in range(1, pins.size()):
			var way := CityViews.path(id, pins[i - 1].spot, pins[i].spot)
			_check(way[0] == pins[i - 1].spot and way[way.size() - 1] == pins[i].spot, "%s: the way goes to %s" % [id, pins[i].id])


## A way out by boat leaves over the water: Sinoi goes to the dock nearest to
## it, or to land where the town has no dock, and never walks on the sea.
func _test_boats() -> void:
	for id in _towns():
		var first := CityViews.entry(id)   # the roads are where the town opens
		var exits: Array = CityViews.of(first).exits
		var kinds := exits.map(func(e): return e.kind)
		for e in exits:
			e.kind = "boat"
		var pins := CityPoints.pins(_save_at(id), id, first)
		var docks := pins.filter(func(p): return p.service == "fish").map(func(p): return p.spot)
		for p in pins:
			if p.service == "shops":
				_check(CityViews.on_way(first, p.stand), "%s: he stands at a door of %s" % [id, p.id])
			elif p.service != "road" or not p.placed:
				_check(p.stand == p.spot, "%s: he stands at %s" % [id, p.id])
			elif docks.is_empty():
				_check(CityViews.ground(first, Vector2i((p.stand / CityViews.CELL).floor())) == "", "%s: he waits for the boat to %s on land" % [id, p.label])
			else:
				_check(docks.has(p.stand), "%s: he waits for the boat to %s at a dock" % [id, p.label])
		for i in exits.size():
			exits[i].kind = kinds[i]


func _test_closed_and_done() -> void:
	var save := _save_at("Sanbi")
	var day := 1
	while not VrakiDate.is_rest_day(day):
		day += 1
	save.play.day = day
	_check(str(_pin(save, "embassy").shut) != "", "on Forrday the embassy is closed")
	save.play.day = day + 1
	_check(str(_pin(save, "embassy").shut) == "", "and open the day after")
	_check(not bool(_pin(save, "prayer").done), "the prayer is still to do")


## The town's pin for `service`: its own, or the door it's behind (an embassy he
## can walk into).
func _pin(save: Dictionary, service: String) -> Dictionary:
	for p in CityPoints.pins(save, str(save.location)):
		if service in [str(p.service), str(p.get("behind", ""))]:
			return p
	return {"shut": "", "done": false}


## Waterfall's docks are on two levels: the ones on the other one say so.
func _test_waterfall() -> void:
	var save := _save_at("Waterfall")
	var docks := CityPoints.pins(save, "Waterfall").filter(func(p): return str(p.service) == "fish")
	var here := Levels.current(save, "Waterfall")
	_check(docks.any(func(p): return str(p.level) == here and not p.done) and docks.any(func(p): return str(p.level) != here and p.done), "one level's docks are open to him, the other's aren't")
	_check(not _pin(save, "levels").get("id", "") in ["", null], "and the elevator is on the picture")


## Another type of background is a line of data: no code, no new spots. A
## town without one keeps the pixel picture.
func _test_backgrounds() -> void:
	var data := CityViews.data()
	var first: String = data.default
	_check(first == "pixel", "Pixel (AI) is there for every town")
	var types: Array = (data.types as Array).duplicate(true)
	var pictures: Dictionary = (CityViews.of("Forway").pictures as Dictionary).duplicate(true)
	data.types.append({"id": "oil", "name": "Oil painting", "filter": "linear"})
	data.places.Forway.pictures["oil"] = pictures.pixel.replace("forway", "sanbi")   # any other picture will do
	var spots := JSON.stringify(CityPoints.pins(_save_at("Forway"), "Forway").map(func(p): return [p.id, p.at]))
	CityViews.background = "oil"
	var oil := CityViews.picture("Forway")
	_check(str(oil.filter) == "linear" and oil.windows == null, "Forway in oil")
	_check(CityViews.picture("Forway").texture != null and CityViews.picture("Sanbi").filter == "nearest", "Sanbi, with no oil painting, stays in pixels")
	_check(spots == JSON.stringify(CityPoints.pins(_save_at("Forway"), "Forway").map(func(p): return [p.id, p.at])), "its spots are the same")
	CityViews.background = ""
	data.types = types
	data.places.Forway.pictures = pictures
	_check(str(CityViews.picture("Forway").filter) == "nearest", "and back")


## The illustrators' pixel pictures (Vraki Atlas, "pixel-illustrators") show
## where there is one, with nothing set, and Pixel (AI) everywhere else.
func _test_illustrators() -> void:
	var data := CityViews.data()
	var type: String = CityViews.points_data().background
	_check(type == "pixel-illustrators", "the game asks for the illustrators' pictures first")
	var types: Array = (data.types as Array).duplicate(true)
	var pictures: Dictionary = (CityViews.of("Forway").pictures as Dictionary).duplicate(true)
	data.types = types.filter(func(t): return str(t.id) != type) + [{"id": type, "name": "Theirs", "made": "hand", "filter": "nearest", "windows": "#112233"}]
	data.places.Forway.pictures[type] = pictures.pixel.replace("forway", "sanbi")   # any other picture will do
	var theirs := CityViews.picture("Forway")
	var drawn := CityViews.picture("Tastyleaf")
	_check(theirs.windows == Color("#112233") and str(theirs.texture.resource_path).ends_with("sanbi.png"), "Forway by the illustrators")
	_check(drawn.windows != Color("#112233") and str(drawn.texture.resource_path).ends_with("/pixel/tastyleaf.png"), "Tastyleaf, with none of theirs yet, by Pixel (AI)")
	data.types = types
	data.places.Forway.pictures = pictures


func _test_off() -> void:
	CityViews.off = true
	_check(not CityViews.has("Sanbi"), "a town without a view keeps its buttons")
	CityViews.off = false


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", label)
