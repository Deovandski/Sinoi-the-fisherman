extends SceneTree
## The Nari Gel shops (issue #755): every kingdom and Forway; a gel at full
## price, or for less with its ingredient; Rakuja Gel no longer crafted; the
## Night-Sight Gel on by itself once it's night, night bites a little sooner.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_places()
	_test_vendor()
	_test_prices()
	_test_buy()
	_test_night_gel()
	if _failures == 0:
		print("GEL SHOP OK")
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


func _test_places() -> void:
	for place in ["Sanbi", "Freeish", "Tolerideme", "Forway"]:
		_check(GelShop.has_shop(place), "%s has a Nari Gel shop" % place)
	_check(not GelShop.has_shop("Tastyleaf"), "a village has none")
	for g in GelShop.gels():
		_check(Junk.is_junk(str(g.item)) and str(Junk.entry(str(g.item)).get("use", "")) != "", "%s is an item he uses by himself" % str(g.id))
	_check(Crafting.recipe("rakuja_gel").is_empty(), "he can't craft a nari gel")


## Every shop has its vendor (issue #1071), in the town's colours: a loop that
## plays, and a still frame for Reduce flashing and motion.
func _test_vendor() -> void:
	for place in GelShop.config().get("places", []):
		var sheet := Sheet.open(Styles.gel_vendor_sheet(str(place)))
		_check(sheet != null and sheet.size == Vector2(72, 52) and sheet.tags.has(GelVendorArt.TAG), "%s's vendor has a 72 x 52 sheet with its tag" % place)
	_check(Styles.gel_vendor_sheet("Sanbi") != Styles.gel_vendor_sheet("Freeish"), "each region its own colours")
	var art := GelVendorArt.new("Sanbi")
	var calm := AccessSettings.calm
	AccessSettings.calm = false
	var seen := {}
	for i in 40:
		art._t = i * 0.05
		seen[art.frame()] = true
	_check(seen.size() == 8, "all eight frames play (%d)" % seen.size())
	AccessSettings.calm = true
	art._t = 0.0
	_check(art.frame() == GelVendorArt.STILL, "still with Reduce flashing and motion")
	AccessSettings.calm = calm
	art.free()


func _test_prices() -> void:
	for g in GelShop.gels():
		_check(GelShop.price(g, true) < GelShop.price(g, false), "%s costs less with its ingredient" % str(g.id))
		_check(GelShop.price(g, true) == roundi(GelShop.price(g, false) * 0.4), "40% of the full price")


func _test_buy() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	save.pearls = 10
	_check(str(GelShop.buy(save, bag, "night_sight_gel", false).reason) == "pearls", "not enough pearls: nothing bought")
	save.pearls = 100
	_check(str(GelShop.buy(save, bag, "night_sight_gel", true).reason) == "ingredient", "no Zanfuku Eyes: no lower price")
	_add(bag, "zanfuku", {"fish": "zanfuku", "value": 6})
	_check(GelShop.ingredient(bag, GelShop.gel("night_sight_gel")).is_empty(), "a whole Zanfuku doesn't count: clean it for its eyes (#745)")
	_add(bag, "junk_zanfuku_eyes", {"fish": "junk_zanfuku_eyes", "junk": true, "value": 6})
	var r := GelShop.buy(save, bag, "night_sight_gel", true)
	_check(bool(r.ok) and int(r.paid) == 14 and int(save.pearls) == 86, "with Zanfuku Eyes: 14 pearls (%s)" % str(r))
	_check(Crafting.held(bag, "junk_night_sight_gel") == 1 and Crafting.held(bag, "junk_zanfuku_eyes") == 0 and Crafting.held(bag, "zanfuku") == 1, "the gel in the backpack, the eyes gone, the fish kept")
	var full := GelShop.buy(save, bag, "rakuja_gel", false)
	_check(bool(full.ok) and int(full.paid) == 8 and Crafting.held(bag, "junk_rakuja_gel") == 1, "Rakuja Gel at full price, the lore's ~8 pearls a Tier I dose (#1003), no vine needed")


func _test_night_gel() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_night_sight_gel", {"value": 8})
	_check(Crafting.use_carried(save, bag, "clear", false).is_empty() and Crafting.held(bag, "junk_night_sight_gel") == 1, "by day he keeps it")
	_check(Crafting.use_carried(save, bag, "clear", true) == ["junk_night_sight_gel"] and Crafting.has_night_gel(save), "at night it goes on by itself")
	_check(Crafting.night_wait(save, true) < 1.0 and Crafting.night_wait(save, false) == 1.0, "night bites come a little sooner, day bites as usual")
	_check(Crafting.use_carried(save, bag, "clear", true).is_empty(), "one is enough for the trip")
	_check(Pocket.is_auto("junk_night_sight_gel") and Pocket.when("junk_night_sight_gel") != "", "the Pocket says when he uses it")
	Trip.end(save)
	_check(not Crafting.has_night_gel(save), "it wears off when the trip ends")
