extends SceneTree
## Watch the float (issue #674): a bite waits for a tap on the float or A, a
## nibble tap counts once, the window runs out into a miss, and the Hooking
## skill turns a nibble tap from scaring the fish into bringing the bite
## sooner, and a missed bite's cost from a bar down to nothing.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_hooking_skill()
	_test_bite()
	_test_miss()
	_test_nibble()
	_test_data()
	if _failures == 0:
		print("BITE WATCH OK")
	quit(1 if _failures > 0 else 0)


func _watch() -> BiteWatch:
	var w := BiteWatch.new()
	w.size = Vector2(180, 180)
	root.add_child(w)
	return w


func _test_hooking_skill() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	_check(Skills.NAMES.has("hook") and Skills.max_level("hook") == 4, "Hooking is a skill, 4 points")
	_check(Skills.nibble_seconds(save) > 0.0, "at 0 points a nibble tap scares the fish (the bite comes later)")
	_check(is_equal_approx(Skills.miss_bars(save), 1.0), "at 0 points a missed bite costs a whole energy bar")
	save.play.progress.skills.hook = 1
	_check(is_zero_approx(Skills.nibble_seconds(save)), "1 point: a nibble tap does nothing")
	save.play.progress.skills.hook = 2
	_check(Skills.nibble_seconds(save) < 0.0, "2 points: the bite comes sooner")
	save.play.progress.skills.hook = 4
	_check(is_zero_approx(Skills.miss_bars(save)), "4 points: a missed bite costs nothing")
	_check(Skills.nibble_seconds(save) < -1.5, "4 points: the bite comes 2 s sooner")


func _test_bite() -> void:
	var w := _watch()
	var got := [-1.0]
	w.hooked.connect(func(s: float) -> void: got[0] = s)
	w.start_wait()
	_check(not w.press(w.float_spot()), "a tap with no nibble and no bite does nothing")
	w.bite(4.0)
	w.tick(0.5)
	_check(not w.press(w.float_spot() + Vector2(w.reach() + 5.0, 0)), "a tap far from the float doesn't hook")
	_check(w.press(w.float_spot() + Vector2(w.reach() - 2.0, 0)), "a tap near the float hooks (a generous reach)")
	_check(is_equal_approx(got[0], 0.5), "hooked, with how long it took")
	_check(not w.is_biting(), "and the bite is over")
	w.free()


func _test_miss() -> void:
	var w := _watch()
	var miss := [false]
	w.missed.connect(func() -> void: miss[0] = true)
	w.bite(4.0)
	for i in 39:
		w.tick(0.1)
	_check(not miss[0] and w.is_biting(), "still biting just before the 4 seconds are up")
	w.tick(0.2)
	_check(miss[0] and not w.is_biting(), "4 seconds with no tap: it slipped away")
	w.free()


func _test_nibble() -> void:
	var w := _watch()
	var nibbles := [0]
	w.nibble_tapped.connect(func() -> void: nibbles[0] += 1)
	w.start_wait()
	var t := 0.0
	while w._dip <= 0.0 and t < 10.0:   # wait for a nibble
		w.tick(0.05)
		t += 0.05
	_check(w._dip > 0.0, "the float dips on a nibble now and then")
	_check(w.press(w.float_spot()), "a tap on a nibble counts")
	_check(not w.press(w.float_spot()), "but only once a nibble")
	_check(nibbles[0] == 1, "one nibble tap")
	w.free()


func _test_data() -> void:
	var r: Dictionary = TimeKeeper.rules().get("bite_watch", {})
	_check(is_equal_approx(float(r.get("window", 0)), 4.0), "4 seconds to hook (Deovandski)")
	_check(is_equal_approx(float(r.get("quick", 0)), 1.0) and is_equal_approx(float(r.get("quick_head_start", 0)), 0.05), "a Quick hook within a second: +5%")
	_check(float(r.get("generous_window", 0)) > float(r.get("window", 0)), "Generous timing gives more time")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
