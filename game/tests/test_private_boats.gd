extends SceneTree
## No shared boat to Cruro or Aldemeri, and the Half-Cruro guild's boats, locked to a stranger
## (issue #1130; Deovandski, 2026-12-26: "there is no shared boat on the path to
## aldemeri or cruro, only private boat").
##
##   godot --headless --path game -s res://tests/test_private_boats.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _checks := 0
var _failures := 0


func _init() -> void:
	_test_no_shared_boat()
	_test_tastyleaf()
	_test_other_roads()
	_test_half_cruro()
	_test_never_stuck()
	_test_merchants()
	_test_hifuna()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_no_shared_boat() -> void:
	for town in ["Sanbi", "Waterfall", "Tastyleaf", "Forway"]:
		for to in ["Cruro", "Aldemeri"]:
			for pair in [[town, to], [to, town]]:
				var save := _save(pair[0], 5000)
				var ways := Travel.ways_for(save, Travel.find(pair[0], pair[1]))
				_check(not ways.has("shared") and not ways.has("walk") and ways.has("private"), "%s to %s: a private boat only (%s)" % [pair[0], pair[1], ways])
				_check(str(Travel.go(save, pair[1], "shared").reason) == "no_route" and int(save.pearls) == 5000, "%s to %s: no shared boat to pay for" % pair)
				_check(bool(Travel.go(save, pair[1], "private").ok) and str(save.location) == pair[1], "%s to %s by private boat" % pair)
	for r in Travel.routes():
		if Travel.private_only(str(r.from), str(r.to)) and not Travel.off_limits(str(r.from)) and not Travel.off_limits(str(r.to)):
			var on_land := range(int(r.circles)).any(func(k): return not Travel.water_on(str(r.from), str(r.to), k) and not bool(Travel.circle_at(str(r.from), str(r.to), k).get("off_road", false)))
			_check(not on_land, "%s to %s is all by boat: no shared wagon lost there" % [r.from, r.to])
	var ruins := Travel.trip_for("Sanbi", "Aldemeri", "private")
	_check(Travel.way_name("private", ruins) == "Private Boat", "a boat to Aldemeri, then on foot: no wagon (%s)" % Travel.way_name("private", ruins))
	_check(Travel.way_name("shared", Travel.find("Freeish", "Deltacross")) == "Shared Wagon and Boat", "a road that's partly land keeps its wagon")


func _test_tastyleaf() -> void:
	var shared := Travel.trip_for("Sanbi", "Tastyleaf", "shared")
	var private := Travel.trip_for("Sanbi", "Tastyleaf", "private")
	_check(shared.legs.size() == 1 and int(shared.circles) == 26, "the shared boat goes by the ocean (%s)" % [shared])
	_check(private.legs.size() == 2 and str(private.legs[0].to) == "Cruro" and int(private.circles) == 15, "the private boat goes through Cruro (%s)" % [private])
	var save := _save("Sanbi", 5000)
	_check(Travel.ways_for(save, shared) == Travel.ways_for(save, private), "the same ways to pick, whichever road is shown")
	_check(Travel.price_for(save, private, "private") > Travel.price_for(save, shared, "shared"), "faster costs more")
	var gone := Travel.go(save, "Tastyleaf", "shared")
	_check(int(gone.trip.circles) == 26 and int(save.pearls) == 5000 - Travel.price_for(_save("Sanbi", 0), shared, "shared"), "he sails and pays the ocean's 26 circles")
	_check(int(Travel.go(_save("Sanbi", 5000), "Tastyleaf", "private").trip.circles) == 15, "and 15 on his own boat")


## Every other pair of towns keeps a shared way, on roads the shared boat runs.
func _test_other_roads() -> void:
	var towns := Travel.places().map(func(p): return str(p.id)).filter(func(id): return not Travel.off_limits(id))
	for a in towns:
		for b in towns:
			if a == b or Travel.private_only(a, b):
				continue
			var trip := Travel.trip_for(a, b, "shared")
			_check(not trip.is_empty(), "%s to %s has a shared way" % [a, b])
			_check(trip.get("legs", []).all(func(leg): return not Travel.private_only(str(leg.from), str(leg.to))), "%s to %s keeps off the private roads" % [a, b])
			_check(int(Travel.trip_for(a, b, "private").circles) <= int(trip.circles), "%s to %s: a private way is never longer" % [a, b])


func _test_half_cruro() -> void:
	var save := _save("Sanbi", 5000)
	for pair in [["Sanbi", "Cruro"], ["Cruro", "Sanbi"], ["Cruro", "Tastyleaf"], ["Tastyleaf", "Cruro"], ["Sanbi", "Tastyleaf"], ["Tastyleaf", "Sanbi"]]:
		_check(Travel.ways_for(save, Travel.find(pair[0], pair[1])).has("half_cruro"), "%s to %s shows the Half-Cruro boat" % pair)
	for pair in [["Sanbi", "Forway"], ["Waterfall", "Cruro"], ["Sanbi", "Aldemeri"], ["Forway", "Cruro"]]:
		_check(not Travel.ways_for(save, Travel.find(pair[0], pair[1])).has("half_cruro"), "%s to %s doesn't" % pair)
	_check(Travel.locked(save, "half_cruro") and not Travel.locked(save, "private"), "it's locked, and only it")
	_check(Travel.price_for(save, Travel.trip_for("Sanbi", "Cruro", "half_cruro"), "half_cruro") == 80, "it says what a friend would pay")
	_check(str(Travel.ways_for(save, Travel.find("Sanbi", "Cruro"))[0]) != "half_cruro", "it's never the way picked first")
	var no := Travel.go(save, "Cruro", "half_cruro")
	_check(not no.ok and str(no.reason) == "locked" and int(save.pearls) == 5000 and str(save.location) == "Sanbi", "he can't leave on it")


## Broke in Cruro or Aldemeri, with no market and no shared boat, he can still leave.
func _test_never_stuck() -> void:
	for from in ["Cruro", "Aldemeri"]:
		var save := _save(from, 0)
		_check(Travel.ways_for(save, Travel.find(from, "Sanbi")).has("walk"), "%s, broke: he works his passage" % from)
		_check(bool(Travel.go(save, "Sanbi", "walk").ok) and str(save.location) == "Sanbi", "and gets home from %s" % from)


## A merchant takes the shared boat's road, and seldom goes to Cruro; nor does
## Sinoi on his Egua (Deovandski, 2026-12-31, #1175).
func _test_merchants() -> void:
	_check(int(Travel.trip_for("Sanbi", "Tastyleaf", "merchant").circles) == 26, "merchants to Tastyleaf go by the ocean")
	for ends in [["Sanbi", "Cruro"], ["Cruro", "Sanbi"], ["Cruro", "Tastyleaf"], ["Waterfall", "Cruro"], ["Cruro", "Aldemeri"]]:
		for way in ["merchant", "ride", "ride_escort"]:
			_check(Travel.trip_for(ends[0], ends[1], way).is_empty(), "%s to %s: not by %s" % [ends[0], ends[1], way])
		var rider := _save(ends[0], 5000)
		Egua.give(rider, str(Egua.kinds()[0].id))
		rider.play.offer = {"at": ends[0], "day": int(rider.play.day), "to": ends[1]}
		var ways := Travel.ways_for(rider, Travel.find(ends[0], ends[1]))
		_check(ways.has("private") and not ways.has("ride") and not ways.has("ride_escort") and not ways.has("merchant"), "%s to %s with an Egua: the private boat (%s)" % [ends[0], ends[1], ways])
		_check(bool(Travel.go(rider, ends[1], "private").ok), "and he gets there")
	_check(Travel.boats_only() == ["Cruro"] and Merchants.destinations("Cruro").is_empty() and not Merchants.destinations("Sanbi").has("Cruro"), "no merchant offers a ride to Cruro, or from it")
	_check(int(Travel.trip_for("Sanbi", "Tastyleaf", "ride_escort").circles) == 26, "a rider to Tastyleaf keeps off Cruro")
	_check(not Travel.same_road(Travel.trip_for("Forway", "Tastyleaf", "private"), "merchant") and Travel.same_road(Travel.trip_for("Forway", "Tastyleaf", "shared"), "merchant"), "a guarded trip through Cruro isn't theirs")


## Hifuna is private only in the lore (issue #1145), and Sinoi still doesn't go there at all.
func _test_hifuna() -> void:
	var roads := Travel.routes().filter(func(r): return str(r.from) == "Hifuna" or str(r.to) == "Hifuna")
	_check(not roads.is_empty() and roads.all(func(r): return Travel.private_only(str(r.from), str(r.to))), "no shared wagon or boat on Hifuna's roads")
	_check(Travel.off_limits_why("Hifuna") == "danger", "and he refuses to go, too dangerous")


func _save(at: String, pearls: int) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = at
	save.pearls = pearls
	return save


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
