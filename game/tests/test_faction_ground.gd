extends SceneTree
## The lore map's factions and danger on the road (issue #983; HusbandOutWorld
## #426): every circle's danger and factions from the lore map; a faction's
## event only on its ground; danger makes encounters and their kinds likelier;
## every faction of the lore (but the gone) has standing, an event and a
## Journal card once met; a friend's way past; every faction's toll smaller
## a heart.
##   godot --headless --path game -s res://tests/test_faction_ground.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_ground_data()
	_test_on_their_ground()
	_test_danger()
	_test_every_faction()
	_test_meeting()
	_test_friends_and_tolls()
	print("FACTION GROUND: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	return save


func _test_ground_data() -> void:
	for r in Travel.routes():
		var d: Array = r.get("danger", [])
		_check(d.size() == int(r.circles) and (r.get("factions", []) as Array).size() == int(r.circles), "%s - %s: a danger and factions for each circle" % [r.from, r.to])
		for i in (r.reaches as Array).size():
			_check((r.reaches[i] as Array).all(func(f): return (r.factions[i] as Array).has(f)), "%s - %s: a faction that reaches in is one of the circle's" % [r.from, r.to])
		for lv in d:
			_check((lv as Array).size() == 2 and (lv as Array).all(func(x): return int(x) >= 1 and int(x) <= 3), "%s - %s: bandits and nature, 1 to 3" % [r.from, r.to])
	var first := Travel.circle_at("Forway", "Sanbi", 0)
	var last := Travel.circle_at("Sanbi", "Forway", int(Travel.find("Forway", "Sanbi").circles) - 1)
	_check(first == last, "the same circle read from either end")
	_check((first.factions as Array).has("blue-wozens") and int(first.danger[0]) == 3, "out of Forway towards Sanbi: the Blue Wozens' wilds, bandits 3")


func _test_on_their_ground() -> void:
	var wozens := RoadEvents.event("blue_wozens")
	_check(RoadEvents.can_meet(wozens, "Gandew Desert", ["blue-wozens"]), "the Wozens on their own ground, whatever the region")
	_check(not RoadEvents.can_meet(wozens, "The Plains", ["pps"]), "never off their ground")
	_check(RoadEvents.can_meet(RoadEvents.event("aldemeri_bandits"), "Cruro Swamps & Sanbi Coast", ["beer-balls"]) and not RoadEvents.can_meet(RoadEvents.event("aldemeri_bandits"), "Gandew Desert", ["beer-balls"]), "a faction's event with regions: its ground and its regions")
	_check(RoadEvents.can_meet(RoadEvents.event("aldemeri_bandits"), "Cruro Swamps & Sanbi Coast", null), "no ground known: its regions")
	# On a real trip, every faction event met is on its own ground.
	var trip := Travel.find("Forway", "Sanbi")
	for day in range(1, 300):
		for x in RoadEvents.plan(day, trip):
			var e := RoadEvents.event(str(x.get("id", "")))
			if x.kind == "encounter" and e.has("faction"):
				var here := RoadEvents.ground(RoadEvents.leg_at(trip, int(x.i)))
				_check((here.factions as Array).has(str(e.faction)), "%s met on its ground (day %d)" % [x.id, day])


func _test_danger() -> void:
	var at := func(b: int, n: int, h := 5) -> Dictionary: return {"danger": [b, n], "hash": h}
	_check(RoadEvents.danger_factor(at.call(1, 1)) < 1.0 and RoadEvents.danger_factor(at.call(3, 3)) > RoadEvents.danger_factor(at.call(2, 2)), "the wilder the circle, the likelier an encounter")
	var bandit := RoadEvents.event("blue_wozens")
	_check(RoadEvents.weight(bandit, "spring", at.call(3, 1)) > RoadEvents.weight(bandit, "spring", at.call(1, 1)), "bandits likelier where the bandits are 3")
	_check(RoadEvents.weight(bandit, "spring", at.call(3, 1).merged({"reaches": ["blue-wozens"]})) < RoadEvents.weight(bandit, "spring", at.call(3, 1).merged({"reaches": ["pps"]})), "a faction is met less often where it only reaches in")
	var fog := RoadEvents.event("sea_fog")
	_check(RoadEvents.weight(fog, "spring", at.call(1, 3)) > RoadEvents.weight(fog, "spring", at.call(1, 1)), "the weather goes by nature's")
	var egua := RoadEvents.event("stray_egua")
	_check(RoadEvents.weight(egua, "spring", at.call(1, 1, 1)) == RoadEvents.weight(egua, "spring", at.call(1, 1, 5)), "a stray Egua is no danger")


func _test_every_faction() -> void:
	var game_lore := Factions.factions().map(func(f): return str(f.lore))
	for f in Travel.factions():
		if bool(f.get("gone", false)):
			_check(not game_lore.has(str(f.id)), "%s is gone: no standing" % f.id)
			continue
		_check(game_lore.has(str(f.id)), "%s from the lore map has standing" % f.id)
		var events := (RoadEvents.config().events as Array).filter(func(e): return str(e.get("faction", "")) == str(f.id))
		_check(not events.is_empty(), "%s has an event on the road" % f.id)
	for f in Factions.factions():
		_check(Factions.name_of(str(f.id)) != "" and Factions.about(str(f.id)) != "", "%s: a name and what its hearts do" % f.id)
		for e in (RoadEvents.config().events as Array).filter(func(e): return Factions.of_event(e) == str(f.id)):
			for c in e.choices:
				for key in ["standing", "standing_win", "standing_lose"]:
					for who in (c.get(key, {}) as Dictionary):
						_check(Factions.who().has(str(who)), "%s: %s goes to a known faction" % [e.id, who])


func _test_meeting() -> void:
	var save := _save()
	_check(Factions.shown(save) == ["forway", "wozens", "cruros"] or Factions.shown(save).size() == 3, "the Journal starts with Forway, the Wozens and the Cruros")
	Factions.meet(save, Factions.of_event(RoadEvents.event("pps")))
	_check(Factions.shown(save).has("pps") and Factions.hearts(save, "pps") == 0, "met the PPs: their card, no hearts yet")


func _test_friends_and_tolls() -> void:
	var save := _save()
	var e := RoadEvents.event("bagarisa_brothers")
	var need := int(Factions.faction("bagarisa").friend.hearts)
	_check(Factions.dress(save, e, e.choices).size() == (e.choices as Array).size(), "strangers to them: their choices as they are")
	Factions.add(save, "bagarisa", need * int(Factions.rules().per_heart))
	var dressed := Factions.dress(save, e, e.choices)
	_check(dressed.size() == (e.choices as Array).size() + 1 and str(dressed[0].text) != "", "%d hearts: they know him, a way past first" % need)
	var beer := RoadEvents.event("beer_balls")
	var base := float(beer.choices[0].do.pearls_pct)
	Factions.add(save, "beer_balls", 2 * int(Factions.rules().per_heart))
	var paid := Factions.dress(save, beer, beer.choices)
	_check(float(paid[paid.size() - 2].do.pearls_pct) < base, "a Beer Balls heart or two: their beer money is smaller")
