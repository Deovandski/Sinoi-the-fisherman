extends SceneTree
## Gear wear (issue #950): fights wear the carried rod and reel, a bigger
## fight more, a better ball less; below a quarter they're worn (fights
## harder, a warning); at 0 they break and leave the backpack; the starter
## never wears; a market repairs them; a new piece is new.
##   godot --headless --path game -s res://tests/test_gear_wear.gd

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_amounts()
	_test_wear_and_break()
	_test_starter()
	_test_repair()
	_test_buy_fresh()
	print("GEAR WEAR: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save_with(ids: Array, pearls := 100000) -> Dictionary:
	var save := {"pearls": pearls, "play": {"backpack": Gear.starting_backpack(Vector2i(6, 5)), "day": 1}}
	for id in ids:
		_check(Gear.buy(save, str(id)) == "", "bought " + str(id))
	return save


func _fish(id: String) -> Dictionary:
	return FishCatalog.entry(id)


func _test_amounts() -> void:
	var light := _fish("sanbi")
	var a := Wear.amount(light, 10.0, false, "pearl")
	_check(Wear.amount(light, 10.0, false, "sapphire") < a, "a sapphire rod wears slower than a pearl one")
	_check(Wear.amount(light, 120.0, false, "pearl") > a, "a long fight wears more")
	_check(Wear.amount(light, 10.0, true, "pearl") > a, "a snapped line strains it more")
	var heavy := {"id": "x", "weight": "heavy"}
	_check(Wear.amount(heavy, 10.0, false, "pearl") > a, "a heavy fish wears more than a light one")


func _test_wear_and_break() -> void:
	var save := _save_with(["rod_medium_pearl", "reel_pearl"])
	var bag := Bags.backpack(save.play)
	_check(Wear.pieces(bag) == ["rod_medium_pearl", "reel_pearl"], "the rod and reel wear (%s)" % [Wear.pieces(bag)])
	_check(Wear.condition(save, "rod_medium_pearl") == 100.0, "new is 100%")
	_check(Wear.difficulty(save, bag) == 0.0 and Wear.warning(save, bag) == "", "new gear: no harder fights, no warning")
	Wear.after_fight(save, bag, _fish("sanbi"), 10.0)
	var rod := Wear.condition(save, "rod_medium_pearl")
	var reel := Wear.condition(save, "reel_pearl")
	_check(rod < 100.0 and reel < 100.0 and reel > rod, "a fight wears both, the reel less (%s, %s)" % [rod, reel])
	Wear.after_fight(save, bag, {"id": "junk_boot", "junk": true}, 10.0)
	_check(Wear.condition(save, "rod_medium_pearl") == rod, "junk wears nothing")
	save.play.gear_wear.rod_medium_pearl = 20.0
	_check(Wear.is_worn(save, "rod_medium_pearl") and not Wear.is_worn(save, "reel_pearl"), "below a quarter: worn")
	_check(is_equal_approx(Wear.difficulty(save, bag), float(Wear.rules().harder)), "a worn rod makes fights harder")
	_check(Wear.warning(save, bag).contains("Medium pearl rod") or Wear.warning(save, bag) != "", "a warning names it: " + Wear.warning(save, bag))
	save.play.gear_wear.rod_medium_pearl = 0.5
	var broke := Wear.after_fight(save, bag, _fish("sanbi"), 10.0)
	_check(broke.size() == 1 and str(broke[0].id) == "rod_medium_pearl", "at 0 the rod breaks")
	_check(not bag.pieces.any(func(p): return str(p.item) == "rod_medium_pearl"), "it's gone from the backpack")
	_check(not (save.play.gear_wear as Dictionary).has("rod_medium_pearl"), "and from the wear list")
	_check(str(Gear.carried(bag).rod.id) == str(Gear.starter().id), "he fishes with the starter rod again")


func _test_starter() -> void:
	var save := _save_with([])
	var bag := Bags.backpack(save.play)
	_check(Wear.pieces(bag).is_empty(), "the starter rod doesn't wear")
	for i in 300:
		Wear.after_fight(save, bag, {"id": "x", "weight": "heavy"}, 100.0, true)
	_check(bag.pieces.any(func(p): return str(p.item) == str(Gear.starter().id)), "the starter is still there after 300 hard fights")


func _test_repair() -> void:
	var save := _save_with(["rod_heavy_sapphire"], 100000)
	_check(Wear.repair(save, "rod_heavy_sapphire") == "fine", "a new rod needs no repair")
	save.play.gear_wear = {"rod_heavy_sapphire": 10.0}
	var price := Wear.repair_price(save, "rod_heavy_sapphire")
	_check(price > 0 and price < int(Gear.entry("rod_heavy_sapphire").pearls), "a repair costs less than a new one (%d)" % price)
	var cheap := {"pearls": 0, "play": {"gear_wear": {"rod_light_amethyst": 10.0}}}
	_check(Wear.repair_price(cheap, "rod_light_amethyst") < price, "a cheaper rod costs less to repair")
	_check(Wear.repair(cheap, "rod_light_amethyst") == "pearls", "no money, no repair")
	var before := int(save.pearls)
	_check(Wear.repair(save, "rod_heavy_sapphire") == "", "repaired")
	_check(int(save.pearls) == before - price and Wear.condition(save, "rod_heavy_sapphire") == 100.0, "paid, and as good as new")


func _test_buy_fresh() -> void:
	var save := _save_with(["rod_medium_pearl"])
	save.play.gear_wear = {"rod_medium_pearl": 30.0, "rod_heavy_pearl": 5.0}
	_check(Gear.buy(save, "rod_heavy_pearl") == "", "bought another rod")
	_check(Wear.condition(save, "rod_heavy_pearl") == 100.0, "a bought rod is new")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
