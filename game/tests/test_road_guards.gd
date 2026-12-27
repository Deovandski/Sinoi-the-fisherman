extends SceneTree
## Trouble on a protected trip (issue #1140): with guards it plays out by
## itself, at least 95% safe, and on a bad roll bandits take the balls he
## carries; the guild's crew can be left to it, less surely; every Shared Boat
## has a bunk and no more, and the Shared Wagon meets a few less bandits (#1162).
##   godot --headless --path game -s res://tests/test_road_guards.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
const GUARDED := ["private", "ride_escort", "merchant"]
var _failures := 0
var _checks := 0


func _initialize() -> void:
	await process_frame
	_test_who()
	_test_odds()
	_test_loss()
	_test_lets_by()
	_test_crew()
	_test_wagon_company()
	_test_shared_trips()
	print("ROAD GUARDS: %d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _save(pearls := 500) -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save.location = "Sanbi"
	save.pearls = pearls
	return save


func _trouble() -> Array:
	return (RoadEvents.config().events as Array).filter(func(e): return RoadGuards.is_trouble(e))


func _test_who() -> void:
	var save := _save()
	for way in GUARDED:
		for e in _trouble():
			_check(RoadGuards.meets(save, way, e), "%s: the guards meet %s" % [way, e.id])
		for id in ["merchants_camp", "cruro_hunters", "bagarisa_brothers", "bandit_leftovers", "falling_greenbread"]:
			_check(not RoadGuards.meets(save, way, RoadEvents.event(id)), "%s: %s is left to Sinoi" % [way, id])
	for way in ["shared", "walk", "ride", "half_cruro"]:
		_check(not RoadGuards.meets(save, way, RoadEvents.event("blue_wozens")), "%s: no guards" % way)
	for id in ["blue_wozens", "aldemeri_bandits", "smugglers", "beer_balls"]:
		_check(RoadGuards.is_trouble(RoadEvents.event(id)), "%s is trouble" % id)
	ForwayEscort.book(save, true)
	var wozens := RoadEvents.event("blue_wozens")
	_check(RoadGuards.meets(save, "shared", wozens, true) and not RoadGuards.meets(save, "shared", wozens), "a booked Forway escort counts once he leaves")
	ForwayEscort.set_off(save)
	_check(RoadGuards.who(save, "shared", wozens) == ["forway"] and RoadGuards.who(save, "private", wozens) == ["escort", "forway"], "on the road it's with him, beside any other guards")
	_check(not RoadGuards.meets(save, "shared", RoadEvents.event("sea_fog")), "it only knows its bandits")


## How often the guards hold, over every circle of a long trip and 400 days.
func _share(save: Dictionary, way: String, e: Dictionary, crew := false) -> float:
	var trip := Travel.find("Sanbi", "Tastyleaf")
	var held := 0
	var all := 0
	for day in range(1, 401):
		for i in int(trip.circles):
			var leg := RoadEvents.leg_at(trip, i)
			var ok := RoadGuards.crew_holds(day, leg) if crew else RoadGuards.holds(save, way, e, day, leg)
			_same = _same and ok == (RoadGuards.crew_holds(day, leg) if crew else RoadGuards.holds(save, way, e, day, leg))
			held += int(ok)
			all += 1
	return float(held) / all

var _same := true


func _test_odds() -> void:
	var save := _save()
	var wozens := RoadEvents.event("blue_wozens")
	_check(RoadGuards.chance("guards") >= 0.95, "at least 95% safe")
	var one := _share(save, "private", wozens)
	_check(one >= 0.95 and one < 1.0, "guards hold %.1f%% of the time" % (one * 100.0))
	save.play.forway_escort = "on"
	var two := _share(save, "private", wozens)
	_check(two > one, "with a Forway escort too, %.2f%%" % (two * 100.0))
	var crew := _share(save, "shared", wozens, true)
	_check(crew > 0.75 and crew < one, "a crew holds %.1f%% of the time" % (crew * 100.0))
	_check(_same, "the same roll for the same day and circle")


func _test_loss() -> void:
	var rng := RandomNumberGenerator.new()
	for e in _trouble():
		var save := _save(500)
		save.play.energy = 5
		var stored := Bank.deposit(save, 100)
		var lines := RoadEvents.apply(save, RoadGuards.loss(e), rng)
		_check(str(lines[0].what) == "said" and lines.size() > 1, "%s: it says what happened and what it cost (%s)" % [e.id, lines])
		if str(e.kind) == "bandits":
			_check(int(save.pearls) == 0 and Bank.stored(save) == stored, "%s take what he carries, not what Forway keeps" % e.id)
		else:
			_check(int(save.pearls) >= 385, "%s takes no purse (%d left)" % [e.id, int(save.pearls)])


func _test_lets_by() -> void:
	var trip := Travel.find("Sanbi", "Tastyleaf")
	var broke := _save(0)
	var friend := _save(500)
	var wozens := RoadEvents.event("blue_wozens")
	for n in 40:
		Factions.add(friend, Factions.of_event(wozens), 5)
	var has_friend := Factions.is_friend(friend, wozens)
	for day in range(1, 200):
		var leg := RoadEvents.leg_at(trip, day % int(trip.circles))
		if not RoadGuards.holds(broke, "private", wozens, day, leg):
			_check(false, "an empty purse isn't robbed")
		if has_friend and not RoadGuards.holds(friend, "private", wozens, day, leg):
			_check(false, "nor a friend")
	_check(not Factions.is_friend(_save(), wozens), "a stranger isn't their friend")


func _test_crew() -> void:
	_check(Travel.WAYS.filter(func(w): return Travel.has_crew(w)) == ["half_cruro"], "only the guild's crew takes trouble off him (issue #1162)")
	for e in _trouble():
		_check(not RoadGuards.alone(e).is_empty() or str(e.id) == "bandit_leftovers", "%s costs him something when the crew fails" % e.id)
	var save := _save()
	_check(Travel.has_bunk(save, "shared", true) and not Travel.has_bunk(save, "shared"), "a bunk on the Shared Boat, not on the Shared Wagon")
	_check(Travel.has_bunk(save, "private") and Travel.has_bunk(save, "half_cruro"), "and on the others as before")


## The Shared Wagon (issue #1162): about one bandit in five lets it by, on
## land only, and nothing else changes on the road.
func _test_wagon_company() -> void:
	var fewer := Travel.fewer_bandits("shared")
	_check(Travel.WAYS.filter(func(w): return Travel.fewer_bandits(w) > 0.0) == ["shared"], "only the Shared Wagon")
	_check(fewer > 0.0 and fewer < 0.5, "a bit less, not a lot (%.2f)" % fewer)
	var met := 0
	var gone := 0
	var odd := []
	for to in ["Forway", "Freeish"]:
		var trip := Travel.trip_for("Sanbi", to, "shared")
		for day in range(1, 1500):
			for i in int(trip.circles):
				var alone := RoadEvents.roll(day, trip, i)
				var wagon := RoadEvents.roll(day, trip, i, 0.0, false, fewer)
				var e := RoadEvents.event(str(alone.get("id", ""))) if str(alone.get("kind", "")) == "encounter" else {}
				var bandits := RoadGuards.is_trouble(e) and str(e.kind) == "bandits"
				met += int(bandits)
				if wagon != alone:
					gone += 1
					if not bandits or not wagon.is_empty():
						odd.append([day, i, alone, wagon])
	_check(odd.is_empty(), "only bandits stay away, and nothing comes instead (%s)" % [odd.slice(0, 2)])
	_check(met > 200 and absf(float(gone) / met - fewer) < 0.06, "%d of %d bandits let the wagon by" % [gone, met])
	var sea := Travel.trip_for("Sanbi", "Tastyleaf", "shared")
	for day in range(1, 1500):
		for i in int(sea.circles):
			var leg := RoadEvents.leg_at(sea, i)
			if Travel.water_on(str(leg.from), str(leg.to), int(leg.k), str(leg.get("via", ""))) and RoadEvents.roll(day, sea, i) != RoadEvents.roll(day, sea, i, 0.0, false, fewer):
				_check(false, "the Shared Boat meets as many (day %d, circle %d)" % [day, i])
				return


## Nobody rides through a place Sinoi won't go to: Forway to Tastyleaf by
## Sanbi and the ocean, never by Hifuna (Deovandski, 2026-12-25).
func _test_shared_trips() -> void:
	for from in ["Forway", "Sanbi", "Waterfall", "Freeish", "Sundeath"]:
		for way in ["shared", "private", "merchant"]:
			var stops: Array = Travel.trip_for(from, "Tastyleaf", way).get("legs", []).map(func(l): return str(l.to))
			_check(stops.back() == "Tastyleaf" and not stops.has("Hifuna"), "%s to Tastyleaf, %s: %s" % [from, way, stops])


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)
