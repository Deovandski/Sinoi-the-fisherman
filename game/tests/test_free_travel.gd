extends SceneTree
## Travel almost anywhere (issue #1120; Deovandski, 2026-12-25: "I want to give
## more free will to the player"): Gandew by the desert, Aldemeri past the end
## of the roads, more trouble there, and never a place he can't leave.
##
##   godot --headless --path game -s res://tests/test_free_travel.gd

var _failed := 0
var _checked := 0


func _init() -> void:
	_test_gandew()
	_test_aldemeri_way()
	_test_off_road_nights()
	_test_off_road_danger()
	_test_never_stuck()
	_test_warnings()
	print("%d checks, %d failed" % [_checked, _failed])
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("FAILED: " + what)


## Gandew is a town like any other, without fishing: both desert roads, every
## service of a capital, and trips that pass through it.
func _test_gandew() -> void:
	_check(not Travel.off_limits("Gandew") and Travel.fishing("Gandew").is_empty(), "Gandew is open, with nothing to fish")
	for pair in [["Flatland", 10], ["Sundeath", 19]]:
		for way in [[pair[0], "Gandew"], ["Gandew", pair[0]]]:
			var trip := Travel.find(way[0], way[1])
			_check(int(trip.get("circles", 0)) == pair[1] and trip.legs.size() == 1, "%s to %s is its own road of %d circles" % [way[0], way[1], pair[1]])
	_check(Travel.price(Travel.find("Flatland", "Gandew")) == 50, "no main road: 5 pearls a circle")
	_check(Travel.closed_road("Flatland", "Sundeath") != "", "the direct desert road stays closed")
	_check(Travel.find("Flatland", "Sundeath").legs.map(func(l): return str(l.to)) == ["Gandew", "Sundeath"], "Flatland to Sundeath goes by Gandew")
	var save := _save("Gandew", 100)
	var services: Array = TownServices.at(save, "Gandew").map(func(s): return str(s.id))
	for id in ["market", "embassy", "shark", "inn", "craft"]:
		_check(services.has(id), "Gandew has its %s (%s)" % [id, services])
	_check(Styles.has_shop("Gandew") and Food.has_restaurant("Gandew"), "a tailor and a restaurant in its market")
	_check(Styles.sold_at("Gandew").map(func(s): return str(s.id)) == ["desert", "gold_blanket"], "its tailor sells Gandew's own look and blanket")
	var gone := Travel.go(save, "Flatland")
	_check(bool(gone.ok) and str(save.location) == "Flatland" and int(save.pearls) == 50, "and he can go back out")


## Aldemeri has no road: along the nearest one, then 7 circles off it, as the
## World Lore goes to a place with none (30 Km a day, free).
func _test_aldemeri_way() -> void:
	_check(not Travel.off_limits("Aldemeri"), "Aldemeri is open")
	for pair in [["Sanbi", 13], ["Waterfall", 13], ["Cruro", 12]]:
		var trip := Travel.find(pair[0], "Aldemeri")
		_check(int(trip.get("circles", 0)) == pair[1] and Travel.off_road(trip) == 7, "%s to Aldemeri: %d circles, the last 7 off the road" % pair)
		_check(Travel.price(trip) == 5 * (int(pair[1]) - 7), "%s to Aldemeri: a fare only as far as the road goes" % pair[0])
		_check(Travel.circles(pair[0], "Aldemeri").size() == pair[1], "%s to Aldemeri has its circles on the map" % pair[0])
		for i in int(pair[1]):
			var there := bool(RoadEvents.spot_at(trip, i).get("off_road", false))
			_check(there == (i >= int(pair[1]) - 7), "circle %d from %s" % [i, pair[0]])
		var back := Travel.find("Aldemeri", pair[0])
		_check(bool(RoadEvents.spot_at(back, 0).get("off_road", false)) and not bool(RoadEvents.spot_at(back, 7).get("off_road", false)), "and the first 7 on the way back")
	_check(Travel.off_road(Travel.find("Sanbi", "Cruro")) == 0, "no other way leaves the road")
	# No trip between other towns cuts through Aldemeri.
	for a in ["Sanbi", "Cruro", "Waterfall", "Tastyleaf"]:
		for b in ["Sanbi", "Cruro", "Waterfall", "Tastyleaf"]:
			for leg in Travel.find(a, b).get("legs", []):
				_check(str(leg.to) != "Aldemeri", "%s to %s doesn't pass Aldemeri" % [a, b])
	for town in ["Sanbi", "Cruro", "Waterfall"]:
		_check(not Merchants.destinations(town).has("Aldemeri"), "no merchant in %s goes to the ruins" % town)


## Off the road he sleeps outside, whatever he paid for.
func _test_off_road_nights() -> void:
	var trip := Travel.find("Sanbi", "Aldemeri")
	var save := _save("Sanbi", 500)
	for way in ["shared", "private"]:
		for i in range(6, 13):
			var ids: Array = RoadNights.options(trip, i, "", save, way).map(func(o): return str(o.id))
			_check(ids.has(Inn.CAMPFIRE) and not ids.has(Inn.WAGON) and not ids.has(Inn.DECK), "%s, circle %d: a campfire, no bunk (%s)" % [way, i, ids])
	_check(RoadNights.options(trip, 0, "", save, "private").any(func(o): return str(o.id) == Inn.WAGON), "a bunk while the boat lasts")


## More trouble there, on the same rolls as any road, and the ruins' own bandits.
func _test_off_road_danger() -> void:
	var trip := Travel.find("Sanbi", "Aldemeri")
	var spot := RoadEvents.spot_at(trip, 9)
	var road := spot.duplicate()
	road.off_road = false
	_check(is_equal_approx(RoadEvents.danger_factor(spot), 2.0 * RoadEvents.danger_factor(road)), "an encounter is twice as likely off the road")
	var met := RoadEvents.events_in(str(spot.region), spot.factions, int(spot.hash), spot).map(func(e): return str(e.id))
	_check(met.has("aldemeri_bandits"), "the Aldemeri bandits are met there (%s)" % [met])
	var off := 0.0
	var on := 0.0
	for i in 13:
		var p := float(RoadEvents.odds("summer", trip, i).encounter)
		if i >= 6:
			off += p / 7.0
		else:
			on += p / 6.0
	_check(off > on * 1.5, "more trouble past the end of the road (%.2f a circle, %.2f before)" % [off, on])
	for day in 40:
		_check(RoadEvents.roll(day, trip, 9) == RoadEvents.roll(day, trip, 9), "the same roll on day %d" % day)
	# Every circle off the road and in the desert has something to meet.
	for t in [trip, Travel.find("Flatland", "Gandew"), Travel.find("Gandew", "Sundeath")]:
		for i in int(t.circles):
			var s := RoadEvents.spot_at(t, i)
			_check(not RoadEvents.events_in(str(s.region), s.factions, int(s.hash), s).is_empty(), "%s to %s, circle %d" % [t.from, t.to, i])


## Broke where there's nothing to earn a ball from, he works his passage; with
## the fare, or in a town with a market, he can't.
func _test_never_stuck() -> void:
	for place in Travel.places():
		var from := str(place.id)
		if Travel.off_limits(from):
			continue
		var save := _save(from, 0)
		var lost := not Market.has_market(from) and not Loans.has_embassy(from)
		var way_out := false
		for p in Travel.places():
			var trip := Travel.find(from, str(p.id))
			if trip.is_empty():
				continue
			var ways := Travel.ways_for(save, trip)
			_check(ways.has("walk") == (lost or Travel.water(trip) == "none"), "%s to %s, broke: %s" % [from, p.id, ways])
			way_out = way_out or ways.any(func(w): return Travel.price_for(save, trip, w) == 0 and Travel.can_climb(save, trip, w))
		_check(way_out or not lost, "%s can be left without a ball" % from)
	var home := Travel.find("Aldemeri", "Sanbi")
	_check(not Travel.ways_for(_save("Aldemeri", 200), home).has("walk"), "with the fare he pays it")
	_check(Travel.way_name("walk", home) == "Work his passage" and Travel.way_name("walk", Travel.find("Forway", "Flatland")) == "Walk", "it's called what it is")
	var broke := _save("Aldemeri", 0)
	_check(bool(Travel.go(broke, "Sanbi", "walk").ok) and str(broke.location) == "Sanbi", "and he gets home")


## The map says what the way is like before he goes.
func _test_warnings() -> void:
	_check(RoadEvents.warnings(Travel.find("Sanbi", "Forway")).is_empty(), "nothing to say of a plain road")
	var off: Array = RoadEvents.warnings(Travel.find("Sanbi", "Aldemeri"))
	_check(off.size() == 1 and int(off[0].count) == 7, "7 circles with no road to Aldemeri")
	var desert: Array = RoadEvents.warnings(Travel.find("Gandew", "Sundeath"))
	_check(desert.size() == 1 and int(desert[0].count) > 10, "the desert between Gandew and Sundeath (%s)" % [desert])


func _save(at: String, pearls: int) -> Dictionary:
	var save: Dictionary = preload("res://scripts/autoload/save_manager.gd").default_data()
	save.location = at
	save.pearls = pearls
	return save
