extends SceneTree
## Land games (issue #257): each runs on a real fish-game engine with its
## own words and tuning, the road plays only land games, and tuning a land
## game never touches the fish game it runs on.


var _failures := 0


func _init() -> void:
	var games := LandGames.entries()
	_check(games.size() >= 6, "there are land games (%d)" % games.size())
	var ids := {}
	for g in games:
		var id := str(g.get("id", ""))
		_check(id != "" and not ids.has(id), "%s: a unique id" % id)
		ids[id] = true
		_check(str(g.get("name", "")) != "" and str(g.get("hint", "")) != "", "%s: a name and a hint" % id)
		_check(not FightCatalog.entry(str(g.get("engine", ""))).is_empty(), "%s: runs on a real fish game ('%s')" % [id, g.get("engine", "")])
		_check(FightCatalog.entry(id).is_empty(), "%s: not also a fish game's id" % id)
		_check(not str(g.hint).to_lower().contains("fish") and not str(g.hint).to_lower().contains("lure"), "%s: its hint is about Sinoi, not a fish" % id)
		var mode := LandGames.create(id, 120.0)
		_check(mode != null, "%s: builds" % id)
		var r := LandGames.rules(id)
		_check(r.start > 0.0 and r.start < 1.0 and r.time > 0.0 and r.difficulty >= 0.0 and r.difficulty <= 1.0, "%s: sane rules %s" % [id, r])

	# What they draw (issue #262): Sinoi, his boat or a beast, not a fish.
	for g in games:
		var hero := str(g.get("hero", ""))
		_check(hero in ["", "sinoi", "boat", "beast"] and (hero == "" or LandGames.hero_art(hero) != null), "%s draws %s" % [g.id, hero if hero != "" else "its engine's own picture"])
	_check(LandGames.create("run_for_it", 120.0).hero != null and FightCatalog.create("leap_hold", 120.0).hero == null, "a land game draws Sinoi; its fish game still draws the fish")
	_check(LandGames.create("sneak_across", 120.0, {}, -1.0, "boat").hero == LandGames.hero_art("boat"), "the sea fog's Sneak Across draws the boat")

	# The road plays land games only.
	for e in RoadEvents.config().get("events", []):
		for c in e.get("choices", []):
			if c.has("play"):
				_check(ids.has(str(c.play)), "%s: '%s' plays a land game, not a fish game ('%s')" % [e.id, c.text, c.play])

	# A land game's own tuning replaces its engine's, and only for it.
	var before: Dictionary = (FightCatalog.entry("leap_hold").get("tuning", {}) as Dictionary).duplicate(true)
	var mode := LandGames.create("run_for_it", 120.0, {"speed": 1.0})
	_check(mode != null and FightCatalog.entry("leap_hold").get("tuning", {}) == before, "tuning a land game leaves the fish game alone")

	# Debug › Land games lists the events that use each game.
	_check(not LandTestScript.used_by("run_for_it").is_empty(), "the test screen names the events that play Run for It")

	_grill()
	_grill_rhythm()
	_ride_the_swell()

	if _failures == 0:
		print("All land game tests passed.")
	quit(1 if _failures > 0 else 0)


const LandTestScript := preload("res://scripts/land_test.gd")
const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")


## Grill the Fish's rhythm (#602): Perfects in a row build the rhythm and
## the sizzle; steam at the top; a beat let go scorches; a tap off the beat
## breaks it. Not a fish game.
func _grill_rhythm() -> void:
	_check(FightCatalog.entry("grill_spit").get("land_only", false) and not FightCatalog.entries().any(func(e): return e.id == "grill_spit"), "the Grill Spit is a land game's engine, not a fish game")
	var m := LandGames.create(Grill.GAME, 120.0, {}, 0.3)
	var dt := 1.0 / 60.0
	var meter := 0.0
	var heard := {}
	for f in int(8.0 / dt):
		var a: Dictionary = m.autoplay(dt)
		for t in a.get("touches", []):
			meter += m.touch(t[0], t[1], t[2])
		meter += m.step(dt, {})
		for snd in m.sounds:
			heard[snd] = true
		m.sounds.clear()
	_check(m.level == m.MAX_LEVEL and meter > 0.3, "on the beat: the rhythm builds to the top (level %d, meter %.2f)" % [m.level, meter])
	_check(heard.has("sizzle1") and heard.has("sizzle3") and heard.has("steam"), "the sizzle grows, and steam at the top (%s)" % [heard.keys()])
	# A beat let go by.
	var lost := 0.0
	for f in int(2.0 / dt):
		lost += m.step(dt, {})
	_check(m.level == 0 and lost < 0.0, "beats let go scorch and break the rhythm")
	# A tap between beats.
	var off: float = 0.0
	while absf(m.time - m._next_beat) < m.num("good", 0.1) * 2.0:
		m.step(dt, {})
	off = m.touch(0, m.handle(), true)
	_check(off < 0.0, "a tap off the beat drains")


## Grill the Fish (issue #430): by a fire only, small or medium fish only,
## never a Hash one; grilled well he wakes with more energy, burnt it's lost.
func _grill() -> void:
	_check(LandGames.entry(Grill.GAME).get("engine", "") == "grill_spit", "Grill the Fish turns the spit on its own rhythm game (#602)")
	_check(Grill.is_fire(Inn.CAMPFIRE) and Grill.is_fire(Inn.MERCHANTS) and Grill.is_fire(Inn.CAMP + "camp_tent" + Inn.FIRE), "a campfire, the merchants' fire and a camp by the fire are fires")
	_check(not Grill.is_fire(RoadNights.ROUGH) and not Grill.is_fire(Inn.DECK) and not Grill.is_fire(Inn.WAGON) and not Grill.is_fire(Inn.CAMP + "camp_tent"), "rough, on deck, a bunk and a camp away from the fire are not")
	_check(Grill.grillable(FishCatalog.entry("karkoi")) and Grill.grillable(FishCatalog.entry("sanbi")), "small and medium fish can be grilled")
	_check(not Grill.grillable(FishCatalog.entry("fihi")), "a heavy fish can't")
	_check(Grill.grillable(FishCatalog.entry("fihi" + FishCatalog.YOUNG_SUFFIX)), "a young heavy fish is medium: it can")
	_check(not Grill.grillable(FishCatalog.entry("hash_karkoi")), "a Hash fish is never eaten")
	_check(Grill.energy_of(FishCatalog.entry("sanbi")) > Grill.energy_of(FishCatalog.entry("karkoi")) and Grill.energy_of(FishCatalog.entry("karkoi")) > 0, "a medium fish fills him more than a small one")

	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	for id in ["karkoi", "sanbi", "sanbi", "fihi", "hash_karkoi"]:
		bag.add_to_hand(id, 0, {"fish": id, "size_cm": 30.0 if id != "sanbi" or bag.fish().size() < 2 else 20.0})
	save.play.backpack = bag.to_dict()
	var picks: Array = Grill.choices(save)
	var items := picks.map(func(c): return str(c.item))
	_check(items == ["sanbi", "karkoi"], "he can grill a Sanbi or a Karkoi, best first, one of each (%s)" % [items])
	var full := Skills.max_energy(save)
	save.play.energy = 2
	var bars := Grill.eat(save, "sanbi", true)
	_check(bars == Grill.energy_of(FishCatalog.entry("sanbi")), "grilled well, a Sanbi gives its bars (%d)" % bars)
	var left := Bags.backpack(save.play).fish().filter(func(p): return str(p.item) == "sanbi")
	_check(left.size() == 1 and float(left[0].data.size_cm) == 30.0, "the smaller Sanbi was eaten, the bigger one kept")
	Grill.wake_fed(save, bars)
	_check(int(save.play.energy) == mini(2 + bars, full), "he wakes with the meal's bars on top")
	save.play.energy = full
	Grill.wake_fed(save, bars)
	_check(int(save.play.energy) == full, "never more than full")
	_check(Grill.eat(save, "karkoi", false) == 0 and Grill.choices(save).map(func(c): return str(c.item)) == ["sanbi"], "burnt, the Karkoi is gone and gives nothing")
	_check(Grill.eat(save, "karkoi", true) == -1, "no Karkoi left to grill")


## Ride the Swell (issue #403): its own 25 s clock and its own copy of Wave
## Ride's tuning, so a middling player wins most rides and tuning the fish
## game leaves the escape alone.
func _ride_the_swell() -> void:
	_check(is_equal_approx(float(LandGames.rules("ride_the_swell").time), 25.0) and is_equal_approx(float(LandGames.rules("run_for_it").time), 20.0), "Ride the Swell has its own 25 s clock; the others keep 20 s")
	var own: Dictionary = LandGames.entry("ride_the_swell").get("tuning", {})
	for key in (FightCatalog.entry("wave_ride").get("tuning", {}) as Dictionary):
		_check(own.has(key), "Ride the Swell sets its own '%s', not Wave Ride's" % key)
	# The CPU at the road's difficulty: a middling player wins most rides, a
	# beginner doesn't (BotStress, issue #403's table).
	var mid := 0
	var low := 0
	for i in 10:
		mid += int(BotStress.fight({"id": "ride_the_swell", "land": true}, 3, 5, 500 + i).caught)
		low += int(BotStress.fight({"id": "ride_the_swell", "land": true}, 3, 3, 500 + i).caught)
	_check(mid >= 6, "skill 5 wins most rides (%d of 10)" % mid)
	_check(low <= 3, "skill 3 mostly loses (%d of 10)" % low)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
