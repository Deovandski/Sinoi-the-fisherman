extends SceneTree
## The Lure Glow Gel (issue #966; World Lore: Science - Nari Gels › Lure Glow
## Gel, HusbandOutWorld Q&A P20): sold at the Nari Gel shops, for less with
## Hotasol Glow; on the lure by itself at dusk or at night; the fish that eat
## Hotasol bite more while it shows; gone when the trip ends.
##   godot --headless --path game -s res://tests/test_lure_glow.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_shop()
	_test_on_the_lure()
	_test_bites()
	print("LURE GLOW: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	return save


func _add(bag: Backpack, item: String, data := {}) -> void:
	var p := bag.add_to_hand(item, 0, data)
	bag.place(p, bag.first_fit(p))


## Sets the clock to the middle of the half timehunk named `hunk`.
func _at(save: Dictionary, hunk: String) -> void:
	for i in TimeKeeper.count():
		if str(TimeKeeper.hunks()[i].get("name", "")) == hunk:
			save.play.clock = fposmod(TimeKeeper.start() + (i + 0.5) * TimeKeeper.half_minutes(), 1440.0)


func _test_shop() -> void:
	var g := GelShop.gel("lure_glow_gel")
	_check(not g.is_empty() and str(g.item) == "junk_lure_glow_gel", "the Nari Gel shops sell it")
	_check(Pocket.is_auto("junk_lure_glow_gel") and Pocket.when("junk_lure_glow_gel") != "", "the Pocket says when he uses it")
	var save := _save()
	save.pearls = 100
	var bag := Bags.backpack(save.play)
	_check(str(GelShop.buy(save, bag, "lure_glow_gel", true).reason) == "ingredient", "no Hotasol Glow: no lower price")
	_add(bag, "junk_hotasol_glow", {"fish": "junk_hotasol_glow", "junk": true, "value": 5})
	var r := GelShop.buy(save, bag, "lure_glow_gel", true)
	_check(bool(r.ok) and int(r.paid) == GelShop.price(g, true) and int(r.paid) < GelShop.price(g, false), "with Hotasol Glow: the lower price (%s)" % str(r))
	_check(Crafting.held(bag, "junk_lure_glow_gel") == 1 and Crafting.held(bag, "junk_hotasol_glow") == 0, "the gel in the backpack, the glow gone")


func _test_on_the_lure() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_lure_glow_gel", {"value": 10})
	_at(save, "Sunnihigh")
	_check(not LureGlow.time(save), "midday: no glow to show")
	_check(Crafting.use_carried(save, bag, "clear", false).is_empty() and Crafting.held(bag, "junk_lure_glow_gel") == 1, "by day he keeps it")
	_at(save, "Sunnuhigh")
	_check(LureGlow.time(save) and not TimeKeeper.is_night(save), "dusk, before night")
	_check(Crafting.use_carried(save, bag, "clear", false) == ["junk_lure_glow_gel"] and LureGlow.on(save), "at dusk it goes on the lure by itself")
	_add(bag, "junk_lure_glow_gel", {"value": 10})
	_check(Crafting.use_carried(save, bag, "clear", true).is_empty(), "one is enough for the trip")
	_at(save, "Monnihigh")
	_check(LureGlow.on(save), "it glows on through the night")
	Trip.end(save)
	_check(not Crafting.has_glow(save), "it wears off when the trip ends")


func _test_bites() -> void:
	var eater := FishCatalog.entry("luchuka")
	var other := FishCatalog.entry("karkoi")
	_check(LureGlow.factor(eater) > 1.0 and LureGlow.factor(other) == 1.0, "a Luchuka follows the glow, a Karkoi doesn't")
	for id in LureGlow.draws():
		_check(not FishCatalog.entry(str(id)).is_empty(), "%s is a fish" % id)
	# Where a Hotasol eater bites at night, the glow draws it more often.
	var found := false
	for place in Travel.places().map(func(p): return str(p.get("name", p.get("id", "")))):
		for kind in ["shore", "river", "lake", "boat"]:
			var pool := Trip.biting(kind, true, place)
			var eaters := pool.filter(func(f): return LureGlow.factor(f) > 1.0)
			if eaters.is_empty() or eaters.size() == pool.size():
				continue
			found = true
			var plain := _count(kind, place, false)
			var lit := _count(kind, place, true)
			_check(lit > plain, "%s %s: the glow draws the Hotasol eaters (%d vs %d)" % [place, kind, lit, plain])
			break
		if found:
			break
	_check(found, "somewhere a Hotasol eater bites at night")


func _count(kind: String, place: String, glow: bool) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 966
	var n := 0
	for i in 2000:
		if LureGlow.factor(Trip.pick(kind, true, rng, place, "", "", 0.0, Callable(), "", "", glow)) > 1.0:
			n += 1
	return n
