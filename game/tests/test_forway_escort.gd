extends SceneTree
## A Forway escort for the road (issue #968): booked at an embassy, its price
## (by the circles) added to the fare and paid when he leaves; on that trip
## the bandits who stop travellers are waved off, the road's rolls unchanged;
## gone when he arrives.
##   godot --headless --path game -s res://tests/test_forway_escort.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_price()
	_test_trip()
	_test_skips()
	print("FORWAY ESCORT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save.location = "Sanbi"
	save.pearls = 5000
	return save


func _test_price() -> void:
	var save := _save()
	var trip := Travel.find("Sanbi", "Forway")
	_check(not trip.is_empty(), "a road from Sanbi to Forway")
	var plain := Travel.price_for(save, trip, "shared")
	ForwayEscort.book(save, true)
	_check(ForwayEscort.booked(save), "booked")
	var with := Travel.price_for(save, trip, "shared")
	_check(with == plain + ForwayEscort.per_circle() * int(trip.circles), "the escort adds %d a circle (%d -> %d)" % [ForwayEscort.per_circle(), plain, with])
	var long := Travel.find("Sanbi", "Sundeath")
	if not long.is_empty() and int(long.circles) > int(trip.circles):
		_check(ForwayEscort.price(long) > ForwayEscort.price(trip), "a longer trip, a dearer escort")
	ForwayEscort.book(save, false)
	_check(Travel.price_for(save, trip, "shared") == plain, "cancelled: the plain fare again")


func _test_trip() -> void:
	var save := _save()
	ForwayEscort.book(save, true)
	var trip := Travel.find("Sanbi", "Forway")
	var cost := Travel.price_for(save, trip, "shared")
	var before := int(save.pearls)
	var r := Travel.go(save, "Forway", "shared")
	_check(bool(r.ok), "he leaves")
	_check(int(save.pearls) == before - cost, "the escort is paid with the fare")
	_check(ForwayEscort.with_him(save) and not ForwayEscort.booked(save), "it goes with him")
	ForwayEscort.done(save)
	_check(ForwayEscort.state(save) == "", "gone when he arrives")
	var r2 := Travel.go(save, "Sanbi", "shared")
	_check(bool(r2.ok) and not ForwayEscort.with_him(save), "the next trip has none unless booked again")


func _test_skips() -> void:
	for id in ["blue_wozens", "blue_wozens_night", "aldemeri_bandits", "smugglers"]:
		_check(ForwayEscort.skips(id) and not RoadEvents.event(id).is_empty(), "the escort waves off " + id)
	for id in ["wozen_pack", "merchants_camp", "bandit_leftovers"]:
		_check(not ForwayEscort.skips(id), "not " + id)
	# The road rolls the same with or without one (#636).
	var trip := Travel.find("Sanbi", "Forway")
	var a := JSON.stringify(RoadEvents.plan(7, trip))
	var save := _save()
	ForwayEscort.book(save, true)
	_check(a == JSON.stringify(RoadEvents.plan(7, trip)), "the same rolls on the road")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
