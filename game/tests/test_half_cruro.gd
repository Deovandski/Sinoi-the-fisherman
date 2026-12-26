extends SceneTree
## The Half-Cruro guild (white paper chapter 9): its own five hearts, two good
## turns a week that never cost him, a parcel for a friend, the road, and the
## boat that opens at three hearts and is cheaper at five.
##   godot --headless --path game -s res://tests/test_half_cruro.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")
const ROADS := {"Cruro": [80, 50], "Tastyleaf": [120, 75]}

var _failures := 0


func _initialize() -> void:
	await process_frame
	_test_hello()
	_test_hearts()
	_test_week()
	_test_write()
	_test_dinner()
	_test_forway_share()
	_test_parcel()
	_test_road()
	_test_boat()
	_test_words()
	_test_town()
	print("HALF CRURO: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	quit(1 if _failures > 0 else 0)


func _save(points := 0, met := true) -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	save.pearls = 1000
	save.play.half_cruros = {"points": points, "met": met}
	return save


func _put(bag: Backpack, id: String, value: int, fish := true) -> void:
	bag.add_to_hand(id, 0, {"fish": id, "value": value, "quality": 0, "size_cm": 30.0} if fish else Junk.catch_data(Junk.entry(id), value, "Sanbi"))


func _test_hello() -> void:
	var save := _save(0, false)
	_check(not HalfCruros.met(save) and not Factions.shown(save).has(HalfCruros.WHO), "a stranger: not in the Journal yet")
	_check(HalfCruros.say_hi(save) and HalfCruros.points(save) == 1, "the first hello counts")
	_check(not HalfCruros.say_hi(save) and HalfCruros.points(save) == 1, "once")
	_check(Factions.shown(save).has(HalfCruros.WHO), "then the Journal shows them")


func _test_hearts() -> void:
	var save := _save()
	_check(HalfCruros.max_hearts() == 5, "five hearts")
	_check(HalfCruros.add(save, 2) == 0 and HalfCruros.add(save, 1) == 1, "three points a heart")
	HalfCruros.add(save, 99)
	_check(HalfCruros.hearts(save) == 5, "never past the last")
	HalfCruros.add(save, -99)
	_check(HalfCruros.points(save) == 0, "never under none")
	_check(Barter.points(save, "Cruro") == 0, "the Cruro trader's hearts are his own")


func _test_week() -> void:
	var save := _save()
	var asked := {}
	for day in range(1, 60):
		save.play.day = day
		var w := HalfCruros.week(save)
		_check(int(VrakiDate.of(maxi(w, 1)).weekday_index) == 0 or w < 1, "day %d: the week starts on a Freeday" % day)
		var words := var_to_str(HalfCruros.turns(save)) + HalfCruros.parcel_to(save)
		_check(not asked.has(w) or asked[w] == words, "day %d: the same all week" % day)
		asked[w] = words
		_check(var_to_str(HalfCruros.turns(_with_day(day))) == var_to_str(HalfCruros.turns(save)), "and in every game")
	var kinds := {}
	for w in asked:
		kinds[asked[w]] = true
	_check(kinds.size() > 2, "another ask another week (%d)" % kinds.size())


func _with_day(day: int) -> Dictionary:
	var save := _save(6)
	save.play.day = day
	return save


## Something to write with: what the market sells for it never costs him.
func _test_write() -> void:
	for id in HalfCruros.config().write["items"]:
		_check(not Junk.entry(str(id)).is_empty(), "%s is junk the game has" % id)
	var price := -1
	for s in Junk.shop_at("Sanbi"):
		if str(s.item) == "junk_black_ink":
			price = int(s.pearls)
	_check(price > 0, "Sanbi's market sells Black Ink")
	var save := _save()
	var bag := Bags.backpack(save.play)
	var n := int(HalfCruros.turn(save, "write").count)
	_check(not HalfCruros.can_do(save, bag, "write"), "nothing to write with yet")
	for i in n:
		_check(bool(Junk.buy(save, bag, "junk_black_ink", "Sanbi").ok), "bought a Black Ink")
	var got := HalfCruros.do_turn(save, bag, "write")
	_check(bool(got.ok) and int(save.pearls) >= 1000, "handed over, and he hasn't lost a pearl (%d)" % int(save.pearls))
	_check(HalfCruros.points(save) == 2 and HalfCruros.payers(save, bag, "write").is_empty(), "two points, and the ink is gone")
	_check(HalfCruros.payers(save, Bags.backpack(save.play), "write").is_empty(), "from the save's backpack too")
	Junk.buy(save, bag, "junk_black_ink", "Sanbi")
	Junk.buy(save, bag, "junk_black_ink", "Sanbi")
	_check(not bool(HalfCruros.do_turn(save, bag, "write").ok), "once a week")
	save.play.day = int(save.play.day) + 5
	_check(HalfCruros.can_do(save, bag, "write"), "and again the next")
	var worthless := _save()
	var soggy := Bags.backpack(worthless.play)
	for i in 2:
		_put(soggy, "junk_soggy_forway_and_you", 0, false)
	_check(int(HalfCruros.do_turn(worthless, soggy, "write").pearls) >= 10, "a journal no market wants is worth something here")


func _test_dinner() -> void:
	var save := _save()
	var bag := Bags.backpack(save.play)
	var n := int(HalfCruros.turn(save, "dinner").count)
	_put(bag, "hash_sanbi", 5)
	_put(bag, "sanbi", 900)
	_put(bag, "junk_grubs", 1, false)
	for i in n:
		_check(not HalfCruros.can_do(save, bag, "dinner") or i == n - 1, "%d fish aren't enough" % (i + 1))
		_put(bag, "sabala", 3 + i)
	var price := 0
	for p in HalfCruros.payers(save, bag, "dinner").slice(0, n):
		price += Market.price_today(save, p.data, "Sanbi")
	var got := HalfCruros.do_turn(save, bag, "dinner")
	_check(bool(got.ok) and int(got.pearls) == price and int(save.pearls) == 1000 + price, "paid what the market pays (%d)" % price)
	_check(bag.pieces.any(func(p): return str(p.item) == "sanbi"), "the best fish stays his")
	_check(bag.pieces.any(func(p): return str(p.item) == "hash_sanbi"), "no Hash fish for dinner")
	_check(bag.pieces.any(func(p): return Gear.is_gear(str(p.item))), "nor his rod")


func _test_forway_share() -> void:
	var save := _save()
	Loans.borrow_forway(save, int(Loans.forway_amounts()[0]))
	var purse := int(save.pearls)
	var owed := Loans.forway_owed(save)
	var bag := Bags.backpack(save.play)
	for i in 4:
		_put(bag, "sabala", 40)
	var got := HalfCruros.do_turn(save, bag, "dinner")
	_check(int(got.kept) < int(got.pearls) and int(save.pearls) == purse + int(got.kept) and Loans.forway_owed(save) < owed, "Forway takes its share of it, as of any sale")


func _test_parcel() -> void:
	var stranger := _save(8)
	_check(not HalfCruros.carry(stranger), "no parcel for a stranger")
	var save := _save(9)
	var to := HalfCruros.parcel_to(save)
	_check(["Cruro", "Tastyleaf"].has(to), "a parcel for Cruro or Tastyleaf")
	_check(HalfCruros.carry(save) and HalfCruros.parcel(save) == to, "a friend carries it")
	_check(not HalfCruros.carry(save), "one a week")
	_check(not HalfCruros.deliver(save), "nobody to take it in Sanbi")
	save.location = to
	save.play.journey = {"from": "Sanbi", "to": to}
	_check(not HalfCruros.deliver(save), "nor on the road")
	save.play.journey = {}
	save.play.day = int(save.play.day) + 15
	_check(HalfCruros.parcel(save) == to and not HalfCruros.done(save, "parcel"), "a new week doesn't take it from him")
	_check(not HalfCruros.can_carry(save), "nor give him a second one")
	_check(HalfCruros.deliver(save) and HalfCruros.points(save) == 11, "delivered: two points")
	_check(not HalfCruros.deliver(save), "once")
	save.play.day = int(save.play.day) + 10
	_check(HalfCruros.done(save, "write") == false and str(HalfCruros.news(save).get("place", "")) == to, "told when the map has a moment")
	_check(HalfCruros.news(save).is_empty(), "and only once")


## The road: a Cruro who just fled, only near the swamp and the lakes.
func _test_road() -> void:
	var e := RoadEvents.event("half_cruro_runaway")
	_check(not e.is_empty(), "the event is there")
	var save := _save(0, false)
	Factions.chose(save, e.choices[0])
	_check(HalfCruros.points(save) == 3 and Factions.hearts(save, HalfCruros.WHO) == 1, "hiding him: a heart")
	_check(not HalfCruros.met(save), "but he hasn't met the guild")
	Factions.chose(save, e.choices[1])
	_check(HalfCruros.points(save) == 0, "pointing at him costs it")
	HalfCruros.add(save, 15)
	_check(Travel.locked(save, "half_cruro"), "the boat waits for a hello, whatever the road earned")
	HalfCruros.say_hi(save)
	_check(not Travel.locked(save, "half_cruro"), "then it's open")


func _test_boat() -> void:
	for to in ROADS:
		var trip := Travel.trip_for("Sanbi", to, "half_cruro")
		for back in [false, true]:
			for points in [0, 8, 9, 14, 15]:
				var save := _save(points)
				save.location = to if back else "Sanbi"
				var dest: String = "Sanbi" if back else to
				var cost: int = ROADS[to][1 if points == 15 else 0]
				_check(Travel.price_for(save, trip, "half_cruro") == cost, "%s at %d points: %d pearls" % [to, points, cost])
				var went := Travel.go(save, dest, "half_cruro")
				if points < 9:
					_check(not went.ok and str(went.reason) == "locked", "%d points: not yet" % points)
				else:
					_check(went.ok and int(save.pearls) == 1000 - cost and str(save.location) == dest, "%d points: off to %s" % [points, dest])
		_check(Travel.price_for(_save(9), trip, "half_cruro") < Travel.price_for(_save(9), trip, "private"), "cheaper than the private boat")
	_check(Travel.has_crew("half_cruro") and not Travel.has_escort("half_cruro") and Travel.has_bunk(_save(9), "half_cruro") and Travel.auto_nights("half_cruro"), "a bunk every night, and its crew's protection (#1140)")
	_check(is_equal_approx(Travel.encounter_cut(_save(9), "half_cruro"), Travel.encounter_cut(_save(9), "private")), "and as little trouble")


func _test_words() -> void:
	_check(HalfCruros.boat_words(_save(0, false)) == "Friends of the guild only.", "a stranger: his pick, word for word")
	var said := {}
	for points in [0, 3, 9, 15]:
		said[HalfCruros.boat_words(_save(points))] = true
	_check(said.size() == 4, "other words as they get to know him")


## Its house in Sanbi, and nowhere else.
func _test_town() -> void:
	var save := _save()
	_check(TownServices.at(save, "Sanbi").any(func(s): return str(s.id) == "guild"), "the guild is in Sanbi")
	_check(not TownServices.at(save, "Forway").any(func(s): return str(s.id) == "guild"), "and only there")
	var pins := CityPoints.everywhere(save, "Sanbi").filter(func(p): return str(p.service) == "guild")
	_check(pins.size() == 1, "one pin, on its own house (%d)" % pins.size())


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
