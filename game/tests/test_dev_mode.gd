extends SceneTree
## Dev Mode's lock (issue #731): unlocked for one game, that game earns no
## achievements; its counts go to a scratch copy the quests still read; a new
## game locks it again; the ready-made saves are always in Dev Mode.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_locked()
	_test_no_achievements()
	_test_quests_still_tick()
	_test_new_game_locks()
	_test_ready_made()
	if _failures == 0:
		print("DEV MODE OK")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	return save


func _test_locked() -> void:
	var save := _save()
	_check(not DevMode.on(save), "a new game starts with Dev Mode locked")
	var got := Achievements.count(save, "fish_caught")
	_check(got.has("first_bite") or Achievements.is_unlocked(save, "first_bite"), "a locked game earns achievements as before")


func _test_no_achievements() -> void:
	var save := _save()
	DevMode.unlock(save)
	_check(DevMode.on(save), "the switch unlocks it")
	Achievements.pending.clear()
	var got := Achievements.count(save, "fish_caught", 500)
	got.append_array(Achievements.highest(save, "pearls_held", 999999))
	got.append_array(Achievements.add_to_set(save, "places", "Forway"))
	_check(got.is_empty() and Achievements.pending.is_empty(), "nothing unlocks, and nothing goes to Google Play")
	_check(Achievements.unlocked_count(save) == 0, "no achievement in the record")
	_check(int(Achievements.record(save).stats.get("fish_caught", 0)) == 0, "the real counts don't move")
	_check(int(save.play.dev_stats.get("fish_caught", 0)) == 500, "they go to the scratch copy")


func _test_quests_still_tick() -> void:
	var save := _save()
	DevMode.unlock(save)
	Quests.refresh(save)
	Achievements.count(save, "fish_caught")
	Quests.refresh(save)
	var catch_step: Array = Quests.list(save).filter(func(q): return str(q.kind) == IntroQuests.KIND and str(q.step) == "catch")
	_check(catch_step.size() == 1 and str(catch_step[0].state) == Quests.DONE, "the first-step quests still tick in Dev Mode")


func _test_new_game_locks() -> void:
	var save := _save()
	DevMode.unlock(save)
	Trip.begin_game(save)
	_check(not DevMode.on(save), "a new game locks it again")


func _test_ready_made() -> void:
	for s in DebugSaves.list():
		var save := DebugSaves.build(str(s.id), SaveManagerScript.default_data())
		_check(DevMode.on(save), "the ready-made save '%s' is in Dev Mode" % str(s.id))
