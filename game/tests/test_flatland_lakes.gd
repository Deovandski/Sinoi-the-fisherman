extends SceneTree
## The Flatland Lakes (issue #993, HusbandOutWorld #443/#444): F13, the ponds in
## Flatland's oasis, split from the Midridge Ponds. Flatland fishes it beside
## Lukewarm Lake, and the Rakili live there as in the Midridge Ponds.
##   godot --headless --path game -s res://tests/test_flatland_lakes.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _fails := 0


func _initialize() -> void:
	_test_water()
	_test_two_lakes()
	_test_who_lives_where()
	_test_trip_knows_its_lake()
	print("All Flatland Lakes tests passed." if _fails == 0 else "%d Flatland Lakes test(s) FAILED." % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: " + what)


func _test_water() -> void:
	var f13 := Waters.entry("F13")
	_check(str(f13.get("name", "")) == "Flatland Lakes" and str(f13.get("group", "")) == "fresh" and int(f13.get("band", 0)) == 4, "F13 is the Flatland Lakes, fresh, Hash band 4")
	_check(str(Waters.entry("F10").get("name", "")) == "Midridge Ponds", "the Midridge Ponds stay F10")


func _test_two_lakes() -> void:
	var lakes := Waters.spots_of("Flatland", "lake")
	_check(lakes.size() == 2, "Flatland has two lake spots")
	_check(lakes.map(func(f): return str(f.water)) == ["F1", "F13"], "Lukewarm Lake, then the Flatland Lakes")
	_check(lakes.all(func(f): return Travel.fishing_name(f) != Travel.kind_name("lake")), "each has its own name on the Where switch")
	_check(Waters.spots_of("Sundeath", "lake").size() == 1, "Sundeath keeps its one lake, the Midridge Ponds")


func _test_who_lives_where() -> void:
	var at := FishCatalog.at_place("Flatland").map(func(f): return str(f.id))
	_check(at.has("rakili") and at.has("fihi"), "Flatland's list has the Rakili and the Fihi")
	var ponds := Trip.pool("lake", false, "Flatland", "F13").map(func(f): return str(f.id))
	var lake := Trip.pool("lake", false, "Flatland", "F1").map(func(f): return str(f.id))
	_check(ponds.has("rakili") and not ponds.has("fihi"), "in the oasis ponds: Rakili, no Fihi")
	_check(lake.has("fihi") and not lake.has("rakili"), "on Lukewarm Lake: Fihi, no Rakili")
	_check(Trip.pool("lake", true, "Flatland", "F13").map(func(f): return str(f.id)).has("hash_rakili"), "Hash Rakili in the ponds at night")
	_check(Trip.pool("lake", false, "Sundeath").map(func(f): return str(f.id)).has("rakili"), "and still at Sundeath")


func _test_trip_knows_its_lake() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Flatland"
	save.play.energy = 5
	var lakes := Waters.spots_of("Flatland", "lake")
	var r := Trip.start(save, "Flatland", lakes[1])
	_check(bool(r.get("ok", false)), "a trip to the oasis ponds starts (%s)" % str(r.get("reason", "")))
	_check(str(save.play.trip.get("water", "")) == "F13" and str(save.play.trip.spot) == "flatland_lakes", "the trip knows it's the Flatland Lakes")
	_check(Waters.band("Flatland", "lake", str(save.play.trip.water)) == 4, "band 4 there")
	save.play.trip = {}
	save.play.energy = 5
	Trip.start(save, "Flatland", lakes[0])
	_check(str(save.play.trip.get("water", "")) == "F1", "Lukewarm Lake's trip knows its water too")
	save.play.trip = {}
	save.play.energy = 5
	Trip.start(save, "Sundeath", Waters.spots_of("Sundeath", "lake")[0])
	_check(not save.play.trip.has("water"), "a place with one lake leaves the trip as before")
