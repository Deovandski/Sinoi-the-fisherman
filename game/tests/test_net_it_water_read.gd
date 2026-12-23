extends SceneTree
## The fight's two beats (issue #740): Net It ends the fight of every fish
## that reaches 1 m (and their Hash versions), netting fills the meter and a
## splash drains it; Read the Water's signs are the same for the same spot and
## day, a pick where they meet is a good read, harder water has fewer and
## fainter signs, it's offered once per spot a day (never before a new game's
## first fish, #1068), the float is cast where he picked and comes closer from
## there, and a good read eases the first section only.

var _failures := 0


func _init() -> void:
	_test_big_fish_end_with_net_it()
	_test_net_it_nets_and_splashes()
	_test_same_signs()
	_test_good_read()
	_test_harder_water()
	_test_once_a_day()
	_test_not_before_the_first_fish()
	_test_cast_where_he_picked()
	_test_first_section_eased()
	if _failures == 0:
		print("NET IT AND WATER READ OK")
	quit(1 if _failures > 0 else 0)


func _test_big_fish_end_with_net_it() -> void:
	var with_net := 0
	for f in FishCatalog.entries():
		if bool(f.get("junk", false)):
			continue
		var sections: Array = f.get("sections", [])
		var ends: bool = not sections.is_empty() and str(sections[-1].mode) == "net_it"
		var big: bool = float((f.size_cm as Array).max()) >= 100.0
		var hash_of := str(f.get("hash_of", ""))
		if hash_of != "" and float((FishCatalog.entry(hash_of).size_cm as Array).max()) >= 100.0:
			big = true
		_check(ends == big, "%s ends with Net It only if it reaches 1 m (or its fish does)" % f.id)
		if ends:
			with_net += 1
	_check(with_net >= 40, "most big fish end with Net It (%d)" % with_net)


func _net(difficulty: float) -> FightMode:
	return FightCatalog.create("net_it", 120.0, {"seed": 4}, difficulty)


func _test_net_it_nets_and_splashes() -> void:
	var m := _net(0.0)
	var out := 0.0
	# Hold the net where it will land, and let go in the lift window.
	m.touch(0, Vector2(60, 80), true)
	var t := 0.0
	var netted := false
	while t < 6.0 and not netted:
		var at := Vector2(m.x_to if m.phase == 1 else m.x_from, 80.0)
		out += m.step(1.0 / 60.0, {0: at})
		if m.phase == 1 and m.phase_left <= m.num("lift", 0.3) * 0.5:
			out += m.touch(0, at, false)
			netted = m.netted
		t += 1.0 / 60.0
	_check(netted and out > 0.3, "a lift in the window under the fish nets it (%.2f)" % out)
	# A net left out of the water: the fish splashes back, and the meter drains.
	var m2 := _net(0.0)
	var drained := 0.0
	for i in 600:
		drained += m2.step(1.0 / 60.0, {})
	_check(drained < 0.0, "a fish that drops back into the water drains the meter (%.2f)" % drained)


func _test_same_signs() -> void:
	var k := WaterRead.key(5, {"place": "Sanbi", "kind": "shore", "spot": "sanbi_docks", "water": ""})
	var a := WaterRead.make_roll(k, 0.3)
	var b := WaterRead.make_roll(k, 0.3)
	_check(a.hold == b.hold and a.signs.size() == b.signs.size(), "the same spot and day read the same in every game (#636)")
	var c := WaterRead.make_roll(WaterRead.key(6, {"place": "Sanbi", "kind": "shore", "spot": "sanbi_docks", "water": ""}), 0.3)
	_check(c.hold != a.hold, "another day reads differently")


func _test_good_read() -> void:
	var r := WaterRead.make_roll("1|Sanbi|shore|sanbi_docks|", 0.2)
	_check(WaterRead.is_good(r, r.hold), "a pick where the signs meet is a good read")
	var far := Vector2(1.0, 1.0) - (r.hold as Vector2)
	_check(not WaterRead.is_good(r, far), "a pick far from it isn't")
	var edge := (r.hold as Vector2) + Vector2(float(r.radius) * 1.15, 0.0)
	_check(not WaterRead.is_good(r, edge) and WaterRead.is_good(r, edge, 1.3), "Generous timing widens a good read")
	for s in r.signs:
		if bool(s.decoy):
			continue
		var at: Vector2 = s.get("b", s.get("at", Vector2.ZERO))
		if str(s.kind) == "seam":
			at = Geometry2D.get_closest_point_to_segment(r.hold, s.a, s.b)
		_check(at.distance_to(r.hold) < float(r.radius), "every true sign leads to where fish hold (%s)" % s.kind)


func _test_harder_water() -> void:
	var easy := WaterRead.make_roll("2|Forway|ocean||S1", 0.0)
	var hard := WaterRead.make_roll("2|Forway|ocean||S1", 1.0)
	var true_easy: Array = easy.signs.filter(func(s): return not s.decoy)
	var true_hard: Array = hard.signs.filter(func(s): return not s.decoy)
	_check(true_easy.size() > true_hard.size(), "harder water shows fewer signs that lead to the fish")
	_check(float(true_hard[0].alpha) < float(true_easy[0].alpha), "and fainter ones")
	_check(hard.signs.any(func(s): return s.decoy) and not easy.signs.any(func(s): return s.decoy), "with decoys only when it's hard")
	_check(WaterRead.difficulty_for(true, 1) > WaterRead.difficulty_for(false, 0), "night and Hash water read harder")


func _test_once_a_day() -> void:
	var k := WaterRead.key(9, {"place": "Gandew", "kind": "river", "spot": "", "water": "F2"})
	var save := {"play": {"day": 9}}
	_check(WaterRead.due(save, k), "the first cast at a spot on a day reads the water")
	WaterRead.mark(save, k)
	_check(not WaterRead.due(save, k), "the next casts there that day don't")
	var reopened: Dictionary = JSON.parse_string(JSON.stringify(save))
	_check(not WaterRead.due(reopened, k), "nor after closing the game and opening it again")
	_check(WaterRead.due({"play": {"day": 9}}, k), "another game reads its own")
	save.play.day = 10
	_check(WaterRead.due(save, WaterRead.key(10, {"place": "Gandew", "kind": "river", "spot": "", "water": "F2"})), "the next day it reads again")


func _test_not_before_the_first_fish() -> void:
	var save := {"play": {"day": 1, "guide": FirstCatch.NEW}}
	_check(not WaterRead.taught(save), "a new game's first trip doesn't read the water")
	FirstCatch.started(save)
	_check(not WaterRead.taught(save), "nor any trip before the first fish")
	FirstCatch.done(save)
	_check(WaterRead.taught(save), "after it, it does")
	_check(WaterRead.taught({"play": {}}), "and so does a game with no guide in it")


func _test_cast_where_he_picked() -> void:
	var read := WaterRead.new()
	read.size = Vector2(120, 120)
	var said := []
	read.landed.connect(func(ok): said.append(["landed", ok]))
	read.chose.connect(func(ok): said.append(["chose", ok]))
	read.start("1|Sanbi|shore|sanbi_docks|", 0.2)
	read.pick(read.roll.hold)
	for i in 120:
		read._process(1.0 / 60.0)
	_check(said == [["landed", true], ["chose", true]], "a pick: the float lands, then the wait starts (%s)" % str(said))
	var watch := BiteWatch.new()
	watch.size = Vector2(120, 120)
	watch.start_wait(Vector2(0.25, 0.75))
	_check(watch.float_spot() == Vector2(30, 90), "the float starts where he cast it (%s)" % watch.float_spot())
	watch.tick(BiteWatch.CLOSER_TIME)
	_check(watch.float_spot() == Vector2(60, 60), "and comes closer to the middle (%s)" % watch.float_spot())
	watch.start_wait(Vector2(0.25, 0.75))
	watch.bite(4.0)
	_check(watch.float_spot() == Vector2(60, 60), "a bite finds it in the middle")
	watch.start_wait()
	_check(watch.float_spot() == Vector2(60, 60), "with no cast it's in the middle from the start")
	read.free()
	watch.free()


func _test_first_section_eased() -> void:
	var fight := FishFight.new(FishCatalog.entry("magatum"), 120.0, {"seed": 1})
	var plain := fight.difficulty()
	fight.first_ease = 0.1
	_check(is_equal_approx(fight.difficulty(), maxf(plain - 0.1, 0.0)), "a good read eases the first section")
	fight.add(0.8)
	var next := fight.difficulty()
	fight.first_ease = 0.0
	_check(is_equal_approx(fight.difficulty(), next), "and only the first")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
