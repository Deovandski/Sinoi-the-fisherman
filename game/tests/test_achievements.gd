extends SceneTree
## Achievements (issue #136): the list, the trackers and the unlocks.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	var ids := {}
	for a in Achievements.all():
		_check(not ids.has(a.id), "%s: ids are unique" % a.id)
		ids[a.id] = true
		_check(str(a.get("name", "")) != "" and str(a.get("about", "")) != "", "%s has a name and a line" % a.id)
		_check(Achievements.goal(a) >= 1, "%s has a goal" % a.id)
		_check(a.has("play_games_id") and int(a.get("points", 0)) % 5 == 0, "%s is ready for Google Play (id field, points in fives)" % a.id)
	var points := 0
	for a in Achievements.all():
		points += int(a.points)
	_check(points <= 1000, "Google Play allows 1,000 points a game (%d)" % points)

	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	Achievements.pending.clear()
	_check(Achievements.unlocked_count(save) == 0, "a new game has none")
	var karkoi := FishCatalog.entry("karkoi")
	_check(Achievements.caught(save, karkoi, false) == ["first_bite"], "the first catch unlocks First Bite")
	_check(Achievements.pending == ["first_bite"], "and queues it for the toast")
	var full := Achievements.entry("full_net")
	_check(Achievements.progress(save, full) == 1 and Achievements.incremental(full), "Full Net counts up, 1 of 50")
	var night := Achievements.caught(save, FishCatalog.entry("hash_sanbi"), true)
	_check(night.has("night_shift") and night.has("hash_hunter"), "a Hash fish at night unlocks Night Shift and Hash Hunter")
	_check(not Achievements.is_unlocked(save, "namesake"), "a Hash Sanbi isn't a Sanbi")
	_check(Achievements.caught(save, FishCatalog.entry("sanbi"), false).has("namesake"), "a Sanbi unlocks Namesake")
	_check(Achievements.goal(Achievements.entry("every_fin")) == FishCatalog.entries().size(), "Every Fin wants every kind of fish")
	# The purse, from a sale.
	save.pearls = 60
	_check(Achievements.purse(save).has("amethyst_purse"), "holding 60 pearls unlocks Amethyst Purse")
	# Travel counts places and circles; Sanbi counts from the start.
	save.pearls = 500
	Travel.go(save, "Forway")
	_check(Achievements.progress(save, Achievements.entry("wanderer")) == 2, "Sanbi and Forway: 2 places")
	_check(int(Achievements.record(save).stats.circles) == 6, "6 circles travelled")
	_check(Achievements.goal(Achievements.entry("every_port")) == Travel.places().filter(func(p): return Travel.off_limits_why(str(p.id)) == "").size() and Achievements.goal(Achievements.entry("every_port")) < Travel.places().size() - 1, "Every Port leaves out the places he won't go (Hifuna, the cold north, the hot desert)")
	# Sleeping: days, the inn, outside.
	Inn.stay(save, Inn.ROUGH)
	_check(Achievements.is_unlocked(save, "under_the_stars"), "sleeping outside unlocks Under the Stars")
	# A level.
	Skills.add_xp(save, 200)
	_check(Achievements.is_unlocked(save, "seasoned"), "reaching level 5 unlocks Seasoned (level %d)" % int(Skills.progress(save).level))
	# A game over keeps them.
	var before := Achievements.unlocked_count(save)
	Trip.start_over(save)
	_check(Achievements.unlocked_count(save) == before, "starting over keeps the achievements")
	# An older save without the record gets one.
	var old := {"pearls": 0}
	_check(Achievements.record(old).has("stats") and Achievements.count(old, "fish_caught").has("first_bite"), "an older save starts its record")
	_more_achievements()
	_medals()
	if _failures == 0:
		print("All achievement tests passed.")
	quit(1 if _failures > 0 else 0)


## Issue #513: 43 more, five tiers of points, and the stats behind them.
func _more_achievements() -> void:
	_check(Achievements.all().size() == 76, "76 achievements (Champion, #725, in Fishing; Say Sanbi!, #727, in Collection; Chewy Skin the last, #690) (%d)" % Achievements.all().size())
	for a in Achievements.all():
		_check(int(a.points) in [5, 10, 15, 25, 40], "%s is on a tier (%d)" % [a.id, int(a.points)])
	# Every stat is one the game counts somewhere.
	var code := ""
	for dir in ["res://scripts", "res://scripts/map", "res://scripts/fight", "res://scripts/backpack", "res://scripts/achievements", "res://scripts/autoload"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				code += FileAccess.get_file_as_string(dir + "/" + f)
	for a in Achievements.all():
		var stat := str(a.stat)
		_check(code.contains('"%s"' % stat), "%s: the game counts '%s'" % [a.id, stat])
	# The goals of "all".
	_check(Achievements.goal(Achievements.entry("all_weathers")) == Weather.kinds().size() and Achievements.goal(Achievements.entry("four_seasons")) == 4, "every weather, every season")
	_check(Achievements.goal(Achievements.entry("every_game")) == FightCatalog.entries().size(), "every fish game")
	_check(Achievements.goal(Achievements.entry("every_recipe")) == Crafting.recipes().size() and Achievements.goal(Achievements.entry("fully_rigged")) == 3, "every recipe; rod, reel and net")
	_check(Achievements.goal(Achievements.entry("every_cut")) == 23 and Achievements.goal(Achievements.entry("every_craft_game")) == Crafting.games().size(), "every kind of fish with parts or roe (23, #938); every craft game")
	_check(Achievements.goal(Achievements.entry("every_escape")) == (LandGames.data().games as Array).size() and Achievements.goal(Achievements.entry("every_escape")) < LandGames.entries().size(), "every land game, not the craft games")
	var treasures := Junk.items().filter(func(j): return str(j.get("kind", "")) == "treasure").size()
	_check(treasures > 0 and Achievements.goal(Achievements.entry("every_treasure")) == treasures, "every treasure (%d)" % treasures)

	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	# A Prime, shiny legend in a storm, in winter, landed by one fish game.
	var got := Achievements.landed(save, {"quality": 3, "shiny": true, "legend": true, "weather": "storm", "season": "winter", "mode": "reel_spin"})
	for id in ["prime_catch", "shiny_scales", "legend_landed", "storm_rider"]:
		_check(got.has(id), "%s unlocks" % id)
	_check(not got.has("snow_on_the_line") and not got.has("prime_time"), "but not the snow, nor 25 Prime")
	_check(Achievements.landed(save, {"quality": 1, "weather": "snow", "season": "winter", "mode": "reel_spin"}).has("snow_on_the_line"), "a fish in the snow")
	_check(Achievements.progress(save, Achievements.entry("four_seasons")) == 1 and Achievements.progress(save, Achievements.entry("every_game")) == 1, "one season, one fish game so far")
	# Junk and treasure.
	_check(Achievements.junk_landed(save, "junk_old_boot").has("not_a_fish") and not Achievements.is_unlocked(save, "lucky_line"), "junk, not a treasure")
	_check(Achievements.junk_landed(save, "junk_gold_ring").has("lucky_line"), "a treasure")
	# Gear.
	save.pearls = 100000
	var bag := Bags.backpack(save.play)
	for p in bag.pieces.duplicate():
		bag.remove(p)
	save.play.backpack = bag.to_dict()
	_check(Gear.buy(save, "camp_fost_pavilion") == "" and Achievements.is_unlocked(save, "a_good_tent"), "buying the Fost Pavilion")
	for id in ["rod_light_sapphire", "reel_sapphire"]:
		Gear.buy(save, id)
	_check(not Achievements.is_unlocked(save, "fully_rigged"), "a rod and reel aren't the whole rig")
	Gear.buy(save, "net_sapphire")
	_check(Achievements.is_unlocked(save, "fully_rigged"), "with the net they are")
	var legend_rod := ""
	for g in Gear.rods():
		if bool(g.get("legend", false)):
			legend_rod = str(g.id)
	Gear.buy(save, legend_rod)
	_check(Achievements.is_unlocked(save, "top_rod"), "the rod that lands legends (%s)" % legend_rod)
	_bought_at_the_counter()
	# Crafting.
	var cb := Bags.backpack(save.play)
	var piece := cb.add_to_hand("junk_half_eaten_fish", 0, Junk.catch_data(Junk.entry("junk_half_eaten_fish"), 1, "Sanbi"))
	cb.place(piece, cb.first_fit(piece))
	save.play.energy = 5
	var r := Crafting.recipe("cut_bait")
	Crafting.start(save, cb, r)
	Crafting.finish(save, cb, r, true, 1.0)
	_check(Achievements.is_unlocked(save, "handmade") and Achievements.is_unlocked(save, "prime_work"), "a Prime craft")
	# Skills and the bank.
	Achievements.highest(save, "sense_points", 5)
	_check(Achievements.is_unlocked(save, "sharp_senses"), "5 points of Fish sense")
	save.pearls = 50
	Bank.deposit(save, 10)
	_check(Achievements.is_unlocked(save, "savings"), "balls stored with Forway")
	# Travel by sea.
	var by_sea := ""
	for r2 in Travel.routes():
		if Travel.is_water(str(r2.from), str(r2.to)):
			by_sea = str(r2.to) if str(r2.from) == "Sanbi" else ""
			if by_sea != "":
				break
	if by_sea != "":
		save.pearls = 100000
		save.location = "Sanbi"
		Travel.go(save, by_sea)
		_check(Achievements.is_unlocked(save, "sea_legs"), "a trip by sea (%s)" % by_sea)
	# The hidden one.
	var made := Achievements.entry("made_it")
	_check(bool(made.get("hidden", false)) and not Achievements.is_unlocked(save, "made_it"), "Made It is hidden, and not yet")
	GoodEnding.mark(save)
	_check(Achievements.is_unlocked(save, "made_it"), "the good ending unlocks it")


## Every achievement's medal (issue #517): a picture in the middle, the
## points tier on the rim, grey until earned, a ? while hidden.
func _medals() -> void:
	for a in Achievements.all():
		var id := str(a.id)
		_check(AchievementMedals.glyph(str(a.get("icon", ""))) != null, "%s has a picture for its medal (%s)" % [id, a.get("icon", "")])
		var img := AchievementMedals.image(a)
		_check(img.get_size() == Vector2i(32, 32), "%s's medal is 32 x 32" % id)
		var rim: Color = AchievementMedals.tier(int(a.points))[0]
		_check(img.get_pixel(8, 4).is_equal_approx(rim) or img.get_pixel(6, 6).is_equal_approx(rim) or _has(img, rim), "%s's rim is its tier's colour" % id)
		_check(img.get_pixel(0, 0).a == 0.0 and img.get_pixel(31, 31).a == 0.0, "%s's corners are clear (the stores cut a circle)" % id)
		var grey := AchievementMedals.image(a, "locked")
		var all_grey := true
		for y in 32:
			for x in 32:
				var p := grey.get_pixel(x, y)
				if p.a > 0.0 and not (is_equal_approx(p.r, p.g) and is_equal_approx(p.g, p.b)):
					all_grey = false
		_check(all_grey, "%s is grey until it's earned" % id)
	var made_it := Achievements.entry("made_it")
	_check(AchievementMedals.image(made_it, "hidden").get_data() != AchievementMedals.image(made_it, "locked").get_data(), "a hidden one shows a ? instead of its picture")
	_check(AchievementMedals.tier(40) != AchievementMedals.tier(25) and AchievementMedals.TIERS.size() == 5, "five rims, one per points tier")
	_check(AchievementMedals.texture(made_it) == AchievementMedals.texture(made_it), "a medal is drawn once")
	_check(AchievementMedals.art_path("made_it") == "res://assets/placeholder/achievements/ach_made_it_32.png", "the illustrator's medal goes in achievements/ach_<id>_32.png")
	_check(AchievementMedals.glyph("nothing:here") == null and AchievementMedals.glyph("") == null, "an unknown picture is no picture")


func _has(img: Image, colour: Color) -> bool:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).is_equal_approx(colour):
				return true
	return false


## The market's counter is where the game buys gear, so its achievements count
## there too, not only in Gear.buy().
func _bought_at_the_counter() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 1000000
	save.play.day = 5
	save.play.bag = str(Bags.all().back().id)
	var bag := Bags.backpack(save.play)
	for p in bag.pieces.duplicate():
		bag.remove(p)
	save.play.backpack = bag.to_dict()
	for item in ["camp_fost_pavilion", "rod_light_sapphire", "reel_sapphire", "net_sapphire"]:
		var counter := MarketCounter.new(save, "Sanbi")
		var tab := MarketCounter.tab_of(item)
		var stall: Backpack = counter.stalls[tab]
		var piece: Dictionary = {}
		for p in stall.pieces:
			if str(p.item) == item:
				piece = p
		if piece.is_empty():   # not on today's stall: laid out for the test
			piece = stall.add_to_hand(item)
			piece["for_sale"] = true
		var why := counter.move_down(piece, tab)
		_check(why == "" and not counter.deal().is_empty(), "%s bought at the counter (%s)" % [item, why])
	_check(Achievements.is_unlocked(save, "a_good_tent"), "A Good Tent unlocks at the market")
	_check(Achievements.is_unlocked(save, "fully_rigged"), "Fully Rigged unlocks at the market")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
