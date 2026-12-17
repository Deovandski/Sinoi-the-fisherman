extends SceneTree
## Itanema at home (issue #839): her 3 pearls a day, a missed day costs her
## happiness and is owed, gifts sent home by Winga, her moods, and what her
## sadness does to Sinoi; a toy store at every market; her handheld hidden at
## home in Sanbi, and the pop-up the first time he's away (issue #849).

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_new_game()
	_test_keep()
	_test_missed()
	_test_gifts()
	_test_moods()
	_test_stores()
	_test_status()
	_test_on_screen()
	_test_home_gifts()
	if _failures == 0:
		print("ITANEMA CARE OK")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	return SaveManagerScript.default_data()


func _test_new_game() -> void:
	var save := _save()
	_check(ItanemaCare.happy(save) == int(ItanemaCare.config().start), "a new game starts her at %d" % int(ItanemaCare.config().start))
	_check(ItanemaCare.owed(save) == 0 and str(ItanemaCare.mood(save).id) == "happy", "nothing owed, and she's happy")


## Each morning: 3 pearls paid, and she misses him a little.
func _test_keep() -> void:
	var save := _save()
	save.pearls = 20
	var before := ItanemaCare.happy(save)
	var paid := ItanemaCare.morning(save)
	_check(paid == 3 and int(save.pearls) == 17, "her 3 pearls are paid (%d)" % paid)
	_check(ItanemaCare.happy(save) == before - int(ItanemaCare.config().daily_drop), "she misses him a little each day")
	# Through Trip.dawn too.
	save.pearls = 10
	Trip.dawn(save)
	_check(int(save.pearls) <= 7, "a new day pays her keep")


## A day he can't pay: owed, and it costs her; paid first once he can.
func _test_missed() -> void:
	var save := _save()
	save.pearls = 1
	var before := ItanemaCare.happy(save)
	ItanemaCare.morning(save)
	_check(int(save.pearls) == 0 and ItanemaCare.owed(save) == 2, "he pays what he has, the rest is owed (%d)" % ItanemaCare.owed(save))
	_check(ItanemaCare.happy(save) == before - int(ItanemaCare.config().daily_drop) - int(ItanemaCare.config().missed_drop), "a missed day costs her more")
	save.pearls = 20
	ItanemaCare.morning(save)
	_check(ItanemaCare.owed(save) == 0 and int(save.pearls) == 15, "what's owed is paid first, with the day's 3")


## A gift in Sanbi reaches her at once; from away it lands with the Winga.
func _test_gifts() -> void:
	var save := _save()
	save.pearls = 200
	var cfg: Dictionary = ItanemaCare.config()
	ItanemaCare.state(save).happy = 40
	var doll := ItanemaCare.gift("doll_sanbi")
	_check(ItanemaCare.send(save, "doll_sanbi", "Sanbi") == int(save.play.day), "in Sanbi it lands today")
	_check(ItanemaCare.happy(save) == 40 + int(doll.happy) and int(save.pearls) == 200 - int(doll.pearls), "she has it at once, and he paid")
	var lands := ItanemaCare.send(save, "doll_forway", "Forway")
	_check(lands == int(save.play.day) + Winga.days("Forway", "Sanbi") and lands > int(save.play.day), "from Forway it lands with the Winga (day %d)" % lands)
	var h := ItanemaCare.happy(save)
	_check((ItanemaCare.state(save).mail as Array).size() == 1 and ItanemaCare.happy(save) == h, "on its way, not yet hers")
	save.play.day = lands
	save.pearls = 500
	ItanemaCare.morning(save)
	_check((ItanemaCare.state(save).mail as Array).is_empty() and ItanemaCare.happy(save) > h - 10, "it reaches her the morning it lands")
	save.pearls = 0
	_check(ItanemaCare.send(save, "doll_forway", "Forway") == -1, "no gift he can't pay for")
	_check(int(cfg.gift_days) * int(cfg.daily_drop) <= 50, "a gift every %d days keeps her steady" % int(cfg.gift_days))


## Sad, his fights are harder and he tires faster, more when very sad.
func _test_moods() -> void:
	var save := _save()
	ItanemaCare.state(save).happy = 80
	_check(ItanemaCare.difficulty(save) == 0.0 and ItanemaCare.drain(save) == 1.0, "happy: nothing on him")
	ItanemaCare.state(save).happy = 20
	var sad_d := ItanemaCare.difficulty(save)
	_check(str(ItanemaCare.mood(save).id) == "sad" and sad_d > 0.0 and ItanemaCare.drain(save) > 1.0, "sad: harder fights, faster tiring")
	ItanemaCare.state(save).happy = 5
	_check(ItanemaCare.difficulty(save) > sad_d and ItanemaCare.drain(save) > 1.1, "very sad: more so")
	save.play.trip = {"energy_rate": 1.0}
	_check(Trip.energy_rate(save) >= ItanemaCare.drain(save), "the trip's energy drain counts her")


## Every market has a toy store; every gift is sold at one at least.
func _test_stores() -> void:
	_check(ItanemaCare.has_store("Sanbi") and ItanemaCare.has_store("Forway"), "Sanbi and Forway have toy stores")
	for g in ItanemaCare.config().get("gifts", []):
		if (g.get("sold_at", []) as Array).is_empty():
			continue   # Zico's gift comes from him, not a store (#887)
		var somewhere := false
		for p in Travel.places():
			var id: String = str(p.get("id", "")) if typeof(p) == TYPE_DICTIONARY else str(p)
			if ItanemaCare.gifts_at(id).any(func(x): return str(x.id) == str(g.id)):
				somewhere = true
		_check(somewhere, "%s is sold at some market" % g.id)
	for p in Travel.places():
		var id: String = str(p.get("id", "")) if typeof(p) == TYPE_DICTIONARY else str(p)
		var none: bool = id in (ItanemaCare.config().get("no_toys", []) as Array)
		_check(ItanemaCare.has_store(id) == (Market.has_market(id) and not none), "%s: a toy store where there's a market" % id)


## Her card among Sinoi's warnings when she's sad or her keep is owed.
func _test_status() -> void:
	var save := _save()
	_check(not SinoiStatus.items(save).any(func(i): return str(i.id) == "itanema"), "no card when she's fine")
	ItanemaCare.state(save).happy = 20
	var card: Array = SinoiStatus.items(save).filter(func(i): return str(i.id) == "itanema")
	_check(card.size() == 1 and str(card[0].bad) == "orange", "a card when she's sad")
	ItanemaCare.state(save).happy = 80
	ItanemaCare.state(save).owed = 3
	_check(SinoiStatus.items(save).any(func(i): return str(i.id) == "itanema"), "and when her keep is owed")


## Her handheld hides at home in Sanbi unless she's sad, and her keep still
## runs there; the pop-up comes the first time he's away, once (issue #849).
func _test_on_screen() -> void:
	var save := _save()
	_check(str(save.location) == ItanemaCare.HOME, "a new game starts in Sanbi")
	_check(not ItanemaCare.on_screen(save), "hidden at home in Sanbi")
	_check(not ItanemaCare.needs_intro(save), "no pop-up at home")
	save.pearls = 10
	ItanemaCare.morning(save)
	_check(int(save.pearls) == 7, "her keep is still paid in Sanbi")
	ItanemaCare.state(save).happy = 25
	_check(ItanemaCare.on_screen(save), "shown at home when she's sad")
	ItanemaCare.state(save).happy = 10
	_check(ItanemaCare.on_screen(save), "and when she's very sad")
	ItanemaCare.state(save).happy = 50
	save.location = "Tastyleaf"
	_check(ItanemaCare.on_screen(save), "shown away from Sanbi")
	_check(ItanemaCare.needs_intro(save), "the pop-up the first time he's away")
	ItanemaCare.intro_seen(save)
	_check(not ItanemaCare.needs_intro(save), "only once")
	save.location = ItanemaCare.HOME
	_check(not ItanemaCare.on_screen(save), "hidden again back home")
	_check(bool(ItanemaCare.new_state().has("intro")) and not bool(ItanemaCare.new_state().intro), "a new game hasn't seen it")


## Home in Sanbi (issue #729): a toy bought to carry goes in the backpack,
## and given at home it makes her happier than by Winga, at once.
func _test_home_gifts() -> void:
	var save := _save()
	Trip.begin_game(save)
	var bag := Bags.backpack(save.play)
	save.pearls = 40
	_check(Junk.is_junk("junk_toy_doll_sanbi") and str(Junk.entry("junk_toy_doll_sanbi").kind) == "toy", "every gift is a backpack piece too")
	_check(not bool(Junk.entry("junk_toy_doll_sanbi").get("market", true)), "no market buys a toy back")
	var r := ItanemaCare.carry(save, bag, "doll_sanbi")
	_check(bool(r.ok) and int(save.pearls) == 22, "Buy and carry: 18 balls, the doll in the backpack")
	_check(ItanemaCare.carried(bag) == [{"gift": "doll_sanbi", "count": 1}], "he carries one Sanbi rag doll")
	var purse := int(save.pearls)
	save.pearls = 5
	_check(str(ItanemaCare.carry(save, bag, "doll_forway").reason) == "pearls" and ItanemaCare.carried(bag).size() == 1, "short of balls: nothing bought")
	save.pearls = purse
	ItanemaCare.state(save).happy = 40
	var more := ItanemaCare.give(save, bag, "doll_sanbi")
	var expect := int(ItanemaCare.gift("doll_sanbi").happy) + int(ItanemaCare.config().in_person)
	_check(more == expect and ItanemaCare.happy(save) == 40 + expect, "given in person: its happiness and the bonus (+%d)" % more)
	_check(ItanemaCare.carried(bag).is_empty() and int(ItanemaCare.state(save).last_gift) == int(save.play.day), "the doll is hers now, her last gift today")
	_check(ItanemaCare.give(save, bag, "doll_sanbi") == 0, "nothing left to give")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var toy_on_line := false
	for i in 400:
		var j := Junk.roll("ocean", "Sanbi", "summer", rng)
		if not j.is_empty() and str(j.get("item", j.get("id", ""))).begins_with(Junk.TOY_PREFIX):
			toy_on_line = true
	_check(not toy_on_line, "a toy never comes up on the line")
