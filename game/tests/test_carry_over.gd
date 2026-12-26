extends SceneTree
## What a new game keeps (issue #726): the Journal (with each fish's first
## day), his XP and level, and the merchants' hearts; everything else starts
## over. Settings' soft reset does the same; the hard reset erases it all.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_start_over()
	_test_first_day()
	_test_first_game()
	_test_resets()
	_test_ready_made()
	if _failures == 0:
		print("CARRY OVER OK")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _played() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	save.play.day = 40
	save.pearls = 900
	save.play.progress = {"xp": 3, "level": 6, "points": 1, "skills": {"energy": 2, "barter": 1, "sense": 1, "danger": 0, "hook": 0}}
	save.play.hearts = {"Forway": {"hearts": 3}}
	save.play.half_cruros = {"points": 10, "met": true}
	save.play.guild = {"week": 36, "done": ["write"], "parcel": "Cruro"}
	save.play.loans.sharks["sanbi"] = {"owed": 500.0, "due_day": 30, "late": 10}
	var entry := {"fish": "sanbi", "pearls": 6, "quality": 1, "size_cm": 40.0, "day": 12, "caught_at": "x", "place": "Sanbi"}
	CatchLog.add(save, entry)
	Journal.record(save.journal, entry)
	save.play.game_over = true
	return save


func _test_start_over() -> void:
	var save := _played()
	Trip.start_over(save)
	_check(int(save.play.progress.level) == 6 and int(save.play.progress.skills.energy) == 2, "he keeps his XP, level and skills")
	_check(int(save.play.hearts.Forway.hearts) == 3, "he keeps the merchants' hearts")
	_check(HalfCruros.friend(save), "he keeps the Half-Cruro guild's hearts")
	_check(HalfCruros.parcel(save) == "" and not HalfCruros.done(save, "write"), "not its parcel or its good turns")
	_check(int(save.journal.sanbi.caught) == 1, "he keeps the Journal")
	_check(CatchLog.total(save) == 0, "the catch log starts over")
	_check(int(save.play.day) == 1 and int(save.pearls) == Trip.start_pearls(), "the day and the purse start over")
	_check(not save.play.loans.sharks.has("sanbi") or float(save.play.loans.sharks.sanbi.get("owed", 0.0)) == 0.0, "the debts start over")
	_check(not bool(save.play.game_over), "the game isn't over any more")


func _test_first_day() -> void:
	var save := _played()
	Trip.start_over(save)
	_check(int(save.journal.sanbi.first_day) == 12, "the Journal keeps the first day without the catch log")
	Journal.record(save.journal, {"fish": "sanbi", "pearls": 6, "quality": 0, "size_cm": 30.0, "day": 3, "caught_at": "y"})
	_check(int(save.journal.sanbi.first_day) == 12 and int(save.journal.sanbi.caught) == 2, "a catch in the new game counts, and the first day stays the first")


func _test_first_game() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	_check(int(save.play.progress.level) == 1 and (save.play.hearts as Dictionary).is_empty(), "a first game starts from level 1 with no hearts")


## Settings › Save (issue #726): the soft reset is an instant game over's
## new game; the hard reset erases everything, the achievements too.
func _test_resets() -> void:
	var sm: Node = SaveManagerScript.new()
	sm.save_path = "user://test_carry_over_save.json"
	sm.data = _played()
	sm.data.play.game_over = false
	Achievements.count(sm.data, "fish_caught")
	sm.soft_reset()
	_check(int(sm.data.play.progress.level) == 6 and int(sm.data.journal.sanbi.caught) == 1 and int(sm.data.play.hearts.Forway.hearts) == 3, "the soft reset keeps the Journal, XP and hearts")
	_check(Achievements.is_unlocked(sm.data, "first_bite"), "and the achievements")
	_check(int(sm.data.play.day) == 1 and not bool(sm.data.play.intro_seen) and CatchLog.total(sm.data) == 0, "a new game from the intro, its catch log empty")
	sm.reset()
	_check(int(sm.data.play.progress.level) == 1 and (sm.data.journal as Dictionary).is_empty() and Achievements.unlocked_count(sm.data) == 0, "the hard reset erases everything")
	for f in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	sm.free()


## A ready-made save from Dev Mode starts over from nothing, a game over's
## Start again or a soft reset alike: nothing it holds reaches a real game
## (Deovandski: "Dev mode games require a full fresh start (Hard reset) once
## one of its saves are loaded").
func _test_ready_made() -> void:
	var sm: Node = SaveManagerScript.new()
	sm.save_path = "user://test_carry_over_ready.json"
	var base := _played()
	base.play.game_over = false
	Achievements.count(base, "fish_caught")
	sm.data = DebugSaves.build("threat", base)
	_check(DevMode.ready_made(sm.data), "a ready-made save is marked as one")
	_check(not DevMode.ready_made(_played()), "a real game isn't")
	sm.data.play.progress.level = 9
	sm.soft_reset()
	_check(int(sm.data.play.progress.level) == 1 and (sm.data.journal as Dictionary).is_empty() and (sm.data.play.hearts as Dictionary).is_empty(), "starting it again keeps no Journal, XP or hearts")
	_check(Achievements.unlocked_count(sm.data) == 0 and not DevMode.ready_made(sm.data) and not DevMode.on(sm.data), "a whole fresh save, as the hard reset gives")
	for f in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	sm.free()
