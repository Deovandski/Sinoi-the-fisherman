extends SceneTree
## Camps, Eguas and ways to travel (issue #279): camps are backpack gear
## that give a better night on the road; an Egua cuts fares, adds saddlebag
## rows, makes trouble rarer and costs a pearl a night; the wagon and an
## escort are dearer ways to travel; the bandits' leftovers can hold an Egua.

const SaveManagerScript = preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_camps()
	_test_camp_nights()
	_test_camp_market()
	_test_egua()
	_test_egua_market()
	_test_ways()
	_test_leftovers()
	if _failures == 0:
		print("All camp and Egua tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_camps() -> void:
	var camps := Gear.camps()
	_check(camps.size() == 4, "four kinds of camp")
	var last := 0.0
	for c in camps:
		_check(Gear.kind_of(str(c.id)) == "camp" and Gear.icon(str(c.id)) != null, "%s is a camp with an icon" % c.id)
		_check(float(c.energy) > last, "%s rests better than the one before" % c.id)
		last = float(c.energy)
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	_check(Gear.best_camp(Bags.backpack(save.play)).is_empty(), "a new game has no camp")
	_check(Gear.buy(save, "camp_bedroll") == "" and Gear.buy(save, "camp_bedroll") == "", "a camp can be bought twice")
	var bag := Bags.backpack(save.play)
	_check(bag.pieces.filter(func(p): return str(p.item) == "camp_bedroll").size() == 2, "both bedrolls are carried")
	_check(Gear.buy(save, "camp_patched_tent") == "", "and a tent")
	_check(str(Gear.best_camp(Bags.backpack(save.play)).get("id", "")) == "camp_patched_tent", "the best camp is the tent")


func _test_camp_nights() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	Gear.buy(save, "camp_oiled_tent")
	var trip := Travel.find("Forway", "Flatland")   # on land (Sanbi to Tolerideme is by boat since #994)
	var ids := RoadNights.options(trip, 0, "", save).map(func(o): return str(o.id))
	var camp := ""
	for id in ids:
		if str(id).begins_with(Inn.CAMP):
			camp = id
	_check(camp.begins_with(Inn.CAMP + "camp_oiled_tent"), "a night on the road offers his tent (%s)" % [ids])
	_check(camp.ends_with(Inn.FIRE) and ids.find(camp) < ids.find(RoadNights.CAMPFIRE), "pitched by the campfire every road has now (#783), and offered before it")
	_check(Inn.wake_energy("camp:camp_oiled_tent", 10, 0) == 8, "the oiled tent wakes him at 75% (rounded up)")
	_check(Inn.wake_energy("camp:camp_bedroll+fire", 10, 0) == 6, "a bedroll by a campfire: 45% + 10%")
	_check(Inn.wake_energy("camp:camp_fost_pavilion+fire", 10, 0) == 10, "never more than full")
	_check(Inn.wake_energy("camp:camp_bedroll", 10, 9) == 9, "a camp never takes energy away")
	var wagon := RoadNights.options(trip, 0, "", save, "private").map(func(o): return str(o.id))
	_check(wagon.has(Inn.WAGON), "on the private wagon, its bunk is offered")
	_check(Inn.wake_energy(Inn.WAGON, 10, 0) == 6, "the bunk wakes him at 55%")
	_check(not RoadNights.options(trip, 0, "", save, "shared").map(func(o): return str(o.id)).has(Inn.WAGON), "on the shared wagon, there's no bunk")


func _test_camp_market() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000
	Gear.buy(save, "camp_patched_tent")
	var paid := int(save.pearls)
	var counter := MarketCounter.new(save, "Sanbi")
	var tent := {}
	for p in counter.mine.pieces:
		if str(p.item) == "camp_patched_tent":
			tent = p
	_check(counter.move_up(tent, "camps") == "", "his tent goes up on the camp stall")
	_check(counter.pending(), "selling it is a deal")
	counter.deal()
	_check(int(save.pearls) == paid + 60, "sold back for half (60)")
	_check(Gear.best_camp(Bags.backpack(save.play)).is_empty(), "and it's gone")
	var counter2 := MarketCounter.new(save, "Sanbi")
	var on_stall := (counter2.stalls.camps as Backpack).pieces.filter(func(p): return str(p.item) == "camp_bedroll")
	_check(not on_stall.is_empty(), "the camp stall sells bedrolls")
	_check(counter2.move_down(on_stall[0], "camps") == "", "a bedroll moves into the backpack")
	counter2.deal()
	_check(int(save.pearls) == paid + 60 - 40, "and costs 40")


func _test_egua() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(not Egua.owns(save) and Egua.fare_factor(save) == 1.0 and Egua.encounter_cut(save) == 0.0, "no Egua: no change")
	var rows_before := Bags.backpack(save.play).size.y
	Egua.give(save, "child")
	_check(Egua.kind(save) == "child" and Egua.fare_factor(save) == 0.5, "a child Egua halves the fare")
	_check(Bags.backpack(save.play).size.y == rows_before + 4 and Bags.backpack(save.play).pages() == 2, "and adds a saddlebag tab")
	_check(is_equal_approx(Egua.encounter_cut(save), 0.05), "and cuts trouble by 5%")
	Egua.give(save, "adult")
	_check(Egua.fare_factor(save) == 0.0 and Bags.backpack(save.play).size.y == rows_before + 8, "an adult rides free, two tabs")
	_check(Egua.price_at("Forway", 7, "child") == 500 and Egua.price_at("Sanbi", 7, "adult") == 5000, "the lore's price at the stables")
	for place in ["Cruro", "Winga"]:
		for day in [1, 2, 3]:
			var p := Egua.price_at(place, day, "child")
			_check(p >= 550 and p <= 700, "more away from the stables (%s day %d: %d)" % [place, day, p])
	_check(Egua.price_at("Cruro", 4, "child") == Egua.price_at("Cruro", 4, "child"), "the same price all day")
	save.pearls = 3
	_check(Egua.nightly(save) == 1 and int(save.pearls) == 2, "a pearl a night")
	save.pearls = 0
	_check(Egua.nightly(save) == 0 and int(save.pearls) == 0, "never below zero")
	var plain: Dictionary = SaveManagerScript.default_data()
	plain.pearls = 5
	_check(Egua.nightly(plain) == 0 and int(plain.pearls) == 5, "no Egua, no keep")
	# Fewer encounters with an Egua.
	var trip := Travel.find("Sanbi", "Tolerideme")
	var without := 0
	var with_egua := 0
	for day in range(1, 400):
		without += RoadEvents.encounters(day, trip).size()
		with_egua += RoadEvents.encounters(day, trip, 0.05).size()
	_check(with_egua < without, "an Egua meets less trouble (%d < %d)" % [with_egua, without])


func _test_egua_market() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 600
	var counter := MarketCounter.new(save, "Sanbi")
	_check(counter.pick_egua("adult") != "", "can't afford an adult")
	_check(counter.pick_egua("child") == "", "a child Egua is picked")
	_check(counter.mine.size.y == Bags.backpack(save.play).size.y + 4, "the counter shows the saddlebag tab")
	counter.deal()
	_check(Egua.kind(save) == "child" and int(save.pearls) == 100, "bought for 500 at Sanbi's stable")
	_check(Bags.backpack(save.play).size.y == Bags.size_of(Bags.current(save.play)).y + 4, "the backpack keeps the tab")
	var sell := MarketCounter.new(save, "Sanbi")
	_check(sell.pick_egua("sell") == "", "selling it back")
	sell.deal()
	_check(not Egua.owns(save) and int(save.pearls) == 350, "for half (250)")
	_check(Bags.backpack(save.play).size.y == Bags.size_of(Bags.current(save.play)).y, "and the saddlebags go with it")
	# Un-picking a backpack counts the Egua as picked since (issue #309).
	save.pearls = 5000
	Egua.give(save, "child")
	var back := MarketCounter.new(save, "Sanbi")
	var one_tab := Bags.tab_size().y
	_check(back.pick_bag("canvas") == "" and back.mine.pages() == 3, "Canvas with a child Egua: 3 tabs")
	_check(back.pick_egua("sell") == "" and back.mine.pages() == 2, "selling the Egua: 2")
	_check(back.pick_bag("canvas") == "" and back.mine.pages() == 1, "un-picking Canvas: back to 1, the Egua sold (got %d)" % back.mine.pages())
	save.play.egua = {}
	var buy := MarketCounter.new(save, "Sanbi")
	_check(buy.pick_bag("canvas") == "" and buy.pick_egua("child") == "" and buy.mine.pages() == 3, "Canvas and a child Egua: 3 tabs")
	_check(buy.pick_bag("canvas") == "" and buy.mine.pages() == 2, "un-picking Canvas keeps the Egua's tab (got %d)" % buy.mine.pages())
	# A tab's top-left cell means "into this tab" (a drop on a tab, issue #309).
	var into := MarketCounter.new(save, "Sanbi")
	into.pick_bag("canvas")
	var stall: Backpack = into.stalls.fish
	var fish := stall.add_to_hand("sabala")
	stall.place(fish, Vector2i(0, 0))
	var moved := MarketCounter.carry(stall, fish, into.mine, Vector2i(0, one_tab))
	_check(not moved.is_empty() and into.mine.page_of(moved.cell) == 1, "carried into the tab asked (got %s)" % str(moved.get("cell")))
	# Swapping: the old one goes in part payment.
	save.pearls = 5000
	save.play.egua = {}
	Egua.give(save, "child")
	var swap := MarketCounter.new(save, "Forway")
	_check(swap.egua_cost() == 0, "nothing picked, nothing to pay")
	_check(swap.pick_egua("adult") == "" and swap.egua_cost() == 4750, "an adult for 5000 less 250 for the child")
	swap.deal()
	_check(Egua.kind(save) == "adult" and int(save.pearls) == 250, "swapped")


func _test_ways() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var trip := Travel.find("Sanbi", "Tolerideme")
	var lift := Travel.elevator_fares(save, trip, "shared")   # up Waterfall's cliff on the way (Q12)
	var shared := Travel.price_for(save, trip, "shared") - lift
	_check(lift == 20 and shared == Travel.price(trip), "the shared wagon costs the plain fare, plus the elevator")
	_check(Travel.price_for(save, trip, "private") == roundi(shared * 1.6) + 8 * int(trip.circles) + lift, "the private wagon: 1.6 times, plus the escort's 8 a circle")
	_check(Travel.encounter_cut(save, "private") > 0.0 and Travel.encounter_cut(save, "shared") == 0.0, "the private wagon's guards keep some trouble off")
	Egua.give(save, "child")
	_check(Travel.price_for(save, trip, "ride") == roundi(shared * 0.5) + lift, "a child Egua halves the fare")
	_check(Travel.price_for(save, trip, "ride_escort") == roundi(shared * 0.5) + 8 * int(trip.circles) + lift, "but not the escort's pay")
	_check(Travel.price_for(save, trip, "shared") == shared + lift, "the shared wagon's fare isn't cut")
	Egua.give(save, "adult")
	_check(Travel.price_for(save, trip, "ride") == lift, "an adult Egua rides free, and its rider pays the elevator")
	save.pearls = 1000
	var gone := Travel.go(save, "Tolerideme", "ride_escort")
	_check(gone.ok and int(save.pearls) == 1000 - 8 * int(trip.circles) - lift, "riding with an escort pays the escort")


func _test_leftovers() -> void:
	var e := RoadEvents.event("bandit_leftovers")
	_check(not e.is_empty() and str(e.kind) == "bandits", "the bandits' leftovers are a road event")
	_check(float(e.get("weight", 1.0)) < 1.0, "and a rare one")
	_check(str(e.get("source", "")).contains("friend"), "credited to Deo's friend")
	var save: Dictionary = SaveManagerScript.default_data()
	var rng := RandomNumberGenerator.new()
	var said := RoadEvents.apply(save, {"egua": "child", "pearls": 15}, rng)
	_check(Egua.kind(save) == "child", "the Egua tied behind the cart is his")
	_check(said.any(func(l): return str(l.what) == "egua"), "and the card says so")
	Egua.give(save, "adult")
	RoadEvents.apply(save, {"egua": "child"}, rng)
	_check(Egua.kind(save) == "adult", "he keeps his own when he has one")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
