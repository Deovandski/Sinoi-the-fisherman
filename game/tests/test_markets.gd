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
	# The lore's economic regions (issue #268).
	_check(Market.regions("Sanbi") == ["sanbi"] and Market.regions("Wingarest") == ["tolerideme"] and Market.regions("Blood") == ["freeish"] and Market.regions("Flatland") == ["gandew"], "places sit in the World Lore's regions")
	_check(Market.regions("Forway").size() == 4 and Market.regions("Waterfall") == ["sanbi", "tolerideme"] and Market.regions("Sundeath") == ["freeish", "gandew"], "some sit in two or more (Forway in all four)")
	_check(is_equal_approx(Market.factor("Waterfall", "magatum"), (Market.factor("Sanbi", "magatum") + Market.factor("Wingarest", "magatum")) / 2.0), "a place in two regions averages their prices")
	var wanted: Array = Market.config().get("hash", {}).get("interested", [])
	_check(not wanted.has("Cruro") and not wanted.has("Fuhrair") and not wanted.has("Gandew"), "no Hash trophies wanted where there's no market or where Sinoi never goes")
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
	_test_counter()
	_test_counter_drag()
	_test_explainers()
	_test_sections()
	_test_throw_away()
	_test_desert()

	if _failures == 0:
		print("All market tests passed.")
	quit(1 if _failures > 0 else 0)


## Desert towns pay more for every fish (issue #963).
func _test_desert() -> void:
	_check(Market.desert_factor("Sundeath") > 1.0 and Market.desert_factor("Gandew") > 1.0, "the desert towns pay more")
	_check(is_equal_approx(Market.desert_factor("Sanbi"), 1.0), "elsewhere, no desert extra")
	var day := 7
	var fish := {"fish": "sanbi", "value": 40}
	var here := Market.price(fish, "Sundeath", day)
	var plain: float = 40.0 * Market.factor("Sundeath", "sanbi") * Market.swing(day, "Sundeath", "sanbi")
	_check(here == maxi(1, roundi(plain * Market.desert_factor("Sundeath"))), "a fish sells for the desert extra in Sundeath (%d)" % here)
	var junk := str(Junk.items()[0].id)
	var piece := {"fish": junk, "value": 10}
	_check(Market.price(piece, "Sundeath", day) == Junk.price(piece, "Sundeath", 1.0), "junk keeps its own price")


## Cruro barter (issue #206).
func _test_barter() -> void:
	_check(not Market.has_market("Cruro") and Barter.at("Cruro") and not Barter.at("Sanbi"), "Cruro has no market; a Cruro barters there")
	var save: Dictionary = SaveManagerScript.new().default_data()
	save.play = Trip.new_play()
	save["location"] = "Cruro"
	save.play.day = 5
	var offers := Barter.offers(save, "Cruro")
	_check(offers.size() == 3, "three offers a day")
	var treasures: Array = (Barter.config().get("treasures", []) as Array).map(func(t): return str(t.id))
	_check(treasures.has("fost_stone") and treasures.has("gold_nugget") and treasures.has("iron_ore") and treasures.has("river_glass"), "Deo's treasures: fost stone, river glass, a gold nugget, ore (issue #268)")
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
			elif str(o.kind) == "gear":   # issue #958
				_check(not Gear.entry(str(o.give)).is_empty(), "he gives known gear")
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
	elif str(offer.kind) == "gear":   # issue #958
		_check(bag.pieces.any(func(p): return str(p.item) == str(offer.give)), "the gear goes in the backpack")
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


## The counter (issue #245): nothing changes until the deal; fish up are
## sold, gear down is bought, a new rod replaces his, a bigger backpack grows.
func _test_counter() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	var bag := Bags.backpack(save.play)
	var sanbi := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 20, "quality": 1, "size_cm": 50.0, "caught_at": "c1"})
	bag.place(sanbi, bag.first_fit(sanbi))
	var hash_fish := bag.add_to_hand("hash_magatum", 0, {"fish": "hash_magatum", "value": 20, "caught_at": "c2"})
	bag.place(hash_fish, bag.first_fit(hash_fish))
	save.play.backpack = bag.to_dict()
	save.pearls = 150
	var purse := int(save.pearls)
	var saved_bag: Dictionary = (save.play.backpack as Dictionary).duplicate(true)

	var c := MarketCounter.new(save, "Sanbi")
	var mine_rod := {}
	for p in c.mine.pieces:
		if Gear.kind_of(str(p.item)) == "rod":
			mine_rod = p
	_check(c.move_up(mine_rod, "fish") != "", "his own gear can't go on the counter")
	var fish_piece := {}
	for p in c.mine.fish():
		if str(p.item) == "sanbi":
			fish_piece = p
	var price := c.fish_price(fish_piece)
	_check(c.move_up(fish_piece, "fish") == "" and c.fish_count() == 1 and c.fish_total() == price, "a fish moved up goes on the crate at today's price")
	_check(int(save.pearls) == purse and save.play.backpack == saved_bag, "nothing is sold until the deal")
	var crate_piece: Dictionary = c.stalls.fish.pieces[0]
	_check(c.move_down(crate_piece, "fish") == "" and c.fish_count() == 0, "and it can come back down")
	c.move_up(c.mine.fish().filter(func(p): return str(p.item) == "sanbi")[0], "fish")

	# A new rod: the old one is left on the counter, and taking it back undoes the swap.
	var rods: Backpack = c.stalls.rods
	var offer := {}
	for p in rods.pieces:
		if MarketCounter.gear_price(str(p.item)) <= purse + price and not p.get("left", false):
			offer = p
			break
	_check(not offer.is_empty(), "the rod stall has a rod he can pay for")
	var new_id := str(offer.item)
	_check(c.move_down(offer, "rods") == "", "a rod moved down is picked")
	_check(Gear.carried(c.mine).rod.id == new_id and c.cost() == MarketCounter.gear_price(new_id), "it replaces his rod, and costs its price")
	var left: Array = rods.pieces.filter(func(p): return p.get("left", false))
	_check(left.size() == 1 and str(left[0].item) == "rod_light_pearl", "his old rod is left on the counter")
	_check(c.move_down(left[0], "rods") == "" and Gear.carried(c.mine).rod.id == "rod_light_pearl" and c.cost() == 0, "taking the old one back undoes it")
	var again: Dictionary = rods.pieces.filter(func(p): return str(p.item) == new_id)[0]
	c.move_down(again, "rods")

	# Too dear: refused.
	var dear := {}
	for p in (c.stalls.reels as Backpack).pieces:
		if MarketCounter.gear_price(str(p.item)) > purse + price:
			dear = p
	if not dear.is_empty():
		_check(c.move_down(dear, "reels") != "" and c.cost() == MarketCounter.gear_price(new_id), "gear he can't pay for stays on the counter")

	# The deal: the fish sold, the rod paid for, the old rod gone.
	var out := c.deal()
	_check(int(out.earned) == price and int(out.paid) == MarketCounter.gear_price(new_id), "the deal sells and buys at once")
	_check(int(save.pearls) == purse + price - MarketCounter.gear_price(new_id), "the purse gets the sale less the rod")
	var after := Bags.backpack(save.play)
	_check(Gear.carried(after).rod.id == new_id and after.fish().size() == 1 and str(after.fish()[0].item) == "hash_magatum", "the backpack keeps the new rod and the unsold fish")
	_check(c.fish_count() == 0 and c.cost() == 0 and not c.pending(), "the counter is clear after the deal")

	# Hash fish where they're not wanted.
	var flat := MarketCounter.new(save, "Flatland")
	_check(flat.move_up(flat.mine.fish()[0], "fish") != "", "Hash fish don't go up where they're not wanted")

	# A bigger backpack: the grid grows at once, and back again.
	save.pearls = 10000
	var c2 := MarketCounter.new(save, "Sanbi")
	var bigger: Dictionary = Bags.better(save.play)[0]
	var was := c2.mine.size
	_check(c2.pick_bag(str(bigger.id)) == "" and c2.mine.size == Bags.size_of(bigger), "a picked backpack grows the grid")
	_check(c2.pick_bag(str(bigger.id)) == "" and c2.mine.size == was, "picking it again puts it back")
	c2.pick_bag(str(bigger.id))
	c2.deal()
	_check(str(save.play.bag) == str(bigger.id) and int(save.pearls) == 10000 - int(bigger.pearls), "the deal buys it")


## Dragging between the two grids (issue #245): a piece let go over the other
## view is reported with where it was drawn, and lands in the cell under it.
func _test_counter_drag() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	var bag := Backpack.new(Vector2i(8, 4))
	var fish := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 9, "caught_at": "d1"})
	bag.place(fish, Vector2i(0, 0))
	save.play.backpack = bag.to_dict()
	save.play.bag = "woven"
	var c := MarketCounter.new(save, "Sanbi")
	var top := BackpackView.new()
	var low := BackpackView.new()
	for v in [top, low]:
		v.trades = true
		v.show_hand = false
		get_root().add_child(v)
		v.size = Vector2(180, 70)
	low.position = Vector2(0, 100)
	top.bag = c.stalls.fish
	low.bag = c.mine
	var got := []
	low.dropped_away.connect(func(p, at): got.append([p, at]))
	var piece: Dictionary = c.mine.fish()[0]
	var start := low.piece_origin(piece) + Vector2(4, 4)
	var target := top.grid_rect().position + Vector2(top.cell_px() * 4, top.cell_px()) - low.LIFT + Vector2(4, 4) - Vector2(0, 100)
	low._press(start)
	low._move(start + Vector2(0, -10))
	low._move(target)
	low._release(target)
	_check(got.size() == 1, "letting go over the other grid reports the drop")
	if got.size() == 1:
		var cell := top.landing_for(str(piece.item), int(piece.rot), got[0][1])
		_check(cell == Vector2i(4, 1), "it lands in the cell under it (%s)" % cell)
		_check(c.move_up(piece, "fish", cell) == "" and (c.stalls.fish as Backpack).pieces[0].cell == Vector2i(4, 1), "and the counter puts it there")
	var tapped := []
	top.tapped.connect(func(p): tapped.append(p))
	var on_top: Dictionary = (c.stalls.fish as Backpack).placed()[0]
	var at := top.piece_origin(on_top) + Vector2(3, 3)
	top._press(at)
	top._release(at)
	_check(tapped.size() == 1 and tapped[0] == on_top, "a tap on a trading grid is reported, not selected")
	top.free()
	low.free()


## The ? box and holds on the counter (issue #247): a fish says its stats and
## price; gear is compared with what Sinoi carries.
## Issue #374: a fish dragged onto the trash can is gone at once, from the
## backpack or the crate, and from the save; gear can't be thrown away.
func _test_throw_away() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	for i in 3:
		var p := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 20, "caught_at": "throw%d" % i})
		bag.place(p, bag.first_fit(p))
	save.play.backpack = bag.to_dict()
	var c := MarketCounter.new(save, "Sanbi")
	var rod := {}
	for p in c.mine.pieces:
		if Gear.kind_of(str(p.item)) == "rod":
			rod = p
	_check(not c.is_his_fish(rod) and c.throw_away(rod) == "" and c.mine.pieces.has(rod), "gear can't be thrown away")
	var first: Dictionary = c.mine.fish()[0]
	_check(c.throw_away(first) != "" and c.mine.fish().size() == 2, "a fish from his backpack is thrown away")
	_check(Bags.backpack(save.play).fish().size() == 2, "and it's gone from the save at once, before any deal")
	var second: Dictionary = c.mine.fish()[0]
	c.move_up(second, "fish")
	var on_crate: Dictionary = c.stalls.fish.pieces[0]
	_check(c.throw_away(on_crate) != "" and c.fish_count() == 0 and Bags.backpack(save.play).fish().size() == 1, "a fish on the crate can be thrown away too")
	_check(c.mine.fish().size() == 1 and c.throw_away({"item": "sanbi", "data": {"fish": "sanbi"}}) == "", "only fish that are really his")


## The Market's menu (Deovandski, 2026-12-13): each section shows only its
## stalls, every stall is in one, and backpacks went with the camps.
func _test_sections() -> void:
	var seen := []
	for id in MarketMenu.SECTIONS:
		var stalls := Market.stalls_of(id)
		_check(not stalls.is_empty(), "the %s section has stalls" % id)
		for t in stalls:
			_check(not seen.has(t), "%s is in one section only" % t)
			seen.append(t)
	var all := ["fish", "rods", "reels", "tackle", "camps", "steen", "bags", "eguas", "trinkets"]
	for t in all:
		_check(seen.has(t), "%s has a section" % t)
	_check(Market.stalls_of("market") == ["fish", "trinkets"], "the market: fish and trinkets")
	_check(Market.stalls_of("fishing_store") == ["rods", "reels", "tackle"], "the fishing store: rods, reels and tackle")
	_check(Market.stalls_of("camping") == ["camps", "bags"], "Camping: camps and backpacks (Deovandski: \"Move the backpack store items under camps\")")
	_check(Market.stalls_of("") == [], "no section: every stall")
	_check(MarketMenu.section_name("fishing_store").ends_with("♥"), "the Fishing Store has its heart")
	_check(MarketMenu.title("camping", "Sanbi") == "Sanbi camping", "a section's title names the town")
	_check(MarketMenu.section_name("market") == "Fishmonger" and MarketMenu.title("market", "Sanbi") == "Sanbi fishmonger", "the fish section is the Fishmonger (#787)")
	_check(MarketMenu.title("", "Sanbi") == "Sanbi market", "the menu itself is still the town's market")
	_check(MarketMenu.section_icon("market") == HudIcons.icon("fishmonger") and HudIcons.icon("fishmonger") != HudIcons.icon("market"), "with its own icon")


func _test_explainers() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	save.pearls = 5000
	var c := MarketCounter.new(save, "Sanbi")
	var rod: Dictionary = (c.stalls.rods as Backpack).pieces.filter(func(p): return float(Gear.entry(str(p.item)).get("ease", 0.0)) > 0.0)[0]
	var info := Explainers.piece(save, "Sanbi", rod)
	_check(info.head.size() == 3 and info.has("price"), "a rod on the counter is compared with his, with its price")
	var easier: Array = (info.rows as Array).filter(func(r): return r[0] == TranslationServer.translate("Fights easier"))
	_check(easier.size() == 1 and easier[0][1] == "0%" and int(easier[0][3]) == 1, "the starter rod's 0%% against a better one, marked better")
	var his := {}
	for p in c.mine.pieces:
		if Gear.kind_of(str(p.item)) == "rod":
			his = p
	_check(Explainers.piece(save, "Sanbi", his).head.size() == 2, "his own rod just shows its stats")
	var tackle: Dictionary = (c.stalls.tackle as Backpack).pieces[0]
	var t := Explainers.piece(save, "Sanbi", tackle)
	_check(t.head.size() == 3 and (t.rows as Array).size() >= 2, "tackle shows what his tackle adds up to now and with it")
	var bag := Backpack.new(Vector2i(8, 4))
	var fish := bag.add_to_hand("sanbi", 0, {"fish": "sanbi", "value": 12, "quality": 2, "size_cm": 44.0, "caught_at": "e1"})
	var f := Explainers.piece(save, "Sanbi", fish)
	_check(f.has("price") and (f.rows as Array).size() >= 4 and str(f.title) != "", "a fish shows its quality, size, weight, whether his rod lands it, and its price")
	_check(not Explainers.piece(save, "Flatland", bag.add_to_hand("hash_sanbi", 0, {"fish": "hash_sanbi", "value": 20})).has("price"), "a Hash fish where it isn't wanted has no price")

	# A hold on a piece of the counter says it's held, and the release that follows does nothing.
	var view := BackpackView.new()
	view.trades = true
	view.explains = true
	view.show_hand = false
	get_root().add_child(view)
	view.size = Vector2(180, 70)
	view.bag = c.stalls.rods
	var held := []
	var tapped := []
	view.held.connect(func(p): held.append(p))
	view.tapped.connect(func(p): tapped.append(p))
	var at := view.piece_origin(rod) + Vector2(3, 3)
	view._press(at)
	view._press_ms -= 1000
	view._process(0.0)
	view._release(at)
	_check(held.size() == 1 and held[0] == rod and tapped.is_empty(), "holding a piece explains it instead of moving it")
	view.free()

