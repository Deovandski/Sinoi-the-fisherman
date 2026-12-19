extends SceneTree
## Treasures at home and on the bench (issue #960): a shelf beside the tank
## for treasures and pretty stones (never a purse, never a fish), Itanema
## happier with a full one; the Pearl Ring and Jewelry taken apart for the
## treasures they're made of, the same rolls in every game.
##   godot --headless --path game -s res://tests/test_treasure_shelf.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_shelf()
	_test_itanema()
	_test_take_apart()
	print("TREASURE SHELF: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	return save


func _add(bag: Backpack, item: String, value := 10) -> Dictionary:
	var p := bag.add_to_hand(item, 0, Junk.catch_data(Junk.entry(item), value, "Sanbi") if Junk.is_junk(item) else {"fish": item, "value": value})
	bag.place(p, bag.first_fit(p))
	return p


func _test_shelf() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	_check(HomeShelf.takes("junk_gold_ring") and HomeShelf.takes("junk_white_coral"), "a gold ring and white coral go on it")
	_check(not HomeShelf.takes("junk_leather_bag_of_balls") and not HomeShelf.takes("junk_old_boot") and not HomeShelf.takes("sanbi"), "not a purse, a boot or a fish")
	var ring := _add(bag, "junk_gold_ring", 90)
	_check(HomeShelf.put(save, bag, ring) and HomeShelf.items(save).size() == 1 and not bag.fish().has(ring), "the gold ring is on the shelf")
	_check(int(HomeShelf.items(save)[0].data.value) == 90, "it keeps its worth")
	while not HomeShelf.is_full(save):
		HomeShelf.put(save, bag, _add(bag, "junk_loose_pearl"))
	_check(not HomeShelf.put(save, bag, _add(bag, "junk_iron_ring")), "a full shelf takes nothing more")
	_check(HomeShelf.take(save, bag, 0) and HomeShelf.items(save).size() == HomeShelf.slots() - 1, "taken back off")
	_check(bag.fish().any(func(p): return str(p.item) == "junk_gold_ring"), "the gold ring is back in the backpack")
	_check(HomeTank.fish(save).is_empty(), "the shelf is apart from the tank")


func _test_itanema() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	_check(HomeShelf.mood_bonus(save) == 0, "an empty shelf does nothing for her")
	for n in HomeShelf.slots():
		HomeShelf.put(save, bag, _add(bag, "junk_loose_pearl"))
	var bonus := HomeShelf.mood_bonus(save)
	_check(bonus > 0 and bonus <= int(HomeShelf.rules().max_day), "a full shelf: a bonus, never past the most")
	save.pearls = 1000
	var before := ItanemaCare.happy(save)
	ItanemaCare.morning(save)
	_check(ItanemaCare.happy(save) == before - int(ItanemaCare.config().daily_drop) + bonus, "she misses him less by it each morning")


func _test_take_apart() -> void:
	var save := _save()
	save.location = "Sanbi"
	var bag := Bags.backpack(save.play)
	_check(Crafting.apart_of("junk_gold_ring").is_empty() and Crafting.apart_of("junk_gold_nugget").is_empty(), "gold stays whole")
	var ring := _add(bag, "junk_pearl_ring", 60)
	_check(Crafting.apartable(bag).has(ring), "the pearl ring comes apart")
	var made := Crafting.take_apart(save, bag, ring)
	_check(made.map(func(m): return str(m.item)) == ["junk_iron_ring", "junk_loose_pearl"], "into its iron ring and loose pearl (%s)" % str(made))
	_check(not bag.fish().has(ring) and bag.fish().filter(func(p): return str(p.item) == "junk_loose_pearl").size() == 1, "the ring is gone, the pearl in the backpack")
	var jewels := _add(bag, "junk_jewelry", 100)
	var pearls := Crafting.take_apart(save, bag, jewels)
	_check(pearls.size() == 2 and pearls.all(func(m): return str(m.item) == "junk_loose_pearl"), "jewelry into 2 loose pearls")
	for m in pearls:
		var r: Array = Junk.entry("junk_loose_pearl").pearls
		_check(int(m.value) >= int(r[0]) and int(m.value) <= int(r[1]), "each pearl worth its own roll")
	# The same rolls in every game (#636).
	var again := _save()
	again.location = "Sanbi"
	var bag2 := Bags.backpack(again.play)
	var same := Crafting.take_apart(again, bag2, _add(bag2, "junk_jewelry", 100))
	_check(same.map(func(m): return int(m.value)) == pearls.map(func(m): return int(m.value)), "the same piece on the same day comes apart the same")
