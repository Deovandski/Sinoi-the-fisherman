extends SceneTree
## First catch guidance (issue #724): the Go fishing button flashes in Sanbi
## until the first trip, the three suggestions come after the first fish,
## once, and then no more guidance.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_new_game()
	_test_first_trip()
	_test_first_fish()
	_test_ready_made()
	_test_market_glow()
	if _failures == 0:
		print("FIRST CATCH OK")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)


func _save() -> Dictionary:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	return save


func _test_new_game() -> void:
	var save := _save()
	_check(FirstCatch.stage(save) == FirstCatch.NEW, "a new game hasn't fished yet")
	_check(FirstCatch.flash(save), "the button flashes in Sanbi")
	save.location = "Tastyleaf"
	_check(not FirstCatch.flash(save), "only in Sanbi")
	_check(not FirstCatch.due(save), "no suggestions before a trip")


func _test_first_trip() -> void:
	var save := _save()
	var fishing: Dictionary = Travel.fishing("Sanbi")[0]
	var result := Trip.start(save, "Sanbi", fishing)
	_check(bool(result.ok), "the first trip starts")
	_check(FirstCatch.stage(save) == FirstCatch.FISHING and not FirstCatch.flash(save), "the button stops flashing once he's gone fishing")
	_check(not FirstCatch.due(save), "no suggestions before a fish")


func _test_first_fish() -> void:
	var save := _save()
	FirstCatch.started(save)
	CatchLog.add(save, {"fish": "sanbi", "pearls": 6, "quality": 0, "size_cm": 40.0, "day": 1, "place": "Sanbi"})
	_check(FirstCatch.due(save), "the suggestions after the first fish")
	FirstCatch.done(save)
	_check(not FirstCatch.due(save) and not FirstCatch.flash(save), "then no more guidance")
	FirstCatch.started(save)
	_check(FirstCatch.stage(save) == FirstCatch.DONE, "a later trip doesn't bring it back")


## One nudge at a time on the place card (issue #885): the Market button
## glows for "Sell a fish" only once Go fishing doesn't.
func _test_market_glow() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	Trip.begin_game(save)
	save.location = ItanemaCare.HOME
	_check(FirstCatch.flash(save), "a new game in Sanbi: Go fishing glows")
	_check(not FirstCatch.market_glows(save, ItanemaCare.HOME), "so Sanbi's Market button doesn't")
	FirstCatch.started(save)
	_check(not FirstCatch.flash(save) and FirstCatch.market_glows(save, ItanemaCare.HOME), "after the first trip: Market glows until the first sale")
	Achievements.count(save, "fish_sold")
	_check(not FirstCatch.market_glows(save, ItanemaCare.HOME), "sold one: no more glow")


func _test_ready_made() -> void:
	var save := DebugSaves.build("threat", SaveManagerScript.default_data())
	_check(FirstCatch.stage(save) == FirstCatch.DONE, "Dev Mode's ready-made saves skip it")
