extends SceneTree
## The sleep tracker (issue #814): rested for a day and a half, then tired,
## exhausted and delirious, with energy going faster and fights harder;
## collapse on the fifth day; the soul leaves one time in four, the same in
## every game; waking costs energy, maybe balls, maybe a fish.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_new_game()
	_test_stages()
	_test_sleep_resets()
	_test_collapse()
	_test_soul_odds()
	_test_wake()
	_test_dies()
	_test_status()
	_test_ready_made()
	if _failures == 0:
		print("AWAKE OK")
	quit(1 if _failures > 0 else 0)


func _save() -> Dictionary:
	return SaveManagerScript.default_data()


## Sets how long he's been up.
func _up(save: Dictionary, days: float) -> void:
	save.play.woke = Awake.now(save) - days * TimeKeeper.DAY


func _test_new_game() -> void:
	var save := _save()
	_check(is_equal_approx(Awake.days(save), 0.0) and Awake.stage(save).id == "rested", "a new game starts rested")
	_check(Awake.drain(save) == 1.0 and Awake.difficulty(save) == 0.0, "rested: no effect")


func _test_stages() -> void:
	var save := _save()
	var ids := []
	for d in [1.4, 1.6, 2.6, 3.6]:
		_up(save, d)
		ids.append(str(Awake.stage(save).id))
	_check(ids == ["rested", "tired", "exhausted", "delirious"], "the stages by days awake: %s" % str(ids))
	_up(save, 1.4)
	var d0 := Awake.drain(save)
	var f0 := Awake.difficulty(save)
	var climbing := true
	for d in [1.6, 2.6, 3.6]:
		_up(save, d)
		climbing = climbing and Awake.drain(save) > d0 and Awake.difficulty(save) > f0
		d0 = Awake.drain(save)
		f0 = Awake.difficulty(save)
	_check(climbing, "the longer he's up, the faster his energy goes and the harder the fights")
	_up(save, 2.6)
	Trip.start(save, "Sanbi", Travel.fishing("Sanbi")[0])
	_check(is_equal_approx(Trip.energy_rate(save), Awake.drain(save)), "a trip's energy goes at the tired rate")
	# The clock moving on a trip (no sleep) makes him more tired.
	_up(save, 1.0)
	TimeKeeper.play(save, TimeKeeper.timehunk_seconds() * 4.0)
	_check(Awake.days(save) > 1.4, "fishing moves the awake clock (%.2f days)" % Awake.days(save))


func _test_sleep_resets() -> void:
	var save := _save()
	_up(save, 3.0)
	Inn.sleep_as(save, Inn.CAMPFIRE, 0)
	_check(Awake.days(save) < 0.01 and Awake.stage(save).id == "rested", "any night's sleep, a campfire too, resets it")
	_up(save, 3.0)
	save.pearls = 100
	TimeKeeper.wait_until(save, "dawn")
	_check(Awake.days(save) > 3.0, "waiting for the dawn isn't sleep")


func _test_collapse() -> void:
	var save := _save()
	_up(save, 4.9)
	_check(not Awake.collapses(save), "not yet at 4.9 days")
	_up(save, 5.0)
	_check(Awake.collapses(save), "on the fifth day he collapses")
	save.play.game_over = true
	_check(not Awake.collapses(save), "not once the game is over")


func _test_soul_odds() -> void:
	var leaves := 0
	for day in 400:
		var save := _save()
		save.play.day = day + 2
		if Awake.soul_leaves(save):
			leaves += 1
	_check(leaves > 70 and leaves < 130, "his soul leaves about 1 in 4 times (%d of 400)" % leaves)
	var a := _save()
	a.play.day = 33
	var b := _save()
	b.play.day = 33
	_check(Awake.soul_leaves(a) == Awake.soul_leaves(b), "the same day gives the same answer in every game")


func _day(dies: bool) -> int:
	for day in range(2, 300):
		var save := _save()
		save.play.day = day
		if Awake.soul_leaves(save) == dies:
			return day
	return -1


func _test_wake() -> void:
	var robbed := 0
	var lost := 0
	var woke := 0
	var takes_right := true
	for day in range(2, 200):
		var save := _save()
		save.play.day = day
		if Awake.soul_leaves(save):
			continue
		save.pearls = 100
		var bag := Bags.backpack(save.play)
		var p := bag.add_to_hand("sabala", 0, {"fish": "sabala"})
		bag.place(p, bag.first_fit(p))
		save.play.backpack = bag.to_dict()
		_up(save, 5.0)
		var r := Awake.collapse(save)
		woke += 1
		if woke == 1:
			_check(not bool(r.dies) and int(save.play.day) == day + 1 and int(save.play.energy) == ceili(Skills.max_energy(save) * 0.25) and Awake.stage(save).id == "rested", "he wakes the next morning, rested but on a quarter of his energy")
		if int(r.robbed) > 0:
			robbed += 1
			takes_right = takes_right and int(save.pearls) == 100 - int(r.robbed) - int(ItanemaCare.config().daily_pearls)   # the night paid Itanema's keep too (#839)
		if str(r.lost) != "":
			lost += 1
	_check(takes_right, "what he was robbed of is gone")
	_check(robbed > woke / 4 and robbed < woke * 3 / 4, "sometimes robbed (%d of %d)" % [robbed, woke])
	_check(lost > woke / 4 and lost < woke * 3 / 4, "sometimes a fish short (%d of %d)" % [lost, woke])


func _test_dies() -> void:
	var save := _save()
	save.play.day = _day(true)
	_up(save, 5.0)
	var r := Awake.collapse(save)
	_check(bool(r.dies) and bool(save.play.game_over) and str(save.play.game_over_why) == "soul", "his soul leaves: game over, the soul's")
	Trip.start_over(save)
	_check(not bool(save.play.get("game_over", false)) and str(save.play.get("game_over_why", "")) == "", "a new game starts over")


func _test_status() -> void:
	var save := _save()
	save.play.steen = {"sticks": 3, "without": 0}
	var s := SinoiStatus.new()
	root.add_child(s)
	s.refresh(save, 180.0)
	_check(not s.visible, "rested and with Steen: no status")
	_up(save, 2.0)
	s.refresh(save, 180.0)
	_check(s.visible and s.tone == "orange", "tired: his status shows, orange")
	_up(save, 4.0)
	s.refresh(save, 180.0)
	_check(s.tone == "red", "delirious: red")
	s.free()


func _test_ready_made() -> void:
	var save := DebugSaves.build("collapse", _save())
	_check(not Awake.collapses(save), "the ready-made save hasn't collapsed yet")
	TimeKeeper.play(save, TimeKeeper.timehunk_seconds())
	_check(Awake.collapses(save), "one timehunk of fishing and he collapses")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)
