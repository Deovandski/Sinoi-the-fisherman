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
	var trophy := {"fish": "hash_magatum", "value": 20}
	_check(Market.wants_hash("Sanbi") and not Market.wants_hash("Flatland") and not Market.wants_hash("Hifuna"), "only some markets want Hash fish")
	_check(Market.price(trophy, "Flatland", 3) == 0 and not Market.buys("Flatland", "hash_magatum") and Market.buys("Flatland", "magatum"), "where they're not wanted, they don't sell")
	_check(Market.price(trophy, "Sanbi", 3) >= 24, "where they are, they pay extra (%d for a value of 20)" % Market.price(trophy, "Sanbi", 3))
	var held := Backpack.new(Vector2i(9, 9))
	var hp := held.add_to_hand("hash_magatum", 0, trophy)
	held.place(hp, Vector2i(0, 0))
	var s2: Dictionary = SaveManagerScript.default_data()
	_check(int(Market.sell(s2, held, [hp], "Flatland").earned) == 0 and held.pieces.size() == 1, "selling where it's not wanted does nothing: the fish stays")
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
	var earned := int(Market.sell(save, bag, [piece], "Flatland").earned)
	_check(earned == expect and int(save.pearls) == Trip.start_pearls() + expect, "selling pays today's price")
	_check(bag.pieces.size() == 1 and bag.pieces[0].item == "karkoi", "the sold fish leaves the backpack; the rest stay")
	_check(int(save.catches[0].pearls) == expect and int(save.journal.magatum.pearls_total) == expect, "the catch log and journal get the pearls")

	_test_barter()

	if _failures == 0:
		print("All market tests passed.")
	quit(1 if _failures > 0 else 0)


## Cruro barter (issue #206).
func _test_barter() -> void:
	_check(not Market.has_market("Cruro") and Barter.at("Cruro") and not Barter.at("Sanbi"), "Cruro has no market; a Cruro barters there")
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save["location"] = "Cruro"
	save.play.day = 5
	var offers := Barter.offers(save, "Cruro")
	_check(offers.size() == 3, "three offers a day")
	_check(JSON.stringify(offers) == JSON.stringify(Barter.offers(save, "Cruro")), "the same offers all day")
	save.play.day = 6
	_check(JSON.stringify(offers) != JSON.stringify(Barter.offers(save, "Cruro")), "new offers the next day")
	save.play.day = 5
	_check(Barter.offers(save, "Sanbi").is_empty(), "no offers where no Cruro barters")
	var kinds := {}
	for d in range(1, 60):
		save.play.day = d
		for o in Barter.offers(save, "Cruro"):
			kinds[str(o.kind)] = true
			_check(not FishCatalog.entry(str(o.want)).has("hash_of") and int(o.count) >= 1, "he asks for plain fish")
			if str(o.kind) == "fish":
				_check(str(o.give) != str(o.want) and not FishCatalog.entry(str(o.give)).is_empty(), "he gives a different fish")
			else:
				_check(not Roundies.trinket(str(o.give)).is_empty(), "he gives a known trinket or treasure")
	_check(kinds.has("fish") and kinds.has("trinket") and kinds.has("treasure"), "fish, trinkets and treasures all come up")
	# A trade: pay with the fish he wants (a Hash one counts half).
	# (A day whose first offer wants a fish that has a Hash version.)
	var offer: Dictionary = {}
	var want := ""
	var hash_id := ""
	for d in range(5, 60):
		save.play.day = d
		offer = Barter.offers(save, "Cruro")[0]
		want = str(offer.want)
		for f in FishCatalog.entries():
			if str(f.get("hash_of", "")) == want:
				hash_id = str(f.id)
		if hash_id != "":
			break
		hash_id = ""
	var bag := Backpack.new(Vector2i(9, 9))
	_check(not Barter.can_take(bag, offer), "can't trade without his fish")
	for i in int(offer.count) * 2:
		bag.add_to_hand(hash_id, 0, {"fish": hash_id, "value": 30})
	_check(is_equal_approx(Barter.have(bag, offer), float(offer.count)), "two Hash fish count as one")
	bag.add_to_hand(want, 0, {"fish": want, "value": 3})
	var before := bag.pieces.size()
	var got := Barter.take(save, bag, offer)
	_check(bool(got.ok), "the trade goes through")
	_check(bool(Barter.offers(save, "Cruro")[0].done), "and it's done for today")
	_check(not Barter.can_take(bag, offer) or bool(Barter.offers(save, "Cruro")[0].done), "an offer is taken once a day")
	if str(offer.kind) == "fish":
		var fresh: Dictionary = bag.pieces[-1]
		_check(str(fresh.item) == str(offer.give) and bool(fresh.data.traded) and int(fresh.data.value) > 0, "his fish goes to the backpack's hand")
	else:
		_check(int(save.play.trinkets.get(str(offer.give), 0)) == 1, "the trinket or treasure is kept")
	_check(int(got.gave.size()) >= 1 and str(got.gave[0]) == want, "the plain fish goes first")
	# Treasures sell at markets like trinkets.
	save.play.trinkets = {"bone_hook": 1}
	var pearls := int(save.pearls)
	_check(Roundies.sell(save, "bone_hook") == int(Barter.treasure("bone_hook").pearls) and int(save.pearls) == pearls + int(Barter.treasure("bone_hook").pearls), "a market buys a treasure")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
