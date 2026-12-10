extends SceneTree
## The fight clock (issue #449): a frozen frame moves the game by at most twice
## the phone's normal frame, a phone that's slow all the time isn't slowed, and
## the fight box's section timer stays in real seconds.

var _failures := 0


func _initialize() -> void:
	# The fight box needs a running tree (its _ready builds the box).
	await process_frame
	_test_steady_frames()
	_test_freeze()
	_test_slow_phone()
	_test_fast_phone()
	_test_ceiling()
	_test_one_freeze_doesnt_teach()
	_test_fight_box()
	if _failures == 0:
		print("FIGHT CLOCK OK")
	quit(1 if _failures > 0 else 0)


func _run(clock: FightClock, delta: float, frames: int) -> float:
	var moved := 0.0
	for i in frames:
		moved += clock.step(delta)
	return moved


func _test_steady_frames() -> void:
	var clock := FightClock.new()
	var moved := _run(clock, 1.0 / 60.0, 120)
	_check(is_equal_approx(moved, 2.0), "60 FPS: two seconds move the game two seconds (%.3f)" % moved)


func _test_freeze() -> void:
	var clock := FightClock.new()
	_run(clock, 1.0 / 60.0, 60)
	var moved := clock.step(0.08)
	_check(is_equal_approx(moved, 1.0 / 30.0), "an 80 ms freeze at 60 FPS moves the game 33 ms (%.1f ms)" % (moved * 1000.0))
	_check(is_equal_approx(clock.step(1.0 / 60.0), 1.0 / 60.0), "the next frame is normal again")


func _test_slow_phone() -> void:
	var clock := FightClock.new()
	var moved := _run(clock, 1.0 / 30.0, 90)
	_check(is_equal_approx(moved, 3.0), "30 FPS all the time isn't slowed (%.3f s of 3)" % moved)
	_run(clock, 0.034, 40)   # a 30 FPS phone's frames wobble a little
	_check(is_equal_approx(clock.step(0.036), 0.036), "a slightly long frame on it passes")
	var moved_freeze := clock.step(0.2)
	_check(is_equal_approx(moved_freeze, 2.0 * clock.normal()), "a 200 ms freeze on it moves twice its frame (%.1f ms)" % (moved_freeze * 1000.0))
	_run(clock, 1.0 / 15.0, 40)
	_check(is_equal_approx(clock.step(1.0 / 15.0), 1.0 / 15.0), "a phone that drops to 15 FPS for good isn't slowed once the clock has seen it")


func _test_fast_phone() -> void:
	var clock := FightClock.new()
	_run(clock, 1.0 / 120.0, 60)
	_check(is_equal_approx(clock.cap(), FightClock.FLOOR), "120 Hz: the cap stays at two 60 FPS frames")
	_check(is_equal_approx(clock.step(0.02), 0.02), "a missed frame on a 120 Hz phone passes")


func _test_ceiling() -> void:
	var clock := FightClock.new()
	_run(clock, 0.09, 40)
	_check(is_equal_approx(clock.cap(), FightClock.CEILING), "the cap never rises above %.1f s" % FightClock.CEILING)
	_check(is_equal_approx(clock.step(0.5), FightClock.CEILING), "a half-second stall moves the game 0.1 s")


func _test_one_freeze_doesnt_teach() -> void:
	var clock := FightClock.new()
	_run(clock, 1.0 / 60.0, 60)
	for i in 5:
		clock.step(0.25)
	_check(is_equal_approx(clock.normal(), 1.0 / 60.0), "a few freezes don't change the normal frame")
	_check(is_equal_approx(clock.step(0.25), 1.0 / 30.0), "so the next freeze is still capped")


## The fight box moves its mode by the capped clock and its section timer by
## real seconds.
func _test_fight_box() -> void:
	var stage := FightStage.new()
	stage.size = Vector2(180, 274)
	root.add_child(stage)
	var mode := FightCatalog.create("tap_tempo", stage.pad_side(), {"seed": 1}, 0.5)
	stage.play(mode)
	var real := [0.0]
	stage.ticked.connect(func(delta: float, _j: Vector2) -> void: real[0] += delta)
	for i in 60:
		stage._process(1.0 / 60.0)
	var before := mode.time
	var real_before: float = real[0]
	stage._process(0.25)
	var moved := mode.time - before
	_check(absf(moved - 1.0 / 30.0 * stage.speed()) < 0.001, "a 250 ms freeze moves the mode %.1f ms" % (moved * 1000.0))
	_check(is_equal_approx(real[0] - real_before, 0.25), "and the section timer the full 250 ms")
	stage.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)
	else:
		print("ok   " + what)
