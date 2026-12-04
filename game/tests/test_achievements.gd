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
	if _failures == 0:
		print("All achievement tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
