extends SceneTree
## Waterways from the lore map (issue #994, HusbandOutWorld #447 and M31): every
## deep blue (sea), teal (lake or river) or deep green (Cruro swamps) circle is by boat, so a road can be partly on the water; a named road
## inn on the water is a harbour stop; and the boat lanes from Deltacross to
## Minala (Fork Point is left out since 2026-12-22, its own test below).
##   godot --headless --path game -s res://tests/test_waterways.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _fails := 0


func _initialize() -> void:
	_test_circles()
	_test_nights()
	_test_ways()
	_test_villages()
	_test_fork_point_left_out()
	_test_boat_past_fork_point()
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
			# deep blue at sea, teal on a lake or a river, deep green in the Cruro swamps (HusbandOutWorld M31, 2026-12-22)
			_check((int(w[k]) == 1) == (str(looks[k]) in ["deep blue", "teal", "deep green"]), "%s - %s: circle %d is by boat exactly when it's deep blue, teal or deep green" % [r.from, r.to, k])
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
	_check(at_0.map(func(o): return str(o.id)) == [Inn.WAGON, Inn.DECK], "elsewhere on the water, the bunk or the deck (#1140)")
	var mixed := Travel.find("Freeish", "Deltacross")
	_check(RoadNights.options(mixed, 0, "", save, "shared").map(func(o): return str(o.id)).has(RoadNights.CAMPFIRE), "ashore on a mixed road: a campfire")
	_check(RoadNights.options(mixed, 4, "", save, "shared").map(func(o): return str(o.id)) == [Inn.WAGON, Inn.DECK], "on its water circle: the boat's bunk or the deck")


func _test_ways() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var mixed := Travel.find("Freeish", "Deltacross")
	_check(Travel.water(mixed) == "some", "Freeish to Deltacross is partly by boat")
	_check(not Travel.ways_for(save, mixed).has("walk"), "so he can't walk it")
	_check(Travel.way_name("shared", mixed) == "Shared Wagon and Boat", "the Shared Wagon and Boat")
	_check(Travel.water(Travel.find("Forway", "Flatland")) == "none" and Travel.ways_for(save, Travel.find("Forway", "Flatland")).has("walk"), "Forway to Flatland is still walked")


func _test_villages() -> void:
	_check(Travel.is_village("Minala") and not Travel.off_limits("Minala"), "Minala is a village Sinoi can go to")
	_check(Travel.fishing("Minala").map(func(f): return str(f.water)) == ["F5"], "Minala fishes the Forkwaters")
	var up := Travel.find("Deltacross", "Minala")
	_check(int(up.get("circles", 0)) == 3 and Travel.water(up) == "all", "Deltacross to Minala: 3 circles by boat")
	var circles := Travel.circles("Deltacross", "Minala")
	_check(circles.size() == 3, "its circles are on the map")


## Fork Point is no longer a travel option (Deovandski, 2026-12-22: "Remove
## ForkPoint as a travel option on the map."; places.json travel.left_out):
## not on the map, no trip to or through it, and a save standing there wakes
## in Minala.
func _test_fork_point_left_out() -> void:
	_check(Travel.place("Fork Point").is_empty(), "Fork Point is not a place on the map")
	_check(not Travel.places().any(func(p): return str(p.id) == "Fork Point"), "nor in the map's list of places")
	_check(Travel.find("Minala", "Fork Point").is_empty() and Travel.find("Forway", "Fork Point").is_empty(), "no trip goes to Fork Point")
	_check(not Travel.routes().any(func(r): return str(r.from) == "Fork Point" or str(r.to) == "Fork Point"), "its roads are dropped")
	for leg in Travel.find("Minala", "Forway").get("legs", []):
		_check(str(leg.to) != "Fork Point" and str(leg.from) != "Fork Point", "Minala to Forway doesn't pass through it")
	_check(Travel.here("Fork Point") == "Minala" and Travel.here("Minala") == "Minala", "a save at Fork Point is moved to Minala")
	_check(Travel.here("Nowhere") == Travel.start(), "a place the game doesn't know is moved to the start")
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Fork Point"
	var sm = SaveManagerScript.new()
	_check(sm.apply_json(JSON.stringify(save), 0).ok and str(sm.data.location) == "Minala", "loading a save at Fork Point puts Sinoi in Minala")
	save.location = "SweetLake"
	_check(sm.apply_json(JSON.stringify(save), 0).ok and str(sm.data.location) == "Sweetlake", "a save at SweetLake, as the town was written before, stands in Sweetlake")
	sm.free()
	var port := Achievements.entry("every_port")
	var before := Achievements.progress(save, port)
	Achievements.add_to_set(save, "places", "Fork Point")
	_check(Achievements.progress(save, port) == before, "a visit to Fork Point no longer counts toward Every Port")
	Achievements.add_to_set(save, "places", "Minala")
	_check(Achievements.progress(save, port) == before + 1, "a visit to Minala still does")


## The boat from Minala to Forway passes Fork Point without stopping, so the
## trip stays 4 circles (Deovandski, 2026-12-22, HusbandOutWorld World Lore
## Q&A › World Map, M28: "4) ok"): 3 up the river, then Fork Point's 1 to
## Forway, as one road (Travel._pass_through), never 10 by Deltacross.
func _test_boat_past_fork_point() -> void:
	var by_boat := Travel.find("Minala", "Forway")
	_check(int(by_boat.get("circles", 0)) == 4 and (by_boat.get("legs", []) as Array).size() == 1, "Minala to Forway is one road of 4 circles, past Fork Point")
	_check(Travel.circles("Minala", "Forway").size() == 4, "its 4 circles are on the map")
	_check(Travel.water(by_boat) != "none", "it goes by boat")
