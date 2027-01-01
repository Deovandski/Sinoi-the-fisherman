extends SceneTree
## How each town trades, by its region's culture (TownMarkets, #1181). Run:
##   godot --headless --path game -s res://tests/test_town_markets.gd
## - every market town has a culture, and only Tolerideme's and Gandew's have a
##   square;
## - shops of a group that stand together share one pin between them, the others
##   keep their own, and none is lost;
## - where there's no square, a stall without a building has a stand of its own,
##   also in a town where the lore has no market at all (Freeish's region).

var _failures := 0
var _saves: Node


func _init() -> void:
	_saves = load("res://scripts/autoload/save_manager.gd").new()
	_test_cultures()
	_test_join()
	_test_every_town()
	_test_no_market()
	_saves.free()
	print("%s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save_at(place: String) -> Dictionary:
	var save: Dictionary = _saves.default_data()
	save.location = place
	return save


func _test_cultures() -> void:
	for p in Travel.places().filter(func(p): return Market.has_market(str(p.id))):
		_check(CityViews.points_data().markets.places.has(str(p.id)), "%s is in a region" % p.id)
	_check(TownMarkets.culture("Tolerideme") == "square" and TownMarkets.culture("Triangle") == "groups" and TownMarkets.culture("Gandew") == "middle" and TownMarkets.culture("Freeish") == "stores" and TownMarkets.culture("Forway") == "stores", "each region has its own")
	var known := TownShops.at("Sanbi") + TownShops.at("Forway")
	var seen := []
	for g in CityViews.points_data().markets.groups:
		for id in g.shops:
			_check(known.has(id) and not seen.has(id), "%s is a shop, in one group" % id)
			seen.append(id)
	_check(known.all(func(id): return seen.has(id)), "and every shop has a group")


func _pin(id: String, at: Vector2) -> Dictionary:
	return CityPoints._pin(id, id, "", null, {"id": id + "-1", "at": [at.x, at.y]})


func _test_join() -> void:
	var near := float(CityViews.points_data().markets.near)
	var pins := [_pin("steen", Vector2(100 + near * 1.8, 100)), _pin("fishmonger", Vector2(100, 100)), _pin("fishing_store", Vector2(100 + near * 0.9, 100)), _pin("toys", Vector2(110, 110)), _pin("market", Vector2(300, 100))]
	for place in ["Sanbi", "Gandew"]:
		var out := TownMarkets.join(place, pins)
		var one: Array = out.filter(func(p): return str(p.service) == "shops")
		_check(out.size() == 3 and one.size() == 1 and one[0].shops == ["fishmonger", "fishing_store", "steen"], "%s: three in a row share a button, the fishmonger first (%s)" % [place, out.map(func(p): return p.service)])
		_check(one.size() == 1 and (one[0].spot as Vector2).distance_to(Vector2(100 + near * 0.9, 100)) <= 1.0, "%s: in the middle of them" % place)
		_check(one.size() == 1 and CityPoints.offers(one[0], "steen") and not CityPoints.offers(one[0], "toys"), "%s: a toy store beside them isn't one of them" % place)
	for place in ["Tolerideme", "Freeish", "Forway"]:
		_check(TownMarkets.join(place, pins) == pins, "%s: every shop keeps its own" % place)
	_check(TownMarkets.join("Sanbi", [_pin("fishmonger", Vector2.ZERO), _pin("steen", Vector2(near + 1.0, 0))]).size() == 2, "too far apart: two buttons")
	var near_it := TownMarkets.join("Sanbi", pins)
	TownMarkets.name_after({"name": "Main Street", "at": [130, 100]}, near_it)
	_check(near_it.any(func(p): return str(p.service) == "shops" and str(p.title) == "Main Street"), "at a market with a name, they go by it")
	_check(pins.size() == 5 and str(pins[1].service) == "fishmonger", "the pins it was given stay as they were")


func _test_every_town() -> void:
	var stands := 0
	for p in Travel.places():
		var id := str(p.id)
		if not Market.has_market(id) or not CityViews.has(id):
			continue
		var pins := CityPoints.everywhere(_save_at(id), id)
		var square := pins.filter(func(o): return str(o.service) == "market").size()
		_check((square > 0) == TownMarkets.has_square(id), "%s: %s" % [id, "a market square" if TownMarkets.has_square(id) else "no market square"])
		for s in TownShops.at(id):
			var n := pins.filter(func(o): return CityPoints.offers(o, s)).size()
			_check(n == 1 or n == 0 and square > 0 and TownShops.on_square(s), "%s: %s is sold in one place (%d)" % [id, s, n])
		for o in pins:
			if str(o.id).begins_with("stand-"):
				stands += 1
				_check(square == 0 and bool(o.placed), "%s: %s has a stand where the market is" % [id, o.service])
			if str(o.service) == "shops":
				_check(TownMarkets.joins(id) and (o.shops as Array).size() > 1 and str(o.sub) != "" and o.icon != null, "%s: %s is a button of several shops (%s)" % [id, o.id, o.shops])
				print("  %s: %s %s" % [id, o.title, o.shops])
	_check(stands > 0, "%d stands" % stands)


## The lore takes the market out of a town of Freeish's region: everything is
## still sold there, and what had no building is on a street by itself.
func _test_no_market() -> void:
	for id in ["Freeish", "Deltacross", "Ganyrami", "Minala"]:
		var view: Dictionary = CityViews.of(id)
		var was: Array = view.points
		view.points = was.filter(func(p): return not CityPoints._opens(p) in ["market", "eguas", "camping"])
		var pins := CityPoints.pins(_save_at(id), id)
		view.points = was
		for s in TownShops.at(id):
			_check(pins.filter(func(o): return CityPoints.offers(o, s)).size() == 1, "%s without a market: %s is still sold" % [id, s])
		var camping: Dictionary = pins.filter(func(o): return str(o.service) == "camping")[0]
		var eguas: Dictionary = pins.filter(func(o): return str(o.service) == "eguas")[0]
		_check(not camping.placed and not eguas.placed and CityViews.on_way(id, camping.stand) and (camping.spot as Vector2).distance_to(eguas.spot) >= CityPoints.APART, "%s: each by itself on a street (%s, %s)" % [id, camping.spot, eguas.spot])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL " + what)
	else:
		print("  ok   " + what)
