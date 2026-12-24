extends SceneTree
## Restaurants (issue #712; Deovandski: "Food and gear. Both. Let's create a
## restaurant option, and have different places offer different options from
## the world lore"): each town serves its own dishes, a meal gives energy back
## now, a take-away dish goes in the backpack and is eaten during a trip, and
## Waterfall's Finger Cake Pack feeds him six times and is refilled there.
##   godot --headless --path game -s res://tests/test_restaurants.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_data()
	_test_pictures()
	_test_counter_people()
	_test_menus()
	_test_eat_here()
	_test_take_away()
	_test_pack()
	_test_not_sold()
	_check(SaveManagerScript.VERSION >= 59, "the save knows take-away food (version 59)")
	if _failures == 0:
		print("RESTAURANTS OK")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	var ids := {}
	for d in Food.dishes():
		var id := str(d.id)
		_check(not ids.has(id), "%s is listed once" % id)
		ids[id] = true
		_check(str(d.get("name", "")) != "" and str(d.get("about", "")) != "", "%s has a name and what it is" % id)
		_check(int(d.pearls) > 0 and int(d.energy) > 0, "%s has a price and gives energy" % id)
		for place in d.get("places", []):
			_check(not Travel.place(str(place)).is_empty(), "%s is served at %s, a real place" % [id, place])
			_check(Food.serves_food(str(place)), "%s: not in a village or a fishing spot (%s)" % [id, place])
		if bool(d.get("take", false)):
			var item := Food.PREFIX + id
			_check(Gear.kind_of(item) == "food" and Gear.is_gear(item), "%s to take away is a backpack piece of kind food" % id)
			_check(Gear.icon(item) != null, "%s has its picture" % id)
			_check(not Backpack.shape_of(item).is_empty(), "%s has a shape" % id)
	_check(Food.dishes().size() >= 20, "the lore's dishes are on the menus (%d)" % Food.dishes().size())


## Every dish and drink has a picture of its own (issue #1072), eaten here or
## taken away.
func _test_pictures() -> void:
	var used := {}
	for d in Food.dishes():
		var art := Food.icon(d)
		_check(art != null and art.get_size() == Vector2(16, 16), "%s has a 16 px picture" % d.id)
		_check(not used.has(str(d.get("icon", ""))), "%s shares its picture with no other dish" % d.id)
		used[str(d.get("icon", ""))] = true
	_check(Food.icon({}) == null, "no dish, no picture")


## Someone behind the restaurant's and the goods stall's counter (Deovandski,
## 2026-12-24), in the town's colours: a loop that plays, still with Reduce
## flashing and motion. The craft bench has nobody.
func _test_counter_people() -> void:
	for p in Travel.places():
		var place := str(p.id)
		for path in ([Styles.cook_sheet(place)] if Food.has_restaurant(place) else []) + ([Styles.goods_vendor_sheet(place)] if not Junk.shop_at(place).is_empty() else []):
			var sheet := Sheet.open(path)
			_check(sheet != null and sheet.size == Vector2(48, 40) and sheet.frames.size() == 8, "%s: a 48 x 40 sheet of eight frames (%s)" % [place, path])
	_check(Styles.cook_sheet("Sanbi") != Styles.cook_sheet("Freeish"), "each region its own colours")
	var calm := AccessSettings.calm
	var art := CounterArt.new(Styles.cook_sheet("Sanbi"))
	AccessSettings.calm = false
	var seen := {}
	for i in 60:
		art._t = i * 0.04
		seen[art.frame()] = true
	_check(seen.size() == 8, "all eight frames play (%d)" % seen.size())
	AccessSettings.calm = true
	_check(art.frame() == CounterArt.STILL, "still with Reduce flashing and motion")
	AccessSettings.calm = calm
	art.free()
	var bench := CounterArt.new()
	_check(bench.custom_minimum_size.y < CounterArt.TALL and bench.frame() == CounterArt.STILL, "the craft bench has nobody behind it")
	bench.free()


func _test_menus() -> void:
	_check(Food.has_restaurant("Sanbi") and Food.has_restaurant("Forway") and Food.has_restaurant("Waterfall"), "Sanbi, Forway and Waterfall have restaurants")
	var sanbi: Array = Food.menu("Sanbi").map(func(d): return str(d.id))
	_check(sanbi.has("fried_fish_balls") and not sanbi.has("wooly_filet"), "Sanbi serves its fish balls, not Forway's filet")
	for place in Travel.places():
		var id := str(place.id)
		if ["village", "fishing_spot"].has(str(place.get("kind", ""))):
			_check(not Food.has_restaurant(id), "%s (a village or fishing spot) has no restaurant" % id)


func _test_eat_here() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var top := Skills.max_energy(save)
	save.pearls = 200
	save.play.energy = 2
	var ramen := Food.dish("boiling_ramen")
	_check(Food.eat_here(save, ramen) == 3 and int(save.play.energy) == 5 and int(save.pearls) == 200 - int(ramen.pearls), "Boiling Ramen: three bars back, paid for")
	save.play.energy = top - 1
	_check(Food.eat_here(save, ramen) == 1 and int(save.play.energy) == top, "never past his full energy")
	_check(Food.eat_here(save, ramen) == -1 and Food.why_not(save, null, ramen, false) != "", "already full: he doesn't eat")
	save.play.energy = 1
	var filet := Food.dish("wooly_filet")
	_check(Food.eat_here(save, filet) == top - 1 and int(save.play.energy) == top, "the Wooly Filet Mignon fills him up")
	save.play.energy = 0
	save.pearls = 1
	_check(Food.eat_here(save, ramen) == -1 and int(save.play.energy) == 0 and int(save.pearls) == 1, "no money, no meal")


func _test_take_away() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 100
	var bag := Bags.backpack(save.play)
	var balls := Food.dish("fried_fish_balls")
	_check(not Food.take_away(save, bag, Food.dish("sanbi_beer")), "beer is drunk on the spot, not carried")
	_check(Food.take_away(save, bag, balls) and int(save.pearls) == 95, "Fried Fish Balls go in the backpack, paid for")
	_check(Food.bites(bag) == 1, "one bite carried")
	bag = Bags.backpack(save.play)
	_check(Food.bites(bag) == 1, "the food is kept in the save")
	save.play.energy = 3
	var ate := Food.eat_carried(save, bag)
	_check(str(ate.get("name", "")) == "Fried Fish Balls" and int(ate.bars) == 1 and int(save.play.energy) == 4, "eaten during a trip: a bar back")
	_check(Food.bites(bag) == 0 and not bag.pieces.any(func(p): return str(p.item).begins_with(Food.PREFIX)), "a snack eaten is gone")
	_check(Food.eat_carried(save, bag).is_empty(), "nothing left to eat")


func _test_pack() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 200
	var bag := Bags.backpack(save.play)
	var pack := Food.dish("finger_cake_pack")
	_check(Food.take_away(save, bag, pack) and int(save.pearls) == 132, "the Finger Cake Pack costs 68 (the lore's price)")
	_check(Food.bites(bag) == 6, "six Finger Cakes in it")
	save.play.energy = 0
	for i in 6:
		Food.eat_carried(save, bag)
	_check(int(save.play.energy) == 6 and Food.bites(bag) == 0, "six bites, a bar each")
	var piece := Food.refillable(bag, "Waterfall")
	_check(not piece.is_empty(), "the empty pack stays in the backpack, for Waterfall to refill")
	_check(Food.refillable(bag, "Sanbi").is_empty(), "only Waterfall refills it")
	_check(Food.refill(save, bag, piece) and int(save.pearls) == 90 and Food.bites(bag) == 6, "refilled for 42 (the lore's price)")


func _test_not_sold() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 50
	var bag := Bags.backpack(save.play)
	Food.take_away(save, bag, Food.dish("hard_mud"))
	_check(bag.fish().is_empty(), "food isn't one of his fish: no market buys it")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
