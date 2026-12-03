extends SceneTree
## Markets (issue #60): prices by region and day, selling.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var catch_ := {"fish": "magatum", "value": 10, "quality": 1, "size_cm": 120.0, "caught_at": "t1"}
	# Region: ocean fish are dear inland, cheap at home.
	_check(Market.factor("Flatland", "magatum") > Market.factor("Sanbi", "magatum"), "Magatum pays more by the northern lakes than in Sanbi")
	_check(Market.factor("Deltacross", "karkoi") < 1.0, "Karkoi is cheap where it's caught")
	_check(Market.factor("Nowhere", "magatum") == 1.0, "unknown places pay the base price")
	# The day's swing: within the variance, the same all day, different on other days.
	var swings := []
	for day in range(1, 31):
		var s := Market.swing(day, "Sanbi", "magatum")
		_check(s >= 0.75 and s <= 1.25, "day %d's swing is within 25%%" % day)
		swings.append(s)
	_check(Market.swing(4, "Sanbi", "magatum") == Market.swing(4, "Sanbi", "magatum"), "a day's price holds (no rerolls)")
	_check(swings.max() - swings.min() > 0.2, "prices really move from day to day")
	_check(Market.swing(4, "Sanbi", "magatum") != Market.swing(4, "Flatland", "magatum"), "each market swings its own way")
	_check(Market.price(catch_, "Sanbi", 1) >= 1, "a fish always sells for something")
	var bounty := {"fish": "hash_magatum", "value": 22}
	_check(Market.price(bounty, "Sanbi", 3) == 22 and Market.price(bounty, "Flatland", 9) == 22, "a Hash fish pays its bounty, the same everywhere, every day")
	_check(not Market.is_bounty("magatum") and Market.is_bounty("hash_magatum"), "only Hash fish are bounties")
	_check(not Market.has_market("Hifuna") and Market.has_market("Sanbi") and Market.has_market("Sundeath"), "Hifuna has no market; even Sundeath does")

	# Selling: pearls in, fish out, the catch log and journal get the pearls.
	var save: Dictionary = SaveManagerScript.default_data()
	save.catches.append({"fish": "magatum", "pearls": 0, "quality": 1, "size_cm": 120.0, "streak": 0, "caught_at": "t1"})
	Journal.record(save.journal, save.catches[0])
	var bag := Backpack.new(Vector2i(9, 9))
	var piece := bag.add_to_hand("magatum", 0, catch_)
	bag.place(piece, Vector2i(0, 0))
	var other := bag.add_to_hand("karkoi", 0, {"fish": "karkoi", "value": 3, "caught_at": "t2"})
	bag.place(other, Vector2i(0, 4))
	var expect := Market.price(catch_, "Flatland", int(save.play.day))
	var earned := Market.sell(save, bag, [piece], "Flatland")
	_check(earned == expect and int(save.pearls) == Trip.start_pearls() + expect, "selling pays today's price")
	_check(bag.pieces.size() == 1 and bag.pieces[0].item == "karkoi", "the sold fish leaves the backpack; the rest stay")
	_check(int(save.catches[0].pearls) == expect and int(save.journal.magatum.pearls_total) == expect, "the catch log and journal get the pearls")

	if _failures == 0:
		print("All market tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
