extends SceneTree
## Events on the road (issue #253): rolled like the weather, travel takes
## days, what events cost or give, and Danger sense.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	# Days on the road.
	var per := RoadEvents.circles_per_day()
	_check(RoadEvents.days_for(per) == 1 and RoadEvents.days_for(per + 1) == 2 and RoadEvents.nights_for(per * 3) == 2, "a day is %d circles; every day after the first ends with a night" % per)
	_check(RoadEvents.night_after(per - 1, per * 2) and not RoadEvents.night_after(per - 1, per), "the night falls after the day's last circle, but not at the end of the trip")

	# Rolled like the weather: the same day, road and circle always roll the same.
	var trip := Travel.find("Sanbi", "Triangle")
	_check(not trip.is_empty() and RoadEvents.plan(12, trip) == RoadEvents.plan(12, trip), "a trip's rolls never change (no rerolls)")
	var differs := false
	for day in range(1, 30):
		differs = differs or RoadEvents.plan(day, trip) != RoadEvents.plan(1, trip)
	_check(differs, "another day, another road")
	var encounters := 0
	var omens := 0
	var circles := 0
	for day in range(1, 200):
		for r in RoadEvents.plan(day, trip):
			if r.kind == "encounter":
				encounters += 1
				var e := RoadEvents.event(str(r.id))
				var region := str(RoadEvents.leg_at(trip, int(r.i)).region)
				_check((e.regions as Array).has(region), "%s happens in its own region (%s)" % [r.id, region])
			else:
				omens += 1
		circles += int(trip.circles)
	var rate := float(encounters) / circles
	_check(rate > 0.08 and rate < 0.2, "about one encounter every 6 to 8 circles (%.2f a circle)" % rate)
	_check(omens > 0, "and omens now and then")

	# The data: every choice does something or is played in a real mode.
	var regions := {}
	for r in Travel.routes():
		regions[str(r.region)] = true
	for e in RoadEvents.config().get("events", []):
		_check(str(e.get("source", "")) != "" and not (e.choices as Array).is_empty(), "%s has a West March source and choices" % e.id)
		for c in e.choices:
			if c.has("play"):
				_check(not FightCatalog.entry(str(c.play)).is_empty() and c.has("win") and c.has("lose"), "%s: '%s' plays a real mode" % [e.id, c.text])
			else:
				_check(c.has("do"), "%s: '%s' does something" % [e.id, c.text])
	for region in regions:
		if region != "Hifuna & the Far North":
			_check(not RoadEvents.events_in(str(region)).is_empty(), "%s has encounters" % region)
	var text := JSON.stringify(RoadEvents.config())
	_check(not text.contains("Pussy") and not text.contains("courtesan") and not text.contains("bastard"), "for all ages: none of the adult West March bits")

	_test_effects()
	_test_danger_sense()
	if _failures == 0:
		print("All road event tests passed.")
	quit(1 if _failures > 0 else 0)


func _save_with_fish() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 100
	var bag := Bags.backpack(save.play)
	for v in [5, 30, 12]:
		var p := bag.add_to_hand("sabala", 0, {"fish": "sabala", "value": v, "caught_at": "f%d" % v})
		bag.place(p, bag.first_fit(p))
	var hook := bag.add_to_hand("tackle_gilded_hook")
	bag.place(hook, bag.first_fit(hook))
	save.play.backpack = bag.to_dict()
	return save


func _test_effects() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var save := _save_with_fish()
	var lines := RoadEvents.apply(save, {"pearls_pct": 0.15, "min": 3}, rng)
	_check(int(save.pearls) == 85 and int(lines[0].amount) == -15, "a toll takes a share of the purse")
	save.pearls = 4
	RoadEvents.apply(save, {"pearls_pct": 0.1, "min": 5}, rng)
	_check(int(save.pearls) == 0, "never more than he has")
	save = _save_with_fish()
	lines = RoadEvents.apply(save, {"fish": -1}, rng)
	var left := Bags.backpack(save.play).fish()
	var values := left.map(func(p): return int(p.data.value))
	_check(left.size() == 2 and not values.has(30) and lines[0].what == "fish", "bandits take the best fish")
	lines = RoadEvents.apply(save, {"tackle": -1}, rng)
	var bag := Bags.backpack(save.play)
	_check(lines[0].what == "tackle" and bag.pieces.filter(func(p): return Gear.kind_of(str(p.item)) == "tackle").is_empty() and Gear.carried(bag).rod.id == "rod_light_pearl", "they can take tackle, never the rod")
	lines = RoadEvents.apply(save, {"tackle": -1}, rng)
	_check(lines[0].what == "nothing", "no tackle left: nothing to take")
	var p := Skills.progress(save)
	p.level = 3
	p.xp = 2
	RoadEvents.apply(save, {"xp": -5}, rng)
	_check(int(p.xp) == 0 and int(p.level) == 3, "losing XP never drops a level")
	save.play.energy = 3
	RoadEvents.apply(save, {"energy": -5}, rng)
	_check(int(save.play.energy) == 0, "energy never goes below empty")
	RoadEvents.apply(save, {"energy": 2}, rng)
	_check(int(save.play.energy) == 2, "and can come back")
	lines = RoadEvents.apply(save, {"days": 1, "trinket": 1}, rng)
	_check(lines.any(func(l): return l.what == "days") and not (save.play.trinkets as Dictionary).is_empty(), "a lost day is reported for the road to sleep; a trinket is added")


func _test_danger_sense() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var none := Skills.senses_danger(save)
	_check(not none.count and not none.names and int(none.slips) == 0, "no Danger sense: the road is a surprise")
	var p := Skills.progress(save)
	p.skills["danger"] = 1
	_check(Skills.senses_danger(save).count and not Skills.senses_danger(save).names, "a point: how many encounters wait")
	p.skills["danger"] = 2
	_check(Skills.senses_danger(save).names and int(Skills.senses_danger(save).slips) == 0, "two: what they are")
	p.skills["danger"] = 5
	_check(int(Skills.senses_danger(save).slips) == 3 and Skills.max_level("danger") == 5, "from three, slip past one more a point")
	_check(Skills.NAMES.has("danger") and Skills.new_progress().skills.has("danger"), "Danger sense is one of Sinoi's skills")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
	else:
		print("  ok   ", label)
