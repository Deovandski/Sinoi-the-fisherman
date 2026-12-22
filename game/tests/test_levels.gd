extends SceneTree
## Waterfall's two halves (issue #848): the Lower and Upper Docks, which one
## Sinoi arrives at, the fishing of each, the elevator (its fare and his fish
## as goods) and the Cliff Walk (energy and time). Run from the repo root:
##   godot --headless --path game -s res://tests/test_levels.gd
## Exits with code 1 on failure.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_halves()
	_test_arriving()
	_test_elevator()
	_test_cliff_walk()
	_test_crossing_on_trips()
	_test_other_places()
	if _failures == 0:
		print("LEVELS OK")
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	var save := SaveManagerScript.default_data()
	save.location = "Waterfall"
	return save


## A new game starts on the Lower Docks, and fishes only that half.
func _test_halves() -> void:
	var save := _save()
	_check(Levels.has_levels("Waterfall") and Levels.current(save, "Waterfall") == "lower", "Waterfall starts on the Lower Docks")
	var low := Levels.fishing_here(save, "Waterfall")
	_check(low.size() == 1 and str(low[0].spot) == "waterfall_lower" and str(low[0].water) == "F3", "the Lower Docks fish Fost Run")
	save.play.level = "upper"
	var up := Levels.fishing_here(save, "Waterfall")
	_check(up.size() == 1 and str(up[0].spot) == "waterfall_upper" and str(up[0].water) == "F2", "the Upper Docks fish the Tolerideme Sea")
	_check(Travel.fishing("Waterfall").size() == 2, "the place keeps both, for its fish and the Journal")
	_check(Levels.name_of("Waterfall", "upper") == "Upper docks", "the halves have names")


## Arriving from Tolerideme or Wingarest lands on the Upper Docks; from Sanbi
## or Cruro on the Lower Docks (City.md: the upper half connects Tolerideme).
func _test_arriving() -> void:
	var save := _save()
	Levels.arrive(save, "Waterfall", "Tolerideme")
	_check(Levels.current(save, "Waterfall") == "upper", "from Tolerideme: the Upper Docks")
	Levels.arrive(save, "Waterfall", "Sanbi")
	_check(Levels.current(save, "Waterfall") == "lower", "from Sanbi: the Lower Docks")
	save.location = "Wingarest"
	save.pearls = 500
	var r := Travel.go(save, "Waterfall")
	_check(bool(r.ok) and Levels.current(save, "Waterfall") == "upper", "travelling from Wingarest lands on the Upper Docks")


## The elevator: 20 pearls a person, his fish as goods, about 12 minutes.
func _test_elevator() -> void:
	var save := _save()
	save.pearls = 100
	_check(Levels.fare(save, "Waterfall") == 20, "with an empty backpack the fare is 20 pearls")
	var bag := Bags.backpack(save.play)
	bag.add_to_hand("magatum", 0, {"fish": "magatum", "value": 9})
	bag.add_to_hand("karkoi", 0, {"fish": "karkoi", "value": 3})
	save.play.backpack = bag.to_dict()
	_check(is_equal_approx(Levels.goods_kg(save, "Waterfall"), 6.0), "a medium and a light fish weigh 6 kg")
	_check(Levels.fare(save, "Waterfall") == 22, "and ride for 2 pearls more (1 a 3 kg)")
	var clock := TimeKeeper.minute(save)
	var energy := int(save.play.energy)
	var r := Levels.ride(save, "Waterfall")
	_check(bool(r.ok) and Levels.current(save, "Waterfall") == "upper" and int(save.pearls) == 78, "up he goes, and he paid")
	_check(is_equal_approx(fposmod(TimeKeeper.minute(save) - clock, TimeKeeper.DAY), 12.0) and int(save.play.energy) == energy, "12 minutes, no energy")
	save.pearls = 5
	r = Levels.ride(save, "Waterfall")
	_check(not bool(r.ok) and str(r.reason) == "pearls" and Levels.current(save, "Waterfall") == "upper", "not without the fare")


## The Cliff Walk: free, about 4 hours and 3 bars up, 2.5 hours and a bar down.
func _test_cliff_walk() -> void:
	var save := _save()
	var pearls := int(save.pearls)
	var energy := int(save.play.energy)
	var clock := TimeKeeper.minute(save)
	var r := Levels.walk(save, "Waterfall")
	_check(bool(r.ok) and Levels.current(save, "Waterfall") == "upper" and int(save.pearls) == pearls, "up the steps, for free")
	_check(int(save.play.energy) == energy - 3 and is_equal_approx(fposmod(TimeKeeper.minute(save) - clock, TimeKeeper.DAY), 240.0), "3 bars and about 4 hours up")
	energy = int(save.play.energy)
	r = Levels.walk(save, "Waterfall")
	_check(bool(r.ok) and Levels.current(save, "Waterfall") == "lower" and int(save.play.energy) == energy - 1, "a bar down")
	save.play.energy = 2
	save.play.bar_used = 0.0
	r = Levels.walk(save, "Waterfall")
	_check(not bool(r.ok) and str(r.reason) == "energy" and Levels.current(save, "Waterfall") == "lower", "not with too little energy for the climb")


## A trip that goes up or down the cliff on the way (World Lore Q&A › Travel,
## Q12): the elevator's fare on the road's price, or on foot the Cliff Walk's
## energy and time; a trip that only arrives at Waterfall pays nothing more.
func _test_crossing_on_trips() -> void:
	var save := _save()
	save.location = "Sanbi"
	var through := Travel.find("Sanbi", "Tolerideme")
	_check(Levels.crossings(save, through).size() == 1 and str(Levels.crossings(save, through)[0].to) == "upper", "Sanbi to Tolerideme goes up at Waterfall")
	_check(Travel.price_for(save, through, "shared") == Travel.price(through) + 20, "the shared boat's fare and the elevator's 20")
	_check(Travel.price_for(save, through, "merchant") == 0, "a merchant's ride stays free")
	var into := Travel.find("Sanbi", "Waterfall")
	_check(Levels.crossings(save, into).is_empty() and Travel.price_for(save, into, "shared") == Travel.price(into), "only arriving: no elevator")
	var walk := Travel.cliff_walk(save, through, "walk")
	_check(Travel.price_for(save, through, "walk") == 0 and is_equal_approx(float(walk.bars), 3.0) and is_equal_approx(float(walk.minutes), 240.0), "on foot: free, 3 bars and about 4 hours up")
	var clock := TimeKeeper.minute(save)
	var energy := int(save.play.energy)
	var r := Travel.go(save, "Tolerideme", "walk")
	_check(bool(r.ok) and int(save.play.energy) == energy - 3 and is_equal_approx(fposmod(TimeKeeper.minute(save) - clock, TimeKeeper.DAY), 240.0), "the climb is spent setting out")
	var tired := _save()
	tired.location = "Sanbi"
	tired.play.energy = 2
	tired.play.bar_used = 0.0
	r = Travel.go(tired, "Tolerideme", "walk")
	_check(not bool(r.ok) and str(r.reason) == "energy" and str(tired.location) == "Sanbi", "not on foot without the energy for the climb")
	# Setting out from Waterfall: the road's level, not the one he's on.
	var up := _save()
	up.play.level = "upper"
	var down := Travel.find("Waterfall", "Sanbi")
	_check(Levels.crossings(up, down).size() == 1 and Travel.price_for(up, down, "shared") == Travel.price(down) + Levels.fare(up, "Waterfall"), "from the Upper Docks to Sanbi: down the elevator first")
	up.play.level = "lower"
	_check(Levels.crossings(up, down).is_empty(), "from the Lower Docks: straight on")


## Everywhere else nothing changes.
func _test_other_places() -> void:
	var save := _save()
	_check(not Levels.has_levels("Sanbi") and Levels.current(save, "Sanbi") == "", "Sanbi is one place")
	_check(Levels.fishing_here(save, "Sanbi").size() == Travel.fishing("Sanbi").size(), "and fishes all its waters")
	_check(not bool(Levels.ride(save, "Sanbi").ok), "no elevator in Sanbi")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
