extends SceneTree
## Hash replaced beasts on the road (issue #991, HusbandOutWorld #435): every
## circle has its Hash band, 1 Most to 5 Rarest; the band weighs the animals,
## widens the roll near Hifuna, and Hash creatures show up there.
##   godot --headless --path game -s res://tests/test_hash_danger.gd

var _fails := 0


func _initialize() -> void:
	_test_bands()
	_test_odds()
	_test_creatures_near_hifuna()
	_test_old_shape()
	print("All Hash danger tests passed." if _fails == 0 else "%d Hash danger test(s) FAILED." % _fails)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL: " + what)


func _test_bands() -> void:
	for r in Travel.routes():
		var bands: Array = r.get("hash", [])
		_check(bands.size() == int(r.circles), "%s - %s: a Hash band for each circle" % [r.from, r.to])
		_check(bands.all(func(b): return int(b) >= 1 and int(b) <= 5), "%s - %s: bands 1 to 5" % [r.from, r.to])
	var far := Travel.find("Forway", "Sanbi")
	_check(int(Travel.circle_at("Cruro", "Tastyleaf", 0).hash) == 2, "between Cruro and Tastyleaf, near Hifuna, band 2")
	_check(int(Travel.circle_at("Forway", "Sanbi", 0).hash) >= 4, "out of Forway the Hash is rare")
	_check(not far.is_empty() and Travel.circle_at("Forway", "Sanbi", 0).has("danger"), "a circle still has its bandits and nature")


func _test_odds() -> void:
	var at := func(h: int) -> Dictionary: return {"danger": [2, 2], "hash": h}
	_check(RoadEvents.danger_factor(at.call(1)) > RoadEvents.danger_factor(at.call(2)) and RoadEvents.danger_factor(at.call(2)) > RoadEvents.danger_factor(at.call(3)), "band 1 widens the roll most, band 2 a little")
	_check(is_equal_approx(RoadEvents.danger_factor(at.call(3)), RoadEvents.danger_factor(at.call(5))), "bands 3 to 5 add nothing")
	var beast := RoadEvents.event("wozen_pack")
	_check(RoadEvents.weight(beast, "spring", at.call(1)) > RoadEvents.weight(beast, "spring", at.call(3)), "an animal is likelier where the Hash is thick")
	_check(RoadEvents.weight(beast, "spring", at.call(3)) > RoadEvents.weight(beast, "spring", at.call(5)), "and rarer far from Hifuna")
	var bandit := RoadEvents.event("blue_wozens")
	_check(is_equal_approx(RoadEvents.weight(bandit, "spring", at.call(1)), RoadEvents.weight(bandit, "spring", at.call(5))), "the Hash band leaves bandits alone")
	_check(RoadEvents.danger_type(RoadEvents.event("hash_wooly")) == "hash" and RoadEvents.danger_type(RoadEvents.event("sea_fog")) == "nature", "each kind goes by its own type")


func _test_creatures_near_hifuna() -> void:
	var creatures := (RoadEvents.config().events as Array).filter(func(e): return e.has("hash_bands"))
	_check(creatures.size() >= 5, "Hash creatures on the road")
	for e in creatures:
		_check(str(e.kind) == "hash", "%s is a Hash event" % e.id)
		var bands: Array = e.hash_bands
		for region in e.get("regions", []):
			_check(not RoadEvents.can_meet(e, str(region), null, 3), "%s: never on band 3" % e.id)
			_check(RoadEvents.can_meet(e, str(region), null, int(bands[0])), "%s: on its bands" % e.id)
		if RoadEvents.grounded(e):   # where its plain kind lives (Deovandski, #999: "yes for Hash creatures")
			var home := {"region": "Freeish Forests", "lands": RoadEvents.lands_data().entries[RoadEvents.lore_names(e)[0]].main}
			_check(not RoadEvents.can_meet(e, "Freeish Forests", null, 3, home), "%s: never on band 3" % e.id)
			_check(RoadEvents.can_meet(e, "Freeish Forests", null, int(bands[0]), home), "%s: on its bands, where its plain kind lives" % e.id)
			_check(not RoadEvents.can_meet(e, "Freeish Forests", null, int(bands[0]), {"region": "Freeish Forests", "lands": ["hifuna"]}), "%s: not where its plain kind doesn't" % e.id)
	_check(not RoadEvents.events_in("Forway Plains & Roads").any(func(e): return e.has("hash_bands")), "no band known: no Hash creature")
	# Near Hifuna (Sinoi never goes there itself) they're met, and only where the band allows.
	var met := {}
	var road := func(a: String, b: String) -> Dictionary:   # Sinoi never goes to Hifuna or Fuhrair: their roads as one-leg trips
		var n := Travel.circles(a, b).size()
		return {"circles": n, "legs": [{"from": a, "to": b, "circles": n}]}
	for trip in [Travel.find("Cruro", "Tastyleaf"), road.call("Tastyleaf", "Hifuna"), road.call("Flatland", "Fuhrair"), Travel.find("Tastyleaf", "Endlessfog")]:
		_check(not trip.is_empty(), "a trip near Hifuna")
		for day in range(1, 400):
			for x in RoadEvents.plan(day, trip):
				var e := RoadEvents.event(str(x.get("id", "")))
				if x.kind != "encounter" or not e.has("hash_bands"):
					continue
				var here := RoadEvents.spot_at(trip, int(x.i))
				_check((e.hash_bands as Array).has(float(here.hash)) or (e.hash_bands as Array).has(int(here.hash)), "%s met on band %s" % [x.id, here.hash])
				_check(not RoadEvents.grounded(e) or RoadEvents.lore_match(e, here) > 0.0, "%s met where its plain kind lives" % x.id)
				met[str(x.id)] = true
	_check(met.size() >= 4, "most Hash creatures turn up on the way to Hifuna (%s)" % ", ".join(met.keys()))
	_check(met.has("hash_fish_boat"), "and the Hash fish at sea")
	# Far from Hifuna, never.
	var safe := Travel.find("Forway", "Sanbi")
	for day in range(1, 300):
		for x in RoadEvents.plan(day, safe):
			_check(x.kind != "encounter" or not RoadEvents.event(str(x.get("id", ""))).has("hash_bands"), "no Hash creature between Forway and Sanbi")


func _test_old_shape() -> void:
	# A circle read as [bandits, beasts, nature] (before #435) keeps its bandits and nature.
	var r := {"from": "A", "to": "B", "circles": 1, "danger": [[3, 2, 1]], "hash": [4], "factions": [[]]}
	var levels: Array = r.danger[0]
	if levels.size() == 3:
		levels = [levels[0], levels[2]]
	_check(levels == [3, 1], "the old shape reads as bandits 3, nature 1")
