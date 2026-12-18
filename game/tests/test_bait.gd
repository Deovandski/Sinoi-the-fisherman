extends SceneTree
## Bait that picks the fish (issue #938; HusbandOutWorld Q&A P19): each bait
## draws the fish one step up its food chain, 3 times as often, only where
## they already bite; one bait on the hook at a time, picked by Sinoi; where
## each comes from (dock markets, Deltacross, every market, cleaning, roe);
## and lines that take bait.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_data()
	_test_factor()
	_test_pick()
	_test_hook()
	_test_where()
	_test_cleaning()
	_test_lines()
	if _failures == 0:
		print("BAIT OK")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	for item in (Bait.data().get("draws", {}) as Dictionary):
		_check(Bait.is_bait(str(item)), "%s is bait" % item)
		_check(FishCatalog.art(str(item), 16) != null, "%s has its picture" % item)
		for id in Bait.draws(str(item)):
			_check(not FishCatalog.entry(str(id)).is_empty(), "%s draws %s, a real fish" % [item, id])
	# Every roe but Tainhamu Roe is bait for its own kind (Deovandski: "every row except tainhamu roe").
	for f in FishCatalog.entries():
		var roe := str(f.get("roe", ""))
		if roe != "":
			_check(Bait.draws(roe) == [str(f.id)], "%s draws its own kind" % roe)
	_check(not Bait.is_bait("junk_tainhamu_roe"), "Tainhamu Roe isn't bait")
	_check(Bait.is_bait("junk_cut_bait") and not Bait.picks_fish("junk_cut_bait"), "the Cut Bait is plain bait")


func _test_factor() -> void:
	_check(Bait.factor("junk_sabala_bait", FishCatalog.entry("sanbi")) == 3.0, "Sabala Bait draws the Sanbi")
	_check(Bait.factor("junk_sabala_bait", FishCatalog.entry("karkoi")) == 1.0, "but not the Karkoi")
	_check(Bait.factor("junk_sabala_bait", FishCatalog.entry("hash_sanbi")) == 3.0, "and the Hash Sanbi, a Sanbi too")
	_check(Bait.factor("junk_grubs", FishCatalog.entry("karkoi")) == 3.0, "Grubs draw the insect eaters")
	_check(Bait.factor("junk_cut_bait", FishCatalog.entry("sanbi")) == 1.0, "the Cut Bait draws nothing")
	_check(Bait.factor("", FishCatalog.entry("sanbi")) == 1.0, "no bait, no change")


## Sabala Bait at Sanbi's shore: Sanbi come up about 3 times as often, and a
## fish that can't bite there still can't.
func _test_pick() -> void:
	var share := func(bait: String) -> float:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var n := 0
		for i in 3000:
			if str(Trip.pick("shore", false, rng, "Sanbi", "", "summer", 0.0, Callable(), "", bait).id) == "sanbi":
				n += 1
		return n / 3000.0
	var plain: float = share.call("")
	var baited: float = share.call("junk_sabala_bait")
	_check(baited > plain * 1.5, "Sabala Bait: more Sanbi (its other fish are drawn too) (%.2f, was %.2f)" % [baited, plain])
	var rng := RandomNumberGenerator.new()
	var karkoi := false
	for i in 500:
		if str(Trip.pick("shore", false, rng, "Sanbi", "", "summer", 0.0, Callable(), "", "junk_grubs").id) == "karkoi":
			karkoi = true
	_check(not karkoi, "Grubs don't bring a Karkoi to the Sanbi shore")


func _test_hook() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	for item in ["junk_sabala_bait", "junk_sabala_bait", "junk_cut_bait", "junk_grubs"]:
		var piece := bag.add_to_hand(item, 0, Junk.catch_data(Junk.entry(item), 1, "Sanbi"))
		bag.place(piece, bag.first_fit(piece))
	# A bait that picks the fish never goes on by itself until he picks it: the Cut Bait does.
	var used := Crafting.use_carried(save, bag, "", false)
	_check(used.has("junk_cut_bait") and Crafting.bait_item(save) == "junk_cut_bait", "the Cut Bait goes on by itself")
	_check(Bait.carried(bag).size() == 2, "Sabala Bait and Grubs left (%d kinds)" % Bait.carried(bag).size())
	_check(Crafting.hook_bait(save, bag, "junk_sabala_bait"), "he puts Sabala Bait on the hook")
	_check(Crafting.bait_item(save) == "junk_sabala_bait" and Crafting.bait_left(save) == Bait.bites(), "for %d bites" % Bait.bites())
	_check(Crafting.held(bag, "junk_sabala_bait") == 1, "one taken from the backpack")
	for i in Bait.bites():
		_check(Crafting.use_bait(save) < 1.0, "bites come sooner with it on")
		_check(Crafting.cast_bait(save) == "junk_sabala_bait", "the cast went out with it")
	_check(Crafting.bait_item(save) == "", "used up")
	_check(Crafting.use_bait(save) == 1.0 and Crafting.cast_bait(save) == "", "a cast without bait")
	# His pick goes on by itself while he has more; Grubs never do.
	used = Crafting.use_carried(save, bag, "", false)
	_check(used == ["junk_sabala_bait"] and Crafting.bait_item(save) == "junk_sabala_bait", "his pick goes on by itself (%s)" % str(used))
	Crafting.take_bait(save)
	used = Crafting.use_carried(save, bag, "", false)
	_check(used.is_empty() and Crafting.held(bag, "junk_grubs") == 1, "Grubs stay in the backpack until he picks them")


func _test_where() -> void:
	var sells := func(place: String, item: String) -> bool: return Junk.shop_at(place).any(func(x): return str(x.item) == item)
	_check(sells.call("Sanbi", "junk_sabala_bait") and sells.call("Triangle", "junk_sabala_bait"), "Sabala Bait at the dock markets")
	_check(not sells.call("Flatland", "junk_sabala_bait"), "not inland")
	_check(sells.call("Deltacross", "junk_hotasol_bait") and not sells.call("Sanbi", "junk_hotasol_bait") and not sells.call("Flatland", "junk_hotasol_bait"), "Hotasol Bait only at Deltacross")
	for place in ["Sanbi", "Flatland", "Tolerideme", "Deltacross"]:
		_check(sells.call(place, "junk_grubs"), "Grubs at %s's market" % place)
	_check(not Market.has_market("Hifuna") and not sells.call("Hifuna", "junk_sabala_bait"), "no market, no bait")
	_check(RoadEvents.config().get("forage", []).any(func(f): return str(f.item) == "junk_grubs"), "a forager finds Grubs on the road")


func _test_cleaning() -> void:
	_check(Crafting.parts_of("tobilula") == ["junk_tobilula_bait"], "a Tobilula cleans into Tobilula Bait")
	_check(Crafting.parts_of("dock_sanbi") == ["junk_dock_sanbi_bait"], "a Dock Sanbi into Dock Sanbi Bait")
	_check(Crafting.parts_of("hotasol").has("junk_hotasol_bait"), "a Hotasol gives Hotasol Bait too")
	_check(Crafting.can_clean_piece({"item": "trutawa"}), "a Trutawa can be cleaned for its roe")
	var roe := 0
	for day in range(1, 41):
		for p in Crafting.parts_for({"fish": "sanbi", "value": 20, "quality": 1, "size_cm": 60}, "Sanbi", day):
			if str(p.item) == "junk_sanbi_roe":
				roe += 1
	_check(roe > 4 and roe < 30, "a Sanbi gives its roe now and then (%d of 40)" % roe)


func _test_lines() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.play.day = 10
	var boat := {"place": "Sanbi", "spot": "sanbi_bay", "kind": "ocean"}
	Lines.set_here(save, boat, "junk_tobilula_bait")
	_check(Lines.bait_of(save, boat) == "junk_tobilula_bait", "the line keeps its bait")
	_check(Bait.line_junk("junk_tobilula_bait") < 1.0 and Bait.line_junk("") == 1.0, "a baited line brings up less junk")
	var other := {"place": "Sanbi", "spot": "sanbi_docks", "kind": "shore"}
	_check(Lines.bait_of(save, other) == "", "no line, no bait")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
