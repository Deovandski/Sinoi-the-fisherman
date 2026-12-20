extends SceneTree
## Waterways from the lore map (issue #994, HusbandOutWorld #447): every deep
## blue circle is by boat, so a road can be partly on the water; a named road
## inn on the water is a harbour stop; and the boat lanes from Deltacross to
## Minala to Fork Point, with Fork Point's road to Forway.
##   godot --headless --path game -s res://tests/test_waterways.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _fails := 0


func _initialize() -> void:
	_test_circles()
	_test_nights()
	_test_ways()
	_test_villages()
	print("All waterway tests passed." if _fails == 0 else "%d waterway test(s) FAILED." % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: " + what)


func _test_circles() -> void:
	for r in Travel.routes():
		var w: Array = r.get("water", [])
		_check(w.size() == int(r.circles), "%s - %s: water or land for every circle" % [r.from, r.to])
		var looks: Array = r.get("looks", [])
		for k in w.size():
			_check((int(w[k]) == 1) == (str(looks[k]) == "deep blue"), "%s - %s: circle %d is by boat exactly when it's deep blue" % [r.from, r.to, k])
	_check(Travel.is_water("Sanbi", "Waterfall") and Travel.is_water("Waterfall", "Sanbi"), "Sanbi to Waterfall is by boat, both ways")
	_check(not Travel.is_water("Freeish", "Deltacross"), "Freeish to Deltacross isn't all water")
	_check(not Travel.water_on("Freeish", "Deltacross", 0) and Travel.water_on("Freeish", "Deltacross", 4), "its last circle, into the delta, is by boat")
	_check(Travel.water_on("Deltacross", "Freeish", 0) and not Travel.water_on("Deltacross", "Freeish", 4), "and the first, the other way")
	_check(not Travel.water_on("Forway", "Sanbi", 0), "Forway to Sanbi stays on land")


func _test_nights() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var harbour := Travel.find("Sanbi", "Waterfall")
	var at_2 := RoadNights.options(harbour, 2, "", save, "shared")
	var ids := at_2.map(func(o): return str(o.id))
	_check(ids.has(Inn.DECK) and RoadNights.has_inn(at_2), "Sanbi to Waterfall: the Glowing Harbor Inn is a harbour stop, beside the deck")
	_check(at_2.any(func(o): return str(o.get("name", "")) == "Glowing Harbor Inn"), "with its lore name")
	_check(not ids.has(RoadNights.CAMPFIRE), "no campfire on the water")
	var at_0 := RoadNights.options(harbour, 0, "", save, "shared")
	_check(at_0.size() == 1 and str(at_0[0].id) == Inn.DECK, "elsewhere on the water, the deck alone")
	var mixed := Travel.find("Freeish", "Deltacross")
	_check(RoadNights.options(mixed, 0, "", save, "shared").map(func(o): return str(o.id)).has(RoadNights.CAMPFIRE), "ashore on a mixed road: a campfire")
	_check(RoadNights.options(mixed, 4, "", save, "shared").map(func(o): return str(o.id)) == [Inn.DECK], "on its water circle: the deck")


func _test_ways() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var mixed := Travel.find("Freeish", "Deltacross")
	_check(Travel.water(mixed) == "some", "Freeish to Deltacross is partly by boat")
	_check(not Travel.ways_for(save, mixed).has("walk"), "so he can't walk it")
	_check(Travel.way_name("shared", mixed) == "Shared Wagon and Boat", "the Shared Wagon and Boat")
	_check(Travel.water(Travel.find("Forway", "Flatland")) == "none" and Travel.ways_for(save, Travel.find("Forway", "Flatland")).has("walk"), "Forway to Flatland is still walked")


func _test_villages() -> void:
	for v in ["Minala", "Fork Point"]:
		_check(Travel.is_village(v) and not Travel.off_limits(v), "%s is a village Sinoi can go to" % v)
		_check(Travel.fishing(v).map(func(f): return str(f.water)) == ["F5"], "%s fishes the Forkwaters" % v)
	var up := Travel.find("Deltacross", "Minala")
	_check(int(up.get("circles", 0)) == 3 and Travel.water(up) == "all", "Deltacross to Minala: 3 circles by boat")
	var on := Travel.find("Minala", "Fork Point")
	_check(int(on.get("circles", 0)) == 3 and Travel.water(on) == "all", "Minala to Fork Point: 3 circles by boat")
	var road := Travel.find("Fork Point", "Forway")
	_check(int(road.get("circles", 0)) == 1 and Travel.water(road) == "none", "Fork Point to Forway: 1 circle by road")
	var circles := Travel.circles("Deltacross", "Minala")
	_check(circles.size() == 3, "its circles are on the map")
