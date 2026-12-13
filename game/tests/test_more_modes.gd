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
	_test_river_run_592()
	_test_river_run_lcd_642()
	_test_crossing_arrows()
	_test_steer_on_shoulders()
	_test_wave_ride_buttons()
	_test_reef_stuck()
	_test_reef_650()
	_test_slingshot_iso()
	_test_shadow_buttons_trash()
	_test_depth_gaps()
	_test_pad_tweaks_600()
	_test_leap_run()
	_test_depth_slider()
	_test_ice_jig_rhythm()
	_test_harpoon_614()
	_test_line_guard_684()
	_test_depth_hold_614()
	_test_snag_colours_618()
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


## Issue #592: no more branches to duck; L1/R1 change lane and A jumps; the
## LCD's steps are smaller on an easy fish.
func _test_river_run_592() -> void:
	var m := FightCatalog.create("river_run", SIDE, {"seed": 3}, 1.0)
	for f in 1200:
		m.step(DT, {})
	var kinds := {}
	for o in m.obstacles:
		kinds[o.kind] = true
	_check(not kinds.has("branch"), "river run: no branches to duck under (kinds %s)" % [kinds.keys()])
	var r := FightCatalog.create("river_run", SIDE, {"seed": 3}, 0.5)
	var start: int = r.lane
	r.pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	r.step(DT, {})
	_check(r.lane == start + 1, "river run: R1 moves a lane right")
	r.pad_button(JOY_BUTTON_LEFT_SHOULDER, true)
	r.step(DT, {})
	_check(r.lane == start, "river run: L1 moves a lane left")
	r.pad_button(JOY_BUTTON_A, true)
	r.step(DT, {})
	_check(r._air > 0.0, "river run: A jumps")
	r.pad_axis(Vector2(-1, 0))
	r.step(DT, {})
	r.pad_axis(Vector2(-1, 0))
	r.step(DT, {})
	_check(r.lane == start - 1, "river run: the stick flicked left moves one lane, held or not")
	var m0: float = r.num("step", 0.0)
	_check(FightCatalog.create("river_run", SIDE, {}, 0.0)._step_v() < FightCatalog.create("river_run", SIDE, {}, 1.0)._step_v() and m0 < 1.6, "river run: the LCD steps are smaller on an easy fish, all smaller than the old 1.6")


## Issue #642: in the LCD look, a piece that has gone past the fish
## disappears instead of staying on the fish's slot.
func _test_river_run_lcd_642() -> void:
	var m := FightCatalog.create("river_run", SIDE, {"seed": 4}, 0.0)
	var step: float = m._step_v()
	_check(m._slot(m.PV) == m.PV, "river run LCD: a piece at the fish lights the fish's slot")
	_check(m._slot(m.PV + step * 0.5) == m.PV, "river run LCD: and for one step past it")
	_check(m._slot(m.PV + step) == -INF and m._slot(m.PV + 2.0) == -INF, "river run LCD: then it's gone, not stuck beside the fish")
	_check(m._slot(m.PV - step * 0.5) < m.PV, "river run LCD: one still coming sits in a slot before the fish")


## Issue #592: Current Crossing plays on Wake Trail's arrows; the CPU moves
## at half its old pace.
func _test_crossing_arrows() -> void:
	var m := FightCatalog.create("current_crossing", SIDE, {"seed": 2}, 0.0)
	var band := FightCatalog.box_gap()
	_check(m.dpad(), "current crossing: played on arrows")
	m.step(DT, {0: Vector2(SIDE / 2.0, SIDE / 2.0)})
	_check(m.row == 0, "current crossing: a touch in the box does nothing")
	m.step(DT, {0: m.dpad_spot(Vector2.UP, band)})
	_check(m.row == 1, "current crossing: the up arrow hops forward")
	m.step(DT, {0: m.dpad_spot(Vector2.UP, band)})
	_check(m.row == 1, "current crossing: one hop a press, not one a frame")
	m.step(DT, {})
	m.step(DT, {0: m.dpad_spot(Vector2.DOWN, band)})
	_check(m.row == 0, "current crossing: the down arrow hops back")
	var c: int = m.col
	m.step(DT, {})
	m.step(DT, {0: m.dpad_spot(Vector2.LEFT, band)})
	_check(m.col == c - 1, "current crossing: the left arrow sidesteps")
	# The CPU: presses in 3 s.
	var bot := FightCatalog.create("current_crossing", SIDE, {"seed": 2}, 0.0)
	var presses := 0
	var was := false
	for f in int(3.0 / DT):
		var a: Dictionary = bot.autoplay(DT)
		var down: bool = not (a.get("fingers", {}) as Dictionary).is_empty()
		if down and not was:
			presses += 1
		was = down
		bot.step(DT, a.get("fingers", {}))
	_check(presses <= int(3.0 / 0.15) + 1, "current crossing: the CPU moves at most every 0.15 s (%d presses in 3 s)" % presses)


## Issue #592: Deep Drop and Coral Spiral steer on L1/R1 and the stick.
func _test_steer_on_shoulders() -> void:
	var d := FightCatalog.create("deep_drop", SIDE, {"seed": 2}, 0.5)
	d.step(DT, {})
	var x0: float = d.lure_x
	d.pad_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	for f in 30:
		d.step(DT, {})
	_check(d.lure_x > x0 + 5.0, "deep drop: R1 moves the slider right (%.0f -> %.0f)" % [x0, d.lure_x])
	d.pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	var x1: float = d.lure_x
	d.pad_axis(Vector2(-1, 0))
	for f in 30:
		d.step(DT, {})
	_check(d.lure_x < x1 - 5.0, "deep drop: the stick left moves it left")
	var c := FightCatalog.create("coral_spiral", SIDE, {"seed": 2}, 0.5)
	c.step(DT, {})
	var o0: float = c.offset
	c.pad_button(JOY_BUTTON_LEFT_SHOULDER, true)
	for f in 10:
		c.step(DT, {})
	_check(absf(c.offset - o0) > 3.0, "coral spiral: L1 turns the rings")
	c.pad_button(JOY_BUTTON_LEFT_SHOULDER, false)
	var o1: float = c.offset
	c.pad_axis(Vector2(1, 0))
	for f in 10:
		c.step(DT, {})
	_check(absf(c.offset - o1) > 3.0, "coral spiral: the left stick turns them too")


## Issue #592: Wave Ride's accelerator on L1, its dive on A.
func _test_wave_ride_buttons() -> void:
	var w := FightCatalog.create("wave_ride", SIDE, {"seed": 2}, 0.5)
	w.pad_button(JOY_BUTTON_LEFT_SHOULDER, true)
	w.step(DT, {})
	_check(w.control == w.ACCEL, "wave ride: L1 is the accelerator")
	w.pad_button(JOY_BUTTON_LEFT_SHOULDER, false)
	w.pad_button(JOY_BUTTON_A, true)
	w.step(DT, {})
	_check(w.control == w.DIVE, "wave ride: A is the dive")
	w.pad_button(JOY_BUTTON_A, false)
	w.step(DT, {})
	_check(w.control == w.NONE, "wave ride: let go and it's neither")


## Issue #650: Deo's two screenshots are really boxed in; the cue goes when
## the new reef starts; a reef pays more, and more again under 3 seconds.
func _reef_from(rows: Array, fish: Vector2i, exit: Vector2i) -> FightMode:
	var m := FightCatalog.create("reef_slide", SIDE, {"seed": 5}, 0.0)
	m.step(DT, {})
	m.walls = []
	for r in rows:
		var row := []
		for ch in str(r):
			row.append(ch == "#")
		m.walls.append(row)
	m.fish = fish
	m._pos = Vector2(fish)
	m.exit_cell = exit
	m.pearls.clear()
	return m


func _test_reef_650() -> void:
	# The first screenshot: the fish beside the hook, coral between them.
	var a := _reef_from([".. ....", "#......", "#..#...", "#..##..", "#..#...", "#.....#", "#.#...."].map(func(r): return str(r).replace(" ", "#")), Vector2i(1, 0), Vector2i(4, 0))
	_check(a.boxed_in(), "reef slide #650: the first screenshot is boxed in")
	# The second: the fish in the bottom right corner.
	var b := _reef_from([".....##", "...#...", ".#...#.", "..#..#.", "....#.#", "#...#..", "......."], Vector2i(6, 6), Vector2i(4, 0))
	_check(b.boxed_in(), "reef slide #650: the second screenshot is boxed in")
	# Stuck, then the cue goes with the red reef.
	b.cue = ""
	b._stuck()
	_check(b.cue != "", "reef slide #650: Stuck says why")
	for f in 90:
		b.step(DT, {})
	_check(b.stuck_left == 0.0 and b.cue == "", "reef slide #650: the new reef starts with no cue (%s)" % b.cue)
	# A straight slide up to the hook: quick, so the bonus.
	var open := [".......", ".......", ".......", ".......", ".......", ".......", "......."]
	var q := _reef_from(open, Vector2i(3, 6), Vector2i(3, 0))
	q.take_judgement()
	var fast := 0.0
	q.touch(0, Vector2(60, 100), true)
	q.step(DT, {0: Vector2(60, 100)})
	fast += q.step(DT, {0: Vector2(60, 70)})
	q.touch(0, Vector2(60, 70), false)
	for f in 40:
		fast += q.step(DT, {})
	_check(q.quick_count == 1, "reef slide #650: a reef in under 3 s is Quick")
	var s := _reef_from(open, Vector2i(3, 6), Vector2i(3, 0))
	s.reef_time = 5.0
	var slow := 0.0
	s.touch(0, Vector2(60, 100), true)
	s.step(DT, {0: Vector2(60, 100)})
	slow += s.step(DT, {0: Vector2(60, 70)})
	s.touch(0, Vector2(60, 70), false)
	for f in 40:
		slow += s.step(DT, {})
	_check(s.quick_count == 0 and slow > 0.2, "reef slide #650: a slow reef still fills 30%% more than 0.18 (%.3f)" % slow)
	_check(fast > slow + 0.05, "reef slide #650: the quick one fills more (%.3f vs %.3f)" % [fast, slow])


## Issue #596: a fish boxed in fails the section, costs time, and a new reef
## starts; one with a way out doesn't.
func _test_reef_stuck() -> void:
	var m := FightCatalog.create("reef_slide", SIDE, {"seed": 4}, 0.5)
	m.step(DT, {})
	# A pocket at the bottom left: walls round three cells, the hook far away.
	var N: int = m.N
	m.walls = []
	for y in N:
		var row := []
		for x in N:
			row.append(false)
		m.walls.append(row)
	for c in [Vector2i(0, N - 3), Vector2i(1, N - 3), Vector2i(2, N - 2), Vector2i(2, N - 1)]:
		m.walls[c.y][c.x] = true
	m.exit_cell = Vector2i(N - 1, 0)
	m.fish = Vector2i(1, N - 1)
	m._pos = Vector2(m.fish)
	m.pearls.clear()
	_check(m.boxed_in(), "reef slide: a fish in a walled pocket is boxed in")
	m.take_judgement()
	var meter := 0.0
	# Swipe left: it slides into the pocket's corner, still boxed in.
	m.touch(0, Vector2(60, 60), true)
	m.step(DT, {0: Vector2(60, 60)})
	meter += m.step(DT, {0: Vector2(44, 60)})
	m.touch(0, Vector2(44, 60), false)
	for f in 30:
		meter += m.step(DT, {})
	_check(m.stuck_count == 1 and m.stuck_left > 0.0, "reef slide: boxed in after a slide, it says Stuck")
	_check(m.lost_seconds > 0.0 and meter < -0.05, "reef slide: it costs time (%.0f s) and the meter (%.2f)" % [m.lost_seconds, meter])
	var j := m.take_judgement()
	_check(j.y > 0.0 and j.x == 0.0, "reef slide: it counts as a miss")
	for f in 70:
		m.step(DT, {})
	_check(m.stuck_left == 0.0 and not m.boxed_in() and m.fish.y == N - 1, "reef slide: then a new reef with a way out")
	var free := FightCatalog.create("reef_slide", SIDE, {"seed": 4}, 0.5)
	free.step(DT, {})
	_check(not free.boxed_in(), "reef slide: a new reef always has a way to the hook")


## Issue #598: Slingshot Cast seen isometric. A drag is as strong as it is
## long, whichever way; it throws the way it looks; the CPU still lands.
func _test_slingshot_iso() -> void:
	var m := FightCatalog.create("slingshot_cast", SIDE, {"seed": 2}, 0.5)
	m.step(DT, {})
	var t := {}
	for d in [Vector2(0, 20), Vector2(-20, 0)]:
		m.touch(0, Vector2(60, 60), true)
		m.step(DT, {0: Vector2(60, 60) + d})
		t[d] = m.tension()
		m.pulling = false
	_check(is_equal_approx(t[Vector2(0, 20)], t[Vector2(-20, 0)]), "slingshot: a drag down pulls as hard as one across (%.2f, %.2f)" % [t[Vector2(0, 20)], t[Vector2(-20, 0)]])
	# Dragging down and left on the screen (towards the bank) throws up and
	# right on the screen (out over the water).
	m.touch(0, Vector2(60, 60), true)
	m.step(DT, {0: Vector2(60, 60) + Vector2(-15, 15)})
	var land: Vector2 = m.screen(m.landing(m.pull) - Vector2(m.wind, 0))
	_check(land.x > m.anchor_screen().x and land.y < m.anchor_screen().y, "slingshot: it flies the other way from the finger, as it looks")
	m.pulling = false
	var bot := FightCatalog.create("slingshot_cast", SIDE, {"seed": 2}, 0.5)
	var total := 0.0
	for f in int(8.0 / DT):
		var a: Dictionary = bot.autoplay(DT)
		for tch in a.get("touches", []):
			total += bot.touch(tch[0], tch[1], tch[2])
		total += bot.step(DT, a.get("fingers", {}))
	_check(total > 0.1, "slingshot: the CPU still lands its casts (%.2f)" % total)


## Issue #600: Shadow Taps' lane buttons and its trash.
func _test_shadow_buttons_trash() -> void:
	var m := FightCatalog.create("shadow_taps", SIDE, {"seed": 2}, 0.5)
	m.shadows = [{"lane": 2, "y": SIDE * 0.7, "kind": "fish", "done": false}]
	m.pad_button(JOY_BUTTON_A, true)
	var got: float = m.step(DT, {})
	_check(m.shadows[0].done and got > 0.0, "shadow taps: A, the third lane's button, hits the fish in the third lane")
	m.shadows = [{"lane": 0, "y": SIDE * 0.7, "kind": "trash", "done": false}]
	var lost: float = m.touch(0, Vector2(m.lane_w() * 0.5, SIDE * 0.7 + 5.0), true)
	_check(lost < -m.num("drain", 0.08) + 0.0001, "shadow taps: tapping trash costs more than a ripple (%.2f)" % lost)
	var hard := FightCatalog.create("shadow_taps", SIDE, {"seed": 2}, 1.0)
	var trash := 0
	for f in int(20.0 / DT):
		hard.step(DT, {})
		for s in hard.shadows:
			if s.kind == "trash" and not s.has("counted"):
				s.counted = true
				trash += 1
	_check(trash > 0, "shadow taps: trash floats down (%d in 20 s)" % trash)


## Issue #600: Depth Lane breaks and jumps; holding through a gap drains and
## needs a fresh press; a controller holds with A and steers with the stick.
func _test_depth_gaps() -> void:
	var m := FightCatalog.create("depth_lane", SIDE, {"seed": 2}, 0.8)
	m.step(DT, {})
	var gaps := 0
	var was := false
	for i in 1200:
		var g: bool = m.in_gap(float(i))
		if g and not was:
			gaps += 1
		was = g
	_check(gaps >= 4, "depth lane: the lane breaks now and then (%d gaps in 1200 px)" % gaps)
	var easy := FightCatalog.create("depth_lane", SIDE, {"seed": 2}, 0.0)
	_check(easy.period() > m.period() and easy.num("jump", 0.0) < m.num("jump", 0.0), "depth lane: harder breaks more often and jumps further")
	# Hold through a gap.
	var t := 0.0
	while not m.in_gap(m.world_x(SIDE * m.LURE_X)) and t < 20.0:
		m.step(DT, {})
		t += DT
	var y: float = m.lane_y(m.world_x(SIDE * m.LURE_X))
	var hold: Vector2 = (m.band_buttons(FightCatalog.box_gap())["Hold"] as Rect2).get_center()
	var held: float = m.step(DT, {0: Vector2(m.slider().get_center().x, y), 1: hold})
	_check(held < 0.0 and m._must_repress, "depth lane: holding in a gap drains and needs a fresh press")
	m.step(DT, {})
	_check(not m._must_repress, "depth lane: letting go clears it")
	# A controller: A holds, the stick moves the lure.
	var p := FightCatalog.create("depth_lane", SIDE, {"seed": 2}, 0.5)
	p.step(DT, {})
	var y0: float = p.lure_y
	p.pad_axis(Vector2(0, 1))
	for f in 20:
		p.step(DT, {})
	_check(p.lure_y > y0 + 10.0, "depth lane: the stick moves the lure down")
	p.pad_axis(Vector2.ZERO)
	p.pad_button(JOY_BUTTON_A, true)
	p.step(DT, {})
	_check(p.holding, "depth lane: A is the hold")


## Issue #600: Net Sweep's bigger hit box on a controller, Weed Cut's A, Ice
## Jig on the stick, Knot Tying with no timer, Crab Thieves' hole buttons.
func _test_pad_tweaks_600() -> void:
	var n := FightCatalog.create("net_sweep", SIDE, {"seed": 2}, 0.5)
	var r0: float = n.hit_radius()
	n.on_buttons = true
	_check(is_equal_approx(n.hit_radius(), r0 * 1.3) and is_equal_approx(n.hit_radius(true), r0), "net sweep: 30% wider on a controller, not for the spiny ones")
	var w := FightCatalog.create("weed_cut", SIDE, {"seed": 2}, 0.5)
	w.step(DT, {})
	w.on_buttons = true
	var r: Dictionary = w.strands[0]
	var mid: Vector2 = (r.anchor as Vector2).lerp(w.fish, 0.5)
	w.step(DT, {0: mid})
	_check(r.cut, "weed cut: on a controller, A by a strand cuts it")
	var j := FightCatalog.create("ice_jig", SIDE, {"seed": 2}, 0.5)
	j.on_buttons = true
	_check(j.pad_stick_only(), "ice jig: the stick alone on a controller")
	var turns := 0.0
	for f in 120:
		j.pad_axis(Vector2(0, sin(f * DT * 12.0)))
		j.step(DT, {})
	_check(j.interest > 0.0, "ice jig: jigging the stick draws the fish in (%.2f)" % j.interest)
	var k := FightCatalog.create("knot_tying", SIDE, {"seed": 2}, 0.5)
	var finished := false
	for f in int(40.0 / DT):
		var got: float = k.step(DT, {})
		if got < 0.0:
			finished = true
	_check(not finished, "knot tying: no 'Too slow': waiting costs nothing in the box")
	var c := FightCatalog.create("crab_thieves", SIDE, {"seed": 2}, 0.5)
	c.crabs = [{"hole": 3, "up": 1.0, "done": false, "t": 0.5}]
	c.pad_button(JOY_BUTTON_A, true)
	var bonk: float = c.step(DT, {})
	_check(bonk > 0.0, "crab thieves: A taps the bottom hole")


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


## #614: Harpoon Swing's Launch harpoon button throws, and some fights the
## aim sweeps one way, off the edge and back in the other side.
func _test_harpoon_614() -> void:
	var m := FightCatalog.create("harpoon_swing", SIDE, {"seed": 3}, 0.5)
	m.step(DT, {})
	var b: Rect2 = m.button()
	_check(b.end.y <= SIDE and b.position.y > SIDE * 0.7, "harpoon: Launch harpoon sits along the bottom of the box")
	m.touch(0, b.get_center(), true)
	_check(m._reload > 0.0, "harpoon: pressing Launch harpoon throws")
	m.touch(0, b.get_center(), false)
	var wraps := 0
	for seed in 20:
		var w := FightCatalog.create("harpoon_swing", SIDE, {"seed": seed}, 0.5)
		w.step(DT, {})
		if w.wraps:
			wraps += 1
	_check(wraps > 3 and wraps < 17, "harpoon: each fight picks the bouncing or the sweeping swing (%d of 20 sweep)" % wraps)
	var sweep := FightCatalog.create("harpoon_swing", SIDE, {"seed": 1}, 0.5)
	sweep.step(DT, {})
	sweep.wraps = true
	var off := false
	var last := INF
	var jumps := 0
	for i in 600:
		sweep.step(DT, {})
		var x: float = sweep.aim.x
		if x < 0.0 or x > SIDE:
			off = true
		if last != INF and absf(x - last) > SIDE * 0.5:
			jumps += 1
		last = x
	_check(off and jumps >= 1, "harpoon: the sweeping aim goes off one edge and comes back in the other (%d wraps)" % jumps)


## #614: Depth Lane holds on its Hold button (a second finger), not on the
## slider; One-hand play presses Hold by itself, and lets go in the gaps; a
## mouse's slider follows the pointer.
func _test_depth_hold_614() -> void:
	var m := FightCatalog.create("depth_lane", SIDE, {"seed": 4}, 0.3)
	m.step(DT, {})
	var hold: Vector2 = (m.band_buttons(FightCatalog.box_gap())["Hold"] as Rect2).get_center()
	_check(hold.y > SIDE, "depth lane: Hold sits under the box")
	var y: float = m.lane_y(m.world_x(SIDE * m.LURE_X))
	m.lure_y = y
	m.step(DT, {0: Vector2(m.slider().get_center().x, y)})
	_check(not m.holding, "depth lane: the slider alone steers, it doesn't hold")
	m.step(DT, {0: Vector2(m.slider().get_center().x, y), 1: hold})
	_check(m.holding, "depth lane: a second finger on Hold holds")
	AccessSettings.one_hand = true
	m.step(DT, {0: Vector2(m.slider().get_center().x, y)})
	var gap_held := false
	var lane_held := false
	for i in 1200:
		m.step(DT, {})
		var g: bool = m.in_gap(m.world_x(SIDE * m.LURE_X))
		if g and m.holding:
			gap_held = true
		if not g and m.holding:
			lane_held = true
	AccessSettings.one_hand = false
	_check(lane_held and not gap_held, "depth lane: One-hand play holds on the lane and lets go in the gaps")
	var mouse := FightCatalog.create("depth_lane", SIDE, {"seed": 4}, 0.3)
	mouse.on_mouse = true
	mouse.hover_at = Vector2(SIDE * 0.6, SIDE * 0.2)
	for i in 60:
		mouse.step(DT, {})
	_check(absf(mouse.lure_y - SIDE * 0.2) < 2.0 and not mouse.holding, "depth lane: on a mouse the slider follows the pointer without a press")
	mouse.step(DT, {0: Vector2(SIDE * 0.6, SIDE * 0.2)})
	_check(mouse.holding and mouse.band_buttons(FightCatalog.box_gap()).is_empty(), "depth lane: a mouse holds with its button, with no Hold button drawn")


## #618: Spinning Snag's wood comes in coloured sections and every hook has a
## colour; a hook holds only in its own colour, the cartridge shows the ones to
## come, and High contrast lights the waiting hook's colour.
func _test_snag_colours_618() -> void:
	var easy := FightCatalog.create("spinning_snag", SIDE, {"seed": 5}, 0.0)
	easy.step(DT, {})
	var hard := FightCatalog.create("spinning_snag", SIDE, {"seed": 5}, 1.0)
	hard.step(DT, {})
	var colours := func(m) -> int:
		var seen := {}
		for c in m.chunks:
			seen[c] = true
		return seen.size()
	_check(colours.call(easy) == 2 and colours.call(hard) == 4, "snag: two colours of wood when easy, four when hard")
	_check(easy.queue.size() == easy.CARTRIDGE + 1, "snag: the launcher's hook and the cartridge's")
	_check(easy.contrast_match() == easy.COLOURS[easy.current()], "snag: High contrast lights the waiting hook's colour")
	# Wrong wood: find a spot of another colour, clear of hooks, and land there.
	var m := FightCatalog.create("spinning_snag", SIDE, {"seed": 6}, 0.0)
	m.step(DT, {})
	m.hooks.clear()
	m.hook_colours.clear()
	var want: int = m.current()
	var wrong := -1.0
	var right := -1.0
	var a := 0.0
	while a < TAU:
		if m.chunk_colour(a - 0.2) == m.chunk_colour(a) and m.chunk_colour(a + 0.2) == m.chunk_colour(a):
			if m.chunk_colour(a) != want and wrong < 0.0:
				wrong = a
			if m.chunk_colour(a) == want and right < 0.0:
				right = a
		a += 0.05
	m.angle = fposmod(PI / 2.0 - wrong, TAU)
	m._spin = 0.0
	m.touch(0, Vector2.ZERO, true)
	var out := 0.0
	for i in 12:
		out += m.step(DT, {})
	_check(out < 0.0 and m.hooks.is_empty(), "snag: a hook in the wrong wood glances off and drains")
	want = m.current()
	right = -1.0
	a = 0.0
	while a < TAU:
		if m.chunk_colour(a - 0.2) == want and m.chunk_colour(a) == want and m.chunk_colour(a + 0.2) == want:
			right = a
			break
		a += 0.05
	m.angle = fposmod(PI / 2.0 - right, TAU)
	m.touch(0, Vector2.ZERO, true)
	out = 0.0
	for i in 12:
		out += m.step(DT, {})
	_check(out > 0.0 and m.hooks.size() == 1 and m.hook_colours[0] == want, "snag: a hook in its own colour holds")


## Line Guard (#684; Deovandski: "have the line in the center and objcets
## flying in from all directions"): the bobber in the middle, and pieces
## coming from every side, each on its way towards it.
func _test_line_guard_684() -> void:
	var m = FightCatalog.create("line_guard", SIDE)
	var b: Vector2 = m.bobber()
	_check(absf(b.x - SIDE / 2.0) < 6.0 and absf(b.y - SIDE / 2.0) < 4.0, "Line Guard: the bobber is in the middle")
	var sides := {"top": 0, "bottom": 0, "left": 0, "right": 0}
	var toward := true
	for i in 200:
		var pc: Dictionary = m._new_piece()
		var p: Vector2 = pc.p
		if p.y < 0.0:
			sides.top += 1
		elif p.y > SIDE:
			sides.bottom += 1
		elif p.x < 0.0:
			sides.left += 1
		elif p.x > SIDE:
			sides.right += 1
		if (b - p).dot(pc.v) <= 0.0:
			toward = false
	_check(sides.top > 0 and sides.bottom > 0 and sides.left > 0 and sides.right > 0, "Line Guard: pieces come from every side (%s)" % str(sides))
	_check(toward, "Line Guard: every piece starts out heading towards the bobber")
