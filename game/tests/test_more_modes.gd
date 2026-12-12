extends SceneTree
## Tests for the modes from chapter 11 (issue #168): each one played by its
## own autoplay (a good player) must fill the meter, and left alone (or
## played badly) must not. Run:
##   godot --headless --path game -s res://tests/test_more_modes.gd

const SIDE := 120.0
const DT := 1.0 / 60.0
## The chapter 11 modes; each needs an autoplay.
const MODES := ["leap_hold", "river_run", "current_crossing", "deep_drop", "coral_spiral", "reef_slide", "line_guard", "wave_ride", "cast_length", "slingshot_cast", "harpoon_swing", "spinning_snag", "scale_colours", "shadow_taps", "depth_lane", "net_sweep", "weed_cut", "ice_jig", "knot_tying", "crab_thieves"]

var _failures := 0


func _init() -> void:
	for id in MODES:
		_check(not FightCatalog.entry(id).is_empty(), "%s is in fight_modes.json" % id)
		_check(FightCatalog.create(id, SIDE).has_autoplay(), "%s can play itself (Demo)" % id)
		for d in [0.0, 0.5, 1.0]:
			var good := _play(id, d, true, 40.0)
			var idle := _play(id, d, false, 40.0)
			_check(good > 0.3, "%s at %d: a good player fills the meter (%.2f)" % [id, int(d * 10), good])
			_check(idle < good - 0.3, "%s at %d: doing nothing does worse (%.2f vs %.2f)" % [id, int(d * 10), idle, good])
	_test_swipe()
	_test_river_run()
	_test_leap_run()
	_test_depth_slider()
	_test_ice_jig_rhythm()
	if _failures == 0:
		print("All chapter 11 mode tests passed.")
	quit(1 if _failures > 0 else 0)


## Plays `seconds` of mode `id`: with its autoplay, or with no input at all.
func _play(id: String, difficulty: float, good: bool, seconds: float) -> float:
	var mode := FightCatalog.create(id, SIDE, {"seed": 11}, difficulty)
	var total := 0.0
	var fingers := {}
	while mode.time < seconds:
		if good:
			var input: Dictionary = mode.autoplay(DT)
			for t in input.get("touches", []):
				if t[2]:
					fingers[t[0]] = t[1]
				else:
					fingers.erase(t[0])
				total += mode.touch(t[0], t[1], t[2])
			if input.has("fingers"):
				fingers = input.fingers.duplicate()
		total += mode.step(DT, fingers)
	return total


func _test_swipe() -> void:
	var s := Swipe.new()
	s.touch(0, Vector2(50, 50), true)
	var got: Array[Vector2i] = []
	got.append_array(s.step(0.0, {0: Vector2(50, 50)}))
	got.append_array(s.step(0.05, {0: Vector2(56, 51)}))
	got.append_array(s.step(0.1, {0: Vector2(66, 52)}))
	_check(got == [Vector2i.RIGHT], "swipe: a quick move right is one swipe right, mid-move")
	got.append_array(s.step(0.15, {0: Vector2(90, 52)}))
	_check(got.size() == 1, "swipe: one swipe per touch")
	s.touch(0, Vector2(90, 52), false)
	s.touch(1, Vector2(50, 50), true)
	s.step(0.2, {1: Vector2(50, 50)})
	s.touch(1, Vector2(51, 51), false)
	_check(s.taps.size() == 1, "swipe: a touch that doesn't move is a tap")
	s.taps.clear()
	s.touch(2, Vector2(50, 50), true)
	s.step(0.3, {2: Vector2(50, 50)})
	s.touch(2, Vector2(50, 41), false)
	_check(s.step(0.32, {}) == [Vector2i.UP], "swipe: a short flick up counts on release")


func _test_river_run() -> void:
	var m := FightCatalog.create("river_run", SIDE, {"seed": 2}, 0.0)
	_check(m.lanes() == 3, "river run: three lanes when easy")
	_check(FightCatalog.create("river_run", SIDE, {"seed": 2}, 1.0).lanes() == 3, "river run: three lanes when hard too (Deovandski, #584: \"make it only 3 lanes instead of 4\")")
	var start: int = m.lane
	m.touch(0, Vector2(60, 60), true)
	m.step(DT, {0: Vector2(60, 60)})
	m.step(DT, {0: Vector2(75, 60)})
	_check(m.lane == start + 1, "river run: a swipe right moves one lane right")
	m.touch(0, Vector2(75, 60), false)
	m.touch(0, Vector2(60, 60), true)
	m.step(DT, {0: Vector2(60, 60)})
	m.step(DT, {0: Vector2(60, 45)})
	_check(m._air > 0.0, "river run: a swipe up lifts the line over logs")


func _test_leap_run() -> void:
	var hold := FightCatalog.create("leap_hold", SIDE, {"seed": 2}, 0.5)
	var y0: float = hold.fish_y
	for f in 20:
		hold.step(DT, {0: Vector2(60, 60)})
	_check(hold.fish_y < y0, "leap run (hold): holding swims up")
	var sink := FightCatalog.create("leap_hold", SIDE, {"seed": 2}, 0.5)
	for f in 20:
		sink.step(DT, {})
	_check(sink.fish_y > y0, "leap run (hold): letting go sinks")
	_check(FightCatalog.create("leap_hold", SIDE, {}, 0.0).width() > FightCatalog.create("leap_hold", SIDE, {}, 1.0).width(), "leap run (hold): the wave narrows with difficulty")
	_check(FightCatalog.gap("leap_hold") == 0.0, "leap run (hold): no finger gap (Deo's playtest, #177)")
	_check(FightCatalog.entry("leap_run").is_empty() and FightCatalog.entry("twin_lures").is_empty(), "Leap Run (tap) and Twin Lures are gone (#177)")


## Issue #388: Depth Lane steers only from the slider on the left.
func _test_depth_slider() -> void:
	var mode := FightCatalog.create("depth_lane", 120.0, {"seed": 1}, 0.5)
	var start: float = mode.lure_y
	var x: float = mode.slider().get_center().x
	for f in 60:
		mode.step(1.0 / 60.0, {0: Vector2(100.0, 110.0)})
	_check(is_equal_approx(mode.lure_y, start), "depth lane: a finger off the slider doesn't steer")
	for f in 60:
		mode.step(1.0 / 60.0, {0: Vector2(x, 110.0)})
	_check(mode.lure_y > start + 20.0, "depth lane: sliding on the strip moves the lure (%.0f -> %.0f)" % [start, mode.lure_y])


## Issue #389: a steady jig draws the fish in faster than a ragged one, and
## the flick has 0.4 s more.
func _test_ice_jig_rhythm() -> void:
	var gains := {}
	for kind in ["steady", "ragged"]:
		var mode := FightCatalog.create("ice_jig", 120.0, {"seed": 1, "fade": 0.0, "jig_max": 9999.0}, 0.5)
		var y := 60.0
		var dir := 1.0
		var left := 0.0
		var stroke := 0
		for f in 180:
			if left <= 0.0:
				dir = -dir
				stroke += 1
				left = 0.25 if kind == "steady" else (0.1 if stroke % 2 == 0 else 0.45)
			left -= 1.0 / 60.0
			y += dir * 1.5
			mode.step(1.0 / 60.0, {0: Vector2(80.0, y)})
			if mode.phase != 0:
				break
		gains[kind] = mode.interest if mode.phase == 0 else 1.0
	_check(gains.steady > gains.ragged + 0.1, "ice jig: a steady rhythm draws the fish in faster (%.2f vs %.2f)" % [gains.steady, gains.ragged])
	var easy := FightCatalog.create("ice_jig", 120.0, {"seed": 1}, 0.0)
	_check(is_equal_approx(easy.num("window", 0.0), 1.0), "ice jig: the flick's window is 0.4 s longer (1 s when easy)")


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", label)
