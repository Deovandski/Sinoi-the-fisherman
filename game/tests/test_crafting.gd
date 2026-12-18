extends SceneTree
## Crafting (issue #351): recipes from the junk's own lore, shown once Sinoi
## has held their materials; a craft takes an energy bar and a timehunk, its
## craft game decides it (the clock left sets the quality, the quality the
## worth), and a failed craft loses the materials (Deovandski: "lose them").
## Cut bait makes the next bites come sooner; Rakuja gel keeps snow out of
## the fights until the fishing trip ends.
##   godot --headless --path game -s res://tests/test_crafting.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_data()
	_test_craft_games()
	_test_craft_by_fire_tile()
	_test_known()
	_test_making()
	_test_failing()
	_test_quality()
	_test_bait()
	_test_gel()
	_test_junk_rules()
	_test_why_not()
	_test_pocket()
	_test_clean_rolls()
	_test_cleaning()
	_test_part_prices()
	_test_gear_recipes_750()
	_test_goods_757()
	_test_road_recipes_753()
	_check(SaveManagerScript.VERSION >= 52, "the save knows crafting (version 52)")
	if _failures == 0:
		print("CRAFTING OK")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	var recipes := Crafting.recipes()
	_check(recipes.size() == 23, "23 recipes: the four Deo approved, five fishing gear (#750), five goods (#757), seven road recipes (#753), the Topiela Pouch and Bone Wood (#759) (%d)" % recipes.size())
	for id in ["braided_rope", "white_ink", "cut_bait", "pearl_ring", "cut_bait_sabala", "luchuka_tooth_hook", "nutaranha_line", "hotasol_lantern", "fost_lamp", "black_ink", "karkoi_scale_buttons", "rusiara_whistle", "botoruka_love_charm", "bagarisa_fur_toothbrush", "topiela_pouch", "bone_wood"]:
		_check(not Crafting.recipe(id).is_empty(), "%s is a recipe" % id)
	_check(Crafting.recipe("rakuja_gel").is_empty(), "Rakuja Gel is a nari gel: a Nari Gel shop makes it, not Sinoi (#755)")
	for r in recipes:
		var from: Dictionary = r.get("from", {})
		_check(not from.is_empty() and str(r.get("name", "")) != "" and str(r.get("what", "")) != "", "%s: a name, what it does, and what it takes" % r.id)
		for item in from:
			_check(Junk.is_junk(str(item)) or not FishCatalog.entry(str(item)).is_empty(), "%s takes %s, a junk item or a fish (#753)" % [r.id, item])
		var makes := str(r.get("makes", ""))
		_check(makes != "" and Junk.is_junk(makes) and FishCatalog.art(makes, 16) != null and FishCatalog.art(makes, 32) != null, "%s makes %s, a backpack item with its pictures (#508)" % [r.id, makes])
		_check(not Crafting.game(str(r.game)).is_empty(), "%s has its craft game" % r.id)
	# What a craft makes to sell is worth more than what went into it, at its
	# best. Cut Bait and Rakuja Gel are for using (their lore prices, ~1 and ~8).
	for r in recipes:
		if str(Junk.entry(str(r.makes)).get("use", "")) != "":
			continue
		var parts := 0
		var from: Dictionary = r.from
		for item in from:
			parts += int((Junk.entry(str(item)).pearls as Array)[1]) * int(from[item])
		# Its own range, or what went into it plus a share (issue #757: the
		# lore prices the love charm and the toothbrush at ~12).
		_check(maxi(int((Junk.entry(str(r.makes)).pearls as Array)[1]), Crafting.worth_over(parts, 3)) > parts, "%s at its best is worth more than its materials" % r.id)


func _test_craft_games() -> void:
	for g in Crafting.games():
		var id := str(g.id)
		var engine := str(g.engine)
		_check(not FightCatalog.entry(engine).is_empty(), "%s runs on a fish game's code (%s)" % [id, engine])
		_check(not GameStatus.is_ready(engine), "%s doesn't run on a Ready game" % id)
		_check(LandGames.entry(id) == g and LandGames.is_craft(id), "%s is found like a land game, and it's a craft game" % id)
		_check(str(g.get("hint", "")) != "" and str(g.get("name", "")) != "", "%s has a name and a hint" % id)
		var mode := LandGames.create(id, 120.0)
		_check(mode != null, "%s builds" % id)
	_check(not LandGames.is_craft("run_for_it"), "a land game isn't a craft game")


func _test_known() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Crafting.known(save).is_empty(), "a new game knows no recipe")
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_white_coral")
	_check(not Crafting.notice(save, bag) and Crafting.known(save).is_empty(), "half of White Ink's materials: not yet")
	_add(bag, "junk_empty_nari_gel_vial")
	_check(Crafting.notice(save, bag), "the other half: a new recipe shows")
	_check(_ids(Crafting.known(save)) == ["white_ink"], "White Ink is known")
	# Sold or tossed, he still knows it.
	for p in bag.fish():
		bag.remove(p)
	Crafting.notice(save, bag)
	_check(_ids(Crafting.known(save)) == ["white_ink"], "a recipe stays known after its materials are gone")
	_check(not Crafting.can_make(save, bag, Crafting.recipe("white_ink")), "but he can't make it without them")


func _test_making() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_rubbery_vine")
	_check(not Crafting.has_materials(bag, Crafting.recipe("braided_rope")), "one vine isn't enough for rope")
	_add(bag, "junk_rubbery_vine")
	_add(bag, "junk_rubbery_vine")
	Crafting.notice(save, bag)
	var r := Crafting.recipe("braided_rope")
	_check(Crafting.can_make(save, bag, r), "two vines and energy: he can braid")
	var energy := int(save.play.energy)
	var clock := float(save.play.clock)
	var spent := Crafting.start(save, bag, r)
	_check(not spent.is_empty() and int(spent.bars) == 1 and int(save.play.energy) == energy - 1, "a craft takes one energy bar")
	_check(is_equal_approx(fposmod(float(save.play.clock) - clock, 1440.0), TimeKeeper.timehunk_seconds() * TimeKeeper.minutes_per_second()), "and a timehunk on the Time Keeper")
	_check(Crafting.held(bag, "junk_rubbery_vine") == 1, "two vines went into it, one is left")
	var made := Crafting.finish(save, bag, r, true, 0.6)
	_check(bool(made.won) and int(made.quality) == 3 and str(made.item) == "junk_braided_rope", "made fast, it's Prime")
	_check(int(made.value) == int((Junk.entry("junk_braided_rope").pearls as Array)[1]), "Prime is worth the top of its range")
	var piece: Dictionary = bag.fish().filter(func(p): return str(p.item) == "junk_braided_rope")[0]
	_check(bool(piece.data.crafted) and bool(piece.data.junk) and int(piece.data.quality) == 3 and bag.in_grid(piece), "it's in the backpack, marked as made, with its quality")
	_check(Junk.price(piece.data, "Sanbi") == int(made.value), "and it sells for its worth")
	# Kept in the save.
	var again := Bags.backpack(save.play)
	_check(Crafting.held(again, "junk_braided_rope") == 1 and Crafting.held(again, "junk_rubbery_vine") == 1, "the backpack is saved as the craft left it")
	# No energy, no crafting.
	_add(bag, "junk_rubbery_vine")
	save.play.energy = 0
	_check(not Crafting.can_make(save, bag, r) and Crafting.start(save, bag, r).is_empty(), "no energy, no crafting")
	# The Pearl Ring is the same ring the water gives up.
	var ring := Crafting.recipe("pearl_ring")
	_check(str(ring.makes) == "junk_pearl_ring" and Junk.is_treasure(str(ring.makes)), "a set pearl makes the treasure Pearl Ring")


func _test_failing() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_iron_ring")
	_add(bag, "junk_loose_pearl")
	var r := Crafting.recipe("pearl_ring")
	var before := bag.fish().size()
	Crafting.start(save, bag, r)
	var made := Crafting.finish(save, bag, r, false, 0.0)
	_check(not bool(made.won) and str(made.item) == "" and bag.fish().size() == before - 2, "a failed craft loses its materials (Deo: \"lose them\")")


func _test_quality() -> void:
	_check(Crafting.quality_for(1.0) == 3 and Crafting.quality_for(0.0) == 0, "quickest is Prime, at the bell is Normal")
	var last := 4
	for share in [0.9, 0.4, 0.2, 0.05]:
		var q := Crafting.quality_for(share)
		_check(q < last, "less clock left, a lower quality (%.2f: %d)" % [share, q])
		last = q
	_check(Crafting.worth("junk_white_ink", 0) < Crafting.worth("junk_white_ink", 3), "a better craft is worth more")
	_check(Crafting.quality_name(2) == "Great", "the qualities are the fish's names")


func _test_bait() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_half_eaten_fish")
	var r := Crafting.recipe("cut_bait")
	Crafting.start(save, bag, r)
	var made := Crafting.finish(save, bag, r, true, 0.2)
	_check(str(made.item) == "junk_cut_bait" and Crafting.held(bag, "junk_cut_bait") == 1 and Crafting.bait_left(save) == 0, "cut bait goes in the backpack, not yet on the hook (#508)")
	_check(Junk.price({"fish": "junk_cut_bait", "value": int(made.value)}, "Sanbi") == 1, "it sells for about 1, as the lore says")
	_check(Crafting.use_carried(save, bag, "clear") == ["junk_cut_bait"] and Crafting.held(bag, "junk_cut_bait") == 0 and Crafting.bait_left(save) == 3, "on a trip it goes on the hook by itself: the next 3 bites")
	_add(bag, "junk_cut_bait")
	_check(Crafting.use_carried(save, bag, "clear").is_empty() and Crafting.held(bag, "junk_cut_bait") == 1, "another waits while one is on the hook")
	var waits := []
	for i in 4:
		waits.append(Crafting.use_bait(save))
	_check(waits[0] < 1.0 and waits[2] < 1.0 and waits[3] == 1.0 and Crafting.bait_left(save) == 0, "three shorter waits, then the usual one")


func _test_gel() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Crafting.weather_difficulty(save, "snow") == Weather.difficulty("snow") and Weather.difficulty("snow") > 0.0, "snow makes fights harder")
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_rakuja_vine")
	save.pearls = 100
	_check(bool(GelShop.buy(save, bag, "rakuja_gel", true).ok), "the Nari Gel shop makes it from the vine (#755)")
	_check(Crafting.held(bag, "junk_rakuja_gel") == 1 and not Crafting.has_gel(save), "the gel goes in the backpack (#508)")
	_check(Crafting.use_carried(save, bag, "clear").is_empty() and Crafting.held(bag, "junk_rakuja_gel") == 1, "no snow: he keeps it")
	_check(Crafting.use_carried(save, bag, "snow") == ["junk_rakuja_gel"] and Crafting.held(bag, "junk_rakuja_gel") == 0, "snow: it goes on the reel by itself")
	_check(Crafting.has_gel(save) and Crafting.weather_difficulty(save, "snow") == 0.0, "with the gel on the reel, snow adds nothing")
	_check(Crafting.weather_difficulty(save, "storm") == Weather.difficulty("storm"), "but a storm is still a storm")
	Trip.end(save)
	_check(not Crafting.has_gel(save), "the gel wears off when the fishing trip ends")


func _test_junk_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 3000:
		var j := Junk.roll("ocean", "Sanbi", "summer", rng, {"junk": 1.0, "treasure": 0.0})
		_check(not Junk.is_crafted(str(j.get("id", ""))), "made things never come up on the line")
		if Junk.is_crafted(str(j.get("id", ""))):
			break
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	_add(bag, "junk_braided_rope")
	_add(bag, "junk_old_boot")
	_check(Junk.pieces(bag).size() == 1 and str(Junk.pieces(bag)[0].item) == "junk_old_boot", "the embassy's cleanup takes junk, not what he made")


func _test_why_not() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	var r := Crafting.recipe("white_ink")
	var why := CraftPanel.why_not(save, bag, r, false)
	_check(why.contains("White Coral") and why.contains("Empty Nari Gel Vial"), "an unknown recipe says what he has never held (%s)" % why)
	_add(bag, "junk_white_coral")
	Crafting.notice(save, bag)
	why = CraftPanel.why_not(save, bag, r, false)
	_check(not why.contains("White Coral") and why.contains("Empty Nari Gel Vial"), "only what he hasn't held yet (%s)" % why)
	_add(bag, "junk_empty_nari_gel_vial")
	Crafting.notice(save, bag)
	bag.remove(bag.fish().filter(func(p): return str(p.item) == "junk_white_coral")[0])
	why = CraftPanel.why_not(save, bag, r, true)
	_check(why.contains("1 White Coral") and not why.contains("Vial"), "a known recipe says what's missing (%s)" % why)
	_add(bag, "junk_white_coral")
	_check(CraftPanel.why_not(save, bag, r, true) == "", "nothing missing, nothing to say")
	save.play.energy = 0
	_check(CraftPanel.why_not(save, bag, r, true) != "", "no energy says so")


## The backpack's Pocket (issue #510): what he uses by himself, and the A badge.
func _test_pocket() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	_check(Pocket.is_auto("junk_cut_bait") and Pocket.is_auto("junk_rakuja_gel"), "bait and gel are used by himself")
	_check(not Pocket.is_auto("junk_braided_rope") and not Pocket.is_auto("karkoi") and not Pocket.is_auto("rod_light_pearl"), "rope, fish and gear aren't")
	_check(Pocket.items(bag).is_empty(), "an empty pocket")
	for item in ["junk_rakuja_gel", "junk_cut_bait", "junk_cut_bait", "junk_white_coral"]:
		_add(bag, item)
	var items := Pocket.items(bag)
	_check(items.size() == 2 and str(items[0].item) == "junk_cut_bait" and int(items[0].count) == 2 and int(items[1].count) == 1, "two kinds, counted, in junk.json's order")
	_check(Pocket.when("junk_cut_bait") != "" and Pocket.when("junk_rakuja_gel") != "" and Pocket.when("junk_white_coral") == "", "each says when he uses it")
	_check(Pocket.now_line(save) == "", "nothing on the line yet")
	Crafting.use_carried(save, bag, "snow")
	var now := Pocket.now_line(save)
	_check(now.contains("3") and now.contains("Rakuja"), "then bait on the hook and gel on the reel (%s)" % now)
	var row := Pocket.row(save, bag)
	# One bait went on the hook and the only gel on the reel: one bait left.
	_check(row.get_child_count() == 1 + 1 + 1, "the Pocket: its icon, Steen, and one chip for what's left (%d)" % row.get_child_count())
	row.free()
	_check(HudIcons.icon("auto") != null and HudIcons.icon("cut_bait").get_width() == 9 and HudIcons.icon("rakuja_gel").get_width() == 9, "the Pocket's icons")
	_check(NoticeChips.GLYPHS.has("A"), "the badge's A")


## Clean the Catch (issue #745): what a fish gives, the same in every game,
## and worth a bit more than the whole fish between them.
func _test_clean_rolls() -> void:
	var with_parts := 0
	for f in FishCatalog.entries():
		var parts: Array = f.get("parts", [])
		if parts.is_empty():
			continue
		with_parts += 1
		_check(not Market.is_hash(str(f.id)), "%s: no Hash fish has parts" % f.id)
		for slot in parts:
			_check(str(slot) == "pouch" or Junk.is_part(str(slot)), "%s's %s is a part" % [f.id, slot])
	_check(with_parts == 22, "the 22 fish the World Lore gives parts (%d)" % with_parts)
	for item in Junk.items().filter(func(e): return str(e.get("kind", "")) == "part"):
		_check(FishCatalog.art(str(item.id), 16) != null and FishCatalog.art(str(item.id), 32) != null, "%s has its pictures" % item.id)
		_check(float(item.get("weight", 0)) == 0.0, "%s never comes up on the line" % item.id)
	var sanbi := {"fish": "sanbi", "value": 20, "quality": 3, "size_cm": 70}
	var a := Crafting.parts_for(sanbi, "Sanbi", 4)
	_check(a == Crafting.parts_for(sanbi, "Sanbi", 4), "the same fish, day and place: the same cut, every game")
	_check(str(a[0].item) == "junk_fish_meal", "Fish Meal first")
	_check(a.size() == 3 and str(a[1].item) == "junk_sanbi_scales" and str(a[2].item) == "junk_fish_oil", "a Prime Sanbi: meal, scales and oil")
	var total := 0
	for p in a:
		total += int(p.value)
	_check(total == 22, "between them worth 1.1x the fish (%d)" % total)
	_check(int(a[1].value) > int(a[2].value), "the scales are worth more than the oil")
	var normal := Crafting.parts_for({"fish": "sanbi", "value": 12, "quality": 0, "size_cm": 50}, "Sanbi", 4)
	_check(normal.filter(func(x): return not str(x.item).ends_with("_roe")).size() == 2, "a Normal one: meal and one part (and now and then its roe, #938)")
	_check(Crafting.parts_for({"fish": "hash_magatum", "value": 50, "quality": 3}, "Sanbi", 4).is_empty(), "a Hash fish can't be cleaned")
	_check(Crafting.parts_for({"fish": "junk_old_boot", "value": 1}, "Sanbi", 4).is_empty(), "junk can't be cleaned")
	# A Prime Tainhamu's second slot is a pouch find.
	var pouch := Crafting.parts_for({"fish": "tainhamu", "value": 4, "quality": 3, "size_cm": 30}, "Sanbi", 2)
	var finds: Array = Crafting.clean_rules().pouch.keys()
	_check(pouch.size() == 3 and str(pouch[1].item) == "junk_tainhamu_roe" and finds.has(str(pouch[2].item)), "a Prime Tainhamu: meal, roe and a pouch find (%s)" % str(pouch[-1].item))


func _test_cleaning() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	var bag := Bags.backpack(save.play)
	var none := Crafting.cleanable(bag)
	_check(none.is_empty() and not Crafting.can_clean(save, bag), "no fish, nothing to clean")
	var fish := bag.add_to_hand("magatum", 0, {"fish": "magatum", "value": 100, "quality": 2, "size_cm": 120, "place": "Sanbi"})
	bag.place(fish, bag.first_fit(fish))
	var boot := bag.add_to_hand("junk_old_boot", 0, Junk.catch_data(Junk.entry("junk_old_boot"), 1, "Sanbi"))
	bag.place(boot, bag.first_fit(boot))
	_check(Crafting.cleanable(bag).size() == 1, "the fish can be cleaned, the boot can't")
	var energy := int(save.play.energy)
	var spent := Crafting.start_clean(save, bag, fish)
	_check(not spent.is_empty() and int(save.play.energy) == energy - 1, "cleaning takes an energy bar")
	_check(str(spent.fish.fish) == "magatum" and not bag.pieces.has(fish), "the fish leaves the backpack")
	var made := Crafting.clean(save, bag, spent.fish, true)
	var items := (made.items as Array).map(func(i): return str(i.item))
	_check(bool(made.won) and items[0] == "junk_fish_meal" and items.has("junk_magatum_belly"), "meal and belly in the backpack (%s)" % str(items))
	_check(int(made.value) == 110, "worth 1.1x the fish (%d)" % int(made.value))
	var sets: Dictionary = Achievements.record(save).stats
	_check((sets.get("cleaned", []) as Array).has("magatum") and (sets.get("craft_games", []) as Array).has("clean_the_catch"), "A Cut Above and Busy Hands count the cleaning")
	_check(Crafting.held(bag, "junk_magatum_belly") >= 1 and Junk.is_part("junk_magatum_belly"), "the belly is a part, held")
	_check(Junk.pieces(bag).size() == 1, "parts aren't junk for the cleanup bounty (only the boot)")
	# A failed cleaning loses the fish.
	var f2 := bag.add_to_hand("sabala", 0, {"fish": "sabala", "value": 2, "quality": 0, "size_cm": 30})
	var s2 := Crafting.start_clean(save, bag, f2)
	var lost := Crafting.clean(save, bag, s2.fish, false)
	_check(not bool(lost.won) and (lost.items as Array).is_empty() and Crafting.held(bag, "sabala") == 0, "failed: the fish is lost, nothing made")
	save.play.energy = 0
	var f3 := bag.add_to_hand("karkoi", 0, {"fish": "karkoi", "value": 3, "quality": 0})
	_check(Crafting.start_clean(save, bag, f3).is_empty(), "no energy, no cleaning")


func _test_part_prices() -> void:
	var meal := Junk.catch_data(Junk.entry("junk_fish_meal"), 1, "Sanbi")
	_check(Junk.price(meal, "Gandew") == 3 and Junk.price(meal, "Tolerideme") == 3 and Junk.price(meal, "Freeish") == 1, "Gandew and Tolerideme pay 3x for Fish Meal")
	_check(Junk.is_meal_buyer("Gandew") and not Junk.is_meal_buyer("Sanbi"), "the meal buyers")
	var belly := Junk.catch_data(Junk.entry("junk_magatum_belly"), 20, "Sanbi")
	_check(Junk.price(belly, "Sanbi") == 30 and Junk.price(belly, "Forway") == 20, "Sanbi pays more for the belly")
	_check(Market.buys_piece("Forway", belly), "markets buy parts")


## Fishing gear recipes (issue #750): stand-in materials, and what each
## does on a trip, each smaller than the gear (Deo, Q5).
func _test_gear_recipes_750() -> void:
	# A Cocona shell stands in for the vial.
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	var lantern := Crafting.recipe("hotasol_lantern")
	_add(bag, "junk_hotasol_glow")
	_add(bag, "junk_cocona_shell")
	Crafting.notice(save, bag)
	_check(_ids(Crafting.known(save)).has("hotasol_lantern"), "a glow and a Cocona shell: the lantern shows")
	_check(Crafting.can_make(save, bag, lantern), "and he can make it with the shell instead of the vial")
	Crafting.start(save, bag, lantern)
	_check(Crafting.held(bag, "junk_cocona_shell") == 0 and Crafting.held(bag, "junk_hotasol_glow") == 0, "the shell and the glow went into it")
	_check(CraftPanel.material_name(lantern, "junk_empty_nari_gel_vial").contains("Cocona Shell"), "the card names the stand-in")
	# The lantern: night bites a little sooner, not on top of the Night-Sight Gel.
	var s2: Dictionary = SaveManagerScript.default_data()
	var b2 := Bags.backpack(s2.play)
	_add(b2, "junk_hotasol_lantern")
	_check(Crafting.use_carried(s2, b2, "clear", false).is_empty(), "by day the lantern stays in the backpack")
	_check(Crafting.use_carried(s2, b2, "clear", true) == ["junk_hotasol_lantern"], "at night it's lit")
	_check(is_equal_approx(Crafting.night_wait(s2, true), 0.8) and Crafting.night_wait(s2, false) == 1.0, "night bites at 0.8 of the wait")
	Crafting.effects(s2)["night"] = true
	_check(is_equal_approx(Crafting.night_wait(s2, true), 0.8), "with the gel on too, still 0.8: they don't add up")
	Crafting.trip_over(s2)
	_check(not Crafting.has_lantern(s2), "the lantern goes out when the trip ends")
	# The hook: 3 fights with a head start, below the cheapest reel's.
	var s3: Dictionary = SaveManagerScript.default_data()
	var b3 := Bags.backpack(s3.play)
	_add(b3, "junk_luchuka_tooth_hook")
	_check(Crafting.use_carried(s3, b3, "clear") == ["junk_luchuka_tooth_hook"] and Crafting.hook_left(s3) == 3, "the hook goes on: three fights")
	var start := Crafting.use_hook(s3)
	var cheapest := 1.0
	for r in Gear.reels():
		cheapest = minf(cheapest, float(r.get("head_start", 1.0)))
	_check(start > 0.0 and start < cheapest and float(Crafting.rules().hook.prime) < cheapest, "a head start smaller than the cheapest reel's (%.3f < %.3f)" % [start, cheapest])
	Crafting.use_hook(s3)
	Crafting.use_hook(s3)
	_check(Crafting.use_hook(s3) == 0.0 and Crafting.hook_left(s3) == 0, "after three fights it's worn")
	# The line: one second try a trip.
	var s4: Dictionary = SaveManagerScript.default_data()
	var b4 := Bags.backpack(s4.play)
	_add(b4, "junk_nutaranha_line")
	_add(b4, "junk_nutaranha_line")
	_check(Crafting.use_line(s4, b4) and Crafting.held(b4, "junk_nutaranha_line") == 1, "a fish got away: the line gives it a second try")
	_check(not Crafting.use_line(s4, b4), "only once a trip")
	Crafting.trip_over(s4)
	_check(Crafting.use_line(s4, b4), "next trip, the other line")
	# The Fost Lamp: lit for 30 days after it's made, beasts on every road.
	var s5: Dictionary = SaveManagerScript.default_data()
	s5.play.day = 10
	var b5 := Bags.backpack(s5.play)
	for id in ["junk_loose_fost_stone", "junk_river_glass", "junk_nykuma_mane"]:
		_add(b5, id)
	Crafting.notice(s5, b5)
	var lamp := Crafting.recipe("fost_lamp")
	_check(Crafting.can_make(s5, b5, lamp), "Nykuma mane stands in for the Greenbread core")
	Crafting.start(s5, b5, lamp)
	var made := Crafting.finish(s5, b5, lamp, true, 0.2)
	var piece: Dictionary = b5.fish().filter(func(p): return str(p.item) == "junk_fost_lamp")[0]
	_check(bool(made.won) and int(piece.data.until) == 40, "the lamp lights until day 40")
	_check(Crafting.has_lamp(s5), "carried, it's lit")
	s5.play.day = 40
	_check(not Crafting.has_lamp(s5), "a month on, it's dark")
	_check(RoadEvents.lamp_keeps_off("wozen_pack", "Freeish Forests") and RoadEvents.lamp_keeps_off("crocus", "Sanbi Coast & Swamps") and not RoadEvents.lamp_keeps_off("forway_patrol", "Forway Plains & Roads"), "beasts on any road (#750: \"anywhere\"), never people")
	var trip := Travel.find("Forway", "Freeish")   # Wozen packs and a Bagarisa herd, far from the sea
	var with_lamp := 0
	var without := 0
	for day in range(1, 400):
		for r in RoadEvents.plan(day, trip):
			if r.kind == "encounter" and RoadEvents.lamp_keeps_off(str(r.id), str(RoadEvents.leg_at(trip, int(r.i)).region)):
				without += 1
		for r in RoadEvents.plan(day, trip, 0.0, true):
			if r.kind == "encounter" and RoadEvents.lamp_keeps_off(str(r.id), str(RoadEvents.leg_at(trip, int(r.i)).region)):
				with_lamp += 1
	_check(without > 0 and with_lamp < without, "with a lamp, fewer beasts (%d against %d)" % [with_lamp, without])


## Goods recipes (issue #757): made to sell, never at a loss, and the love
## charm worth twice as much in Deltacross.
func _test_goods_757() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	var bag := Bags.backpack(save.play)
	# Ink cut from a big Bozumola is worth more than ink's usual price.
	var ink := bag.add_to_hand("junk_bozumola_ink", 0, Junk.catch_data(Junk.entry("junk_bozumola_ink"), 120, "Sanbi"))
	bag.place(ink, bag.first_fit(ink))
	_add(bag, "junk_empty_nari_gel_vial")
	Crafting.notice(save, bag)
	var r := Crafting.recipe("black_ink")
	var spent := Crafting.start(save, bag, r)
	_check(int(spent.spent) == 122, "what went into it is counted (%d)" % int(spent.spent))
	var made := Crafting.finish(save, bag, r, true, 0.0, int(spent.spent))
	_check(int(made.value) == roundi(122 * 1.05), "Normal black ink from a 120-pearl ink: worth what went in, plus 5%% (%d)" % int(made.value))
	_check(Crafting.worth_over(100, 3) == 120 and Crafting.worth_over(0, 3) == 0, "Prime: plus 20%%; nothing in, nothing over")
	# Small materials: the item's own range still counts.
	var s2: Dictionary = SaveManagerScript.default_data()
	var b2 := Bags.backpack(s2.play)
	for i in 3:
		_add(b2, "junk_karkoi_scales")
	var buttons := Crafting.recipe("karkoi_scale_buttons")
	var sp2 := Crafting.start(s2, b2, buttons)
	var m2 := Crafting.finish(s2, b2, buttons, true, 0.6, int(sp2.spent))
	_check(int(m2.value) == 14, "Prime buttons from cheap scales: the top of their range (%d)" % int(m2.value))
	# The love charm: twice the worth in Deltacross.
	var charm := Junk.catch_data(Junk.entry("junk_botoruka_love_charm"), 12, "Sanbi")
	_check(Junk.price(charm, "Deltacross") == 24 and Junk.price(charm, "Sanbi") == 12, "a love charm sells for twice as much in Deltacross")
	# The toothbrush's wood is Someone's Picker.
	_check((Crafting.recipe("bagarisa_fur_toothbrush").from as Dictionary).has("junk_someones_picker"), "the toothbrush's handle is somebody's picker")


## Road recipes (issue #753): salt from Sanbi, made snacks, the tea, the
## charm, the Cocona's roll and the bitter Gosutam.
func _test_road_recipes_753() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 10
	var bag := Bags.backpack(save.play)
	var sells := func(place: String, item: String) -> bool: return Junk.shop_at(place).any(func(x): return str(x.item) == item)
	_check(sells.call("Sanbi", "junk_salt") and not sells.call("Forway", "junk_salt"), "salt is sold at Sanbi only")
	_check(bool(Junk.buy(save, bag, "junk_salt", "Sanbi").ok) and int(save.pearls) == 8 and Crafting.held(bag, "junk_salt") == 1, "a bag of salt for 2")
	_check(str(Junk.buy(save, bag, "junk_salt", "Forway").reason) == "shop", "not at Forway")
	save.pearls = 1
	_check(str(Junk.buy(save, bag, "junk_salt", "Sanbi").reason) == "pearls", "not without the balls")
	# Salted Sabala: a fish and the salt.
	var fish := bag.add_to_hand("sabala", 0, {"fish": "sabala", "value": 2, "quality": 0, "size_cm": 30})
	bag.place(fish, bag.first_fit(fish))
	Crafting.notice(save, bag)
	var r := Crafting.recipe("salted_sabala")
	_check(_ids(Crafting.known(save)).has("salted_sabala") and Crafting.can_make(save, bag, r), "a Sabala and salt: he can salt it")
	_check(CraftPanel.material_name(r, "sabala") == "Sabala", "the card names the fish")
	var sp := Crafting.start(save, bag, r)
	var made := Crafting.finish(save, bag, r, true, 0.2, int(sp.spent))
	_check(str(made.item) == "junk_salted_sabala" and Crafting.held(bag, "sabala") == 0, "salted")
	# A made snack is eaten like a dish.
	save.play.energy = 2
	_check(Food.is_snack("junk_salted_sabala") and Food.bites(bag) == 1, "it's a snack in the backpack")
	var ate := Food.eat_carried(save, bag)
	_check(int(ate.bars) == 1 and int(save.play.energy) == 3 and Food.bites(bag) == 0, "eaten: an energy bar back")
	# Only by a fire.
	var beans := Crafting.recipe("roasted_greenbread_beans")
	for i in 3:
		_add(bag, "junk_greenbread_beans")
	Crafting.notice(save, bag)
	_check(not Crafting.can_make(save, bag, beans, "town") and Crafting.can_make(save, bag, beans, "fire"), "beans roast only by a road fire")
	_check(CraftPanel.why_not(save, bag, beans, true, "town") != "", "and the card says why")
	_check(Crafting.made_here(Crafting.recipe("girdol_tea"), "town") and not Crafting.made_here(Crafting.recipe("girdol_tea"), "deck"), "tea by a fire or in a town, not on deck")
	# Girdol Tea: steady hands for the day; a Normal one costs a bar.
	var s2: Dictionary = SaveManagerScript.default_data()
	var b2 := Bags.backpack(s2.play)
	var tea := b2.add_to_hand("junk_girdol_tea", 0, {"fish": "junk_girdol_tea", "junk": true, "value": 4, "quality": 0})
	b2.place(tea, b2.first_fit(tea))
	s2.play.energy = 5
	_check(Crafting.use_carried(s2, b2, "clear").is_empty(), "no craving, no tea")
	s2.play.steen = {"sticks": 0, "without": 5}   # days without Steen: craving
	_check(Steen.shake(s2) > 0, "five days without Steen: shaky hands")
	if Steen.shake(s2) > 0:
		_check(Crafting.use_carried(s2, b2, "clear") == ["junk_girdol_tea:strong"] and int(s2.play.energy) == 4, "craving: a too-strong tea, a bar lost")
		_check(Crafting.steady(s2) and Crafting.shake(s2) == 0, "steady hands for the rest of the day")
		s2.play.day = int(s2.play.day) + 1
		_check(not Crafting.steady(s2), "the next day the craving's back")
	# The Tarukapa Charm.
	var s3: Dictionary = SaveManagerScript.default_data()
	var b3 := Bags.backpack(s3.play)
	_check(not Crafting.use_charm(s3, b3), "no charm, no help")
	_add(b3, "junk_tarukapa_charm")
	_check(Crafting.use_charm(s3, b3) and Crafting.held(b3, "junk_tarukapa_charm") == 0, "a lost swell: the charm gets him through, and it's spent")
	# Crack a Cocona: the same roll for the day and the place.
	var s4: Dictionary = SaveManagerScript.default_data()
	s4.location = "Sanbi"
	var cocona := Crafting.recipe("crack_a_cocona")
	var first := Crafting.made_item(s4, cocona, 2)
	_check(first == Crafting.made_item(s4, cocona, 2) and (Crafting.rules().cocona as Dictionary).has(first), "the Cocona gives %s, the same every time that day there" % first)
	var kinds := {}
	for day in range(1, 60):
		s4.play.day = day
		kinds[Crafting.made_item(s4, cocona, 2)] = true
	_check(kinds.size() >= 2, "other days, other Coconas (%s)" % str(kinds.keys()))
	# Open a Gosutam: Normal is bitter.
	var gosutam := Crafting.recipe("open_a_gosutam")
	_check(Crafting.made_item(s4, gosutam, 0) == "junk_bitter_gosutam" and Crafting.made_item(s4, gosutam, 2) == "junk_gosutam_flesh", "pressed too hard it's bitter, opened well it's flesh")
	_check(Food.is_snack("junk_gosutam_flesh") and not Food.is_snack("junk_bitter_gosutam"), "the flesh is a snack, the bitter one isn't")


func _add(bag: Backpack, item: String) -> void:
	var piece := bag.add_to_hand(item, 0, Junk.catch_data(Junk.entry(item), 2, "Sanbi"))
	bag.place(piece, bag.first_fit(piece))


func _ids(list: Array) -> Array:
	return list.map(func(r): return str(r.id))


## Crafting by a fire is a tile on the night's card (Deovandski, 2026-12-13,
## #783: "One less clicking"): no price under it, and only where a fire is.
func _test_craft_by_fire_tile() -> void:
	var tile := Grill.craft_choice()
	_check(tile.get("craft", false) and tile.get("no_price", false) and tile.icon != null, "the Craft tile: a craft, with no price under it")
	var main_road := RoadNights.options(Travel.find("Sanbi", "Forway"), 0)
	_check(main_road.any(func(o): return Grill.is_fire(str(o.id))), "a main road has a campfire, so the card offers Craft")
	var save := SaveManagerScript.default_data()
	_check(Grill.choices(save).is_empty(), "with nothing to grill, the fire's card is skipped and he sleeps")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
