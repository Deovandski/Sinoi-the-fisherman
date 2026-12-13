extends SceneTree
## The True Sanbi King (issue #690; Deovandski: "True Sanbi King will never
## 'fight' Sinoi. If the user catches 100 Sanbi fish, and filled his journal
## with all species, then let's have a special encounter"): when it's due,
## the scene, the gift, the blessing (Sanbi only, never Dock Sanbi), and that
## a game over keeps it.
##   godot --headless --path game -s res://tests/test_true_king.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_data()
	_test_when()
	_test_where()
	_test_blessing()
	_test_reward_step()
	_test_gift_big()
	await _test_scene()
	_check(SaveManagerScript.VERSION >= 60, "the save knows the True King (version 60)")
	if _failures == 0:
		print("TRUE KING OK")
	quit(1 if _failures > 0 else 0)


func _full_journal(save: Dictionary, sanbi: int) -> void:
	for f in TrueKing.species():
		var n := sanbi if str(f.id) == "sanbi" else 1
		for i in n:
			Journal.record(save.journal, {"fish": str(f.id), "quality": 0, "size_cm": 50.0, "caught_at": "x"})


func _test_data() -> void:
	var c := TrueKing.config()
	_check(int(c.get("sanbi_needed", 0)) == 100, "100 Sanbi (Deovandski)")
	_check((c.sanbi as Array).has("sanbi") and (c.sanbi as Array).has("hash_sanbi") and not (c.sanbi as Array).has("dock_sanbi"), "the Sanbi and its Hash variant count; Dock Sanbi doesn't")
	var novel := 0
	for l in TrueKing.lines():
		_check(["novel", "approved", "scene"].has(str(l.get("source", ""))) and str(l.get("text", "")) != "", "every line says where it comes from")
		_check(TrueKingScene.frame(int(l.get("frame", 0))) != null, "every line has its picture")
		if str(l.source) == "novel":
			novel += 1
	_check(novel >= 2, "the King's own lines from the novel are there")
	_check(TrueKing.species().all(func(f): return not f.has("hash_of")), "species leave out the Hash variants")
	_check(not TrueKing.gift().is_empty(), "the gift is a real fish")


func _test_when() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(not TrueKing.ready(save), "a new game: not yet")
	_full_journal(save, 99)
	_check(not TrueKing.ready(save), "every species but 99 Sanbi: not yet")
	Journal.record(save.journal, {"fish": "hash_sanbi", "quality": 0, "size_cm": 90.0, "caught_at": "x"})
	_check(TrueKing.sanbi_caught(save) == 100 and TrueKing.ready(save), "a Hash Sanbi counts toward the 100")
	var short: Dictionary = SaveManagerScript.default_data()
	for i in 120:
		Journal.record(short.journal, {"fish": "sanbi", "quality": 0, "size_cm": 50.0, "caught_at": "x"})
	_check(not TrueKing.ready(short) and not TrueKing.missing(short).is_empty(), "100 Sanbi but species missing: not yet")
	var docks: Dictionary = SaveManagerScript.default_data()
	_full_journal(docks, 1)
	for i in 150:
		Journal.record(docks.journal, {"fish": "dock_sanbi", "quality": 0, "size_cm": 30.0, "caught_at": "x"})
	_check(not TrueKing.ready(docks), "Dock Sanbi don't count")


func _test_where() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_full_journal(save, 100)
	_check(TrueKing.due(save, {"place": "Sanbi", "kind": "ocean"}), "due on the Sanbi ocean")
	_check(not TrueKing.due(save, {"place": "Sanbi", "kind": "shore"}), "not on Sanbi's shore")
	_check(not TrueKing.due(save, {"place": "Tastyleaf", "kind": "ocean"}), "not on another town's ocean")
	TrueKing.meet(save)
	_check(TrueKing.met(save) and int(save.true_king.met_day) >= 1, "met, with the day")
	_check(not TrueKing.due(save, {"place": "Sanbi", "kind": "ocean"}), "once per game")
	_check(int(Achievements.record(save).stats.get("true_king", 0)) == 1, "the achievement's stat counts it")
	Trip.start_over(save)
	_check(TrueKing.met(save), "a game over keeps the meeting and the blessing")


func _test_blessing() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(TrueKing.blessed(save, "sanbi") == 0, "no blessing before the King")
	save["true_king"] = {"met_day": 5, "met_at": "x"}
	_check(TrueKing.blessed(save, FishCatalog.entry("sanbi")) == 1, "a Sanbi: a quality better")
	_check(TrueKing.blessed(save, FishCatalog.entry("hash_sanbi")) == 1, "a Hash Sanbi too (a variant of the Sanbi)")
	_check(TrueKing.blessed(save, FishCatalog.legend(FishCatalog.entry("sanbi"), 1.6)) == 1, "a legend Sanbi too")
	_check(TrueKing.blessed(save, FishCatalog.entry("dock_sanbi")) == 0, "never a Dock Sanbi (the King despises it)")
	_check(TrueKing.blessed(save, FishCatalog.entry("fihi")) == 0, "no other fish")


func _test_reward_step() -> void:
	var fish := FishCatalog.entry("sanbi")
	var plain := RandomNumberGenerator.new()
	plain.seed = 7
	var lifted := RandomNumberGenerator.new()
	lifted.seed = 7
	var top := (FishCatalog.rewards().get("quality_names", []) as Array).size() - 1
	var ok := true
	for i in 200:
		var a := CatchReward.roll(fish, 0, 0.5, plain)
		var r := FishCatalog.rewards().duplicate()
		r["quality_step"] = 1
		var b := CatchReward.roll(fish, 0, 0.5, lifted, r)
		if int(b.quality) != mini(int(a.quality) + 1, top):
			ok = false
	_check(ok, "the blessing lifts the quality one step, never past Prime")
	var r2 := FishCatalog.rewards().duplicate()
	r2["quality_step"] = 99
	_check(int(CatchReward.roll(fish, 0, 0.0, RandomNumberGenerator.new(), r2).quality) == top, "the gift: the best quality")


## The gift is always a big Sanbi (Deovandski, #690: "Yes!").
func _test_gift_big() -> void:
	var fish := TrueKing.gift()
	var top := float((fish.size_cm as Array)[1])
	var low := float((fish.size_cm as Array)[0])
	var r := FishCatalog.rewards().duplicate()
	r["size_floor"] = float(TrueKing.config().get("gift_size_floor", 0.8))
	var rng := RandomNumberGenerator.new()
	var smallest := top
	for i in 200:
		smallest = minf(smallest, float(CatchReward.roll(fish, 0, 0.5, rng, r).size_cm))
	_check(smallest >= low + (top - low) * 0.79, "the gift is always big (smallest %.1f cm of %.1f to %.1f)" % [smallest, low, top])


func _test_scene() -> void:
	# The autoloads (Sound's players) are ready after the first frames.
	for i in 3:
		await process_frame
	var host := Control.new()
	root.add_child(host)
	var done := [false]
	var scene := TrueKingScene.open(host)
	scene.finished.connect(func(): done[0] = true)
	await process_frame
	for i in TrueKing.lines().size() - 1:
		scene.go_on()
		_check(not done[0], "line %d: the scene goes on" % (i + 2))
	scene.go_on()
	_check(done[0], "the last line ends it")
	var skip := TrueKingScene.open(host)
	var skipped := [0]
	skip.finished.connect(func(): skipped[0] += 1)
	await process_frame
	skip.go_back()
	skip.go_back()
	_check(skipped[0] == 1, "back skips to the end, once")
	host.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
