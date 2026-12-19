extends SceneTree
## The tank at home in Sanbi (issue #951): live fish from the backpack in and
## out, never junk, as many as the tank holds; a bigger one bought with
## balls; a fuller, more varied tank makes Itanema happier each morning.
##   godot --headless --path game -s res://tests/test_home_tank.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_in_and_out()
	_test_bigger()
	_test_itanema()
	print("HOME TANK: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	return save


func _fish(bag: Backpack, id: String, young := false) -> Dictionary:
	var p := bag.add_to_hand(id + (FishCatalog.YOUNG_SUFFIX if young else ""), 0, {"fish": id, "young": young, "value": 5})
	bag.place(p, bag.first_fit(p))
	return p


func _test_in_and_out() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	_check(str(HomeTank.step(save).id) == "barrel" and HomeTank.capacity(save) == 3, "it starts as a water barrel for 3 fish")
	var boot := bag.add_to_hand("junk_old_boot", 0, {"fish": "junk_old_boot", "junk": true})
	bag.place(boot, bag.first_fit(boot))
	_check(not HomeTank.put(save, bag, boot), "no junk in the tank")
	var young := _fish(bag, "sanbi", true)
	_check(HomeTank.put(save, bag, young) and HomeTank.fish(save).size() == 1, "a young fish goes in")
	_check(not bag.fish().has(young), "it left the backpack")
	for id in ["karkoi", "magatum"]:
		HomeTank.put(save, bag, _fish(bag, id))
	_check(HomeTank.is_full(save) and not HomeTank.put(save, bag, _fish(bag, "bagnazu")), "3 fish: the barrel is full")
	_check(HomeTank.kinds(save) == 3, "three kinds")
	_check(HomeTank.take(save, bag, 0) and HomeTank.fish(save).size() == 2, "taken back out")
	var back := bag.fish().filter(func(p): return str(p.item) == "sanbi" + FishCatalog.YOUNG_SUFFIX)
	_check(back.size() == 1 and bool(back[0].data.young), "the same young Sanbi, back in the backpack")
	var tiny := Backpack.new(Vector2i(1, 1))
	tiny.place(tiny.add_to_hand("junk_old_boot", 0, {}), Vector2i.ZERO)
	_check(not HomeTank.take(save, tiny, 0) and HomeTank.fish(save).size() == 2, "no room in the backpack: it stays in the tank")


func _test_bigger() -> void:
	var save := _save()
	var next := HomeTank.next_step(save)
	save.pearls = int(next.pearls) - 1
	_check(HomeTank.upgrade(save) == "pearls" and int(HomeTank.state(save).tank) == 0, "short of balls: no bigger one")
	save.pearls = int(next.pearls)
	_check(HomeTank.upgrade(save) == "" and int(save.pearls) == 0 and HomeTank.capacity(save) > 3, "bought: it holds more")
	HomeTank.state(save).tank = HomeTank.steps().size() - 1
	save.pearls = 99999
	_check(HomeTank.upgrade(save) == "top" and HomeTank.next_step(save).is_empty(), "the biggest has nothing after it")
	for t in HomeTank.steps():
		_check(Art.tex(TankView.ART % str(t.id)) != null, "%s has a picture" % t.id)


func _test_itanema() -> void:
	var save := _save()
	_check(HomeTank.mood_bonus(save) == 0, "an empty barrel does nothing for her")
	var before := ItanemaCare.happy(save)
	save.pearls = 1000
	ItanemaCare.morning(save)
	var drop := before - ItanemaCare.happy(save)
	HomeTank.state(save).tank = HomeTank.steps().size() - 1
	var bag := Bags.backpack(save.play)
	for id in ["sanbi", "karkoi", "magatum", "bagnazu", "sabala", "luchuka"]:
		HomeTank.put(save, bag, _fish(bag, id))
	var bonus := HomeTank.mood_bonus(save)
	_check(bonus > 0 and bonus <= int(HomeTank.config().mood.max_day), "a fuller, more varied tank: a bonus, never past the most (%d)" % bonus)
	before = ItanemaCare.happy(save)
	ItanemaCare.morning(save)
	_check(before - ItanemaCare.happy(save) == drop - bonus, "each morning she misses him less by the bonus")
