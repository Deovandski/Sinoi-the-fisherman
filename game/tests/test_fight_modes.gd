extends SceneTree
## Headless tests for the fight-box modes. Run from the repo root:
##   godot --headless --path game -s res://tests/test_fight_modes.gd
## Each mode is driven with scripted "fingers" to check that good play fills
## the catch meter and bad play drains it. Exits with code 1 on failure.

const SIDE := 120.0
const DT := 1.0 / 60.0

var _failures := 0


func _init() -> void:
	_test_catalog()
	_test_every_mode_runs()
	_test_slide_guide()
	_test_wake_trail()
	_test_twin_drift()
	_test_beat_notes()
	_test_tap_tempo()
	_test_shake_rub()
	_test_reel_spin()
	_test_session()
	_test_difficulty()
	if _failures == 0:
		print("All fight mode tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_catalog() -> void:
	var entries := FightCatalog.entries()
	_check(entries.size() == 7, "catalog lists 7 modes")
	var ids := {}
	for e in entries:
		for key in ["id", "name", "script", "fingers", "hint", "tuning"]:
			_check(e.has(key), "%s has '%s'" % [e.get("id", "?"), key])
		_check(not ids.has(e.id), "%s id is unique" % e.id)
		ids[e.id] = true
		_check(int(e.fingers) >= 1 and int(e.fingers) <= 2, "%s uses 1 or 2 fingers" % e.id)
		var pairs := 0
		for key in e.tuning:
			var v: Variant = e.tuning[key]
			if v is Array:
				pairs += 1
				_check(v.size() == 2 and typeof(v[0]) in [TYPE_INT, TYPE_FLOAT] and typeof(v[1]) in [TYPE_INT, TYPE_FLOAT], "%s %s is an [easy, hard] pair of numbers" % [e.id, key])
		_check(pairs >= 3, "%s has at least 3 values that change with difficulty" % e.id)
	for id in ["slide_guide", "wake_trail", "shake_rub", "tap_tempo", "reel_spin", "beat_notes", "twin_drift"]:
		_check(ids.has(id), "catalog has %s" % id)
	for id in ["hold_hop", "flick_hookset", "lost_ref"]:
		_check(not ids.has(id), "%s was removed (2026-12-02)" % id)
	# The box: 40 px gap and 80% speed; Reel Spin and Beat Notes play with no gap.
	_check(is_equal_approx(FightCatalog.box_gap(), 40.0) and is_equal_approx(FightCatalog.speed(), 0.8), "the box has a 40 px gap and runs at 80%")
	_check(FightCatalog.gap("reel_spin") == 0.0 and FightCatalog.gap("beat_notes") == 0.0, "Reel Spin and Beat Notes have no gap")
	_check(FightCatalog.gap("slide_guide") == 40.0 and FightCatalog.gap("wake_trail") == 40.0, "the other modes use the box's gap")


## Every mode survives a minute of random poking without errors, keeps its
## judgement totals sane and respects its finger count.
func _test_every_mode_runs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for e in FightCatalog.entries():
		var mode := FightCatalog.create(e.id, SIDE, {"seed": 3})
		_check(mode != null, "%s builds" % e.id)
		if mode == null:
			continue
		_check(mode.max_fingers() == int(e.fingers), "%s max fingers match the data" % e.id)
		var total := 0.0
		var down := false
		var at := Vector2(60, 60)
		for f in 3600:
			if f % 20 == 0:
				down = not down
				at = Vector2(rng.randf_range(0, SIDE), rng.randf_range(0, SIDE))
				total += mode.touch(0, at, down)
			if mode.uses_motion():
				mode.motion(Vector3(rng.randf_range(-15, 15), 9.8, 0), true)
			total += mode.step(DT, {0: at} if down else {})
		var j := mode.take_judgement()
		_check(is_finite(total), "%s meter changes are finite" % e.id)
		_check(j.y > 0.0 and j.x >= 0.0 and j.x <= j.y + 0.001, "%s judgement totals are sane" % e.id)


func _test_slide_guide() -> void:
	var on := FightCatalog.create("slide_guide", SIDE, {"seed": 1})
	var off := FightCatalog.create("slide_guide", SIDE, {"seed": 1})
	var gained := 0.0
	var lost := 0.0
	for f in 300:
		gained += on.step(DT, {0: on.target()})
		lost += off.step(DT, {0: Vector2(-50, -50)})
	_check(gained > 0.3, "slide guide: staying on the ring fills the meter")
	_check(lost < -0.3, "slide guide: missing the ring drains it")


func _test_twin_drift() -> void:
	var both := FightCatalog.create("twin_drift", SIDE, {"seed": 4})
	var none := FightCatalog.create("twin_drift", SIDE, {"seed": 4})
	var gained := 0.0
	var lost := 0.0
	var max_dy := 0.0
	var min_gap := INF
	for f in 600:
		gained += both.step(DT, {0: both.boxes[0], 1: both.boxes[1]})
		lost += none.step(DT, {})
		max_dy = maxf(max_dy, absf(both.boxes[0].y - both.boxes[1].y))
		min_gap = minf(min_gap, both.boxes[1].x - both.boxes[0].x)
	_check(gained > 0.5, "twin drift: two fingers on two squares fill the meter")
	_check(lost < -0.5, "twin drift: no fingers drains it")
	_check(max_dy <= 30.5, "twin drift: squares stay within one hand's vertical reach")
	_check(min_gap >= 45.5, "twin drift: squares stay two fingers apart, even in the middle")


func _test_beat_notes() -> void:
	var mode := FightCatalog.create("beat_notes", SIDE, {"seed": 5})
	var total := 0.0
	var hits := 0
	while mode.time < 12.0:
		var n: Dictionary = mode.next_note()
		if not n.is_empty() and n.kind == "tap" and absf(mode.time - n.t) <= 0.01:
			total += mode.touch(0, n.pos, true)
			total += mode.touch(0, n.pos, false)
			hits += 1
		total += mode.step(DT, {})
	_check(hits >= 6, "beat notes: generated tap notes to hit")
	var idle := FightCatalog.create("beat_notes", SIDE, {"seed": 5})
	var idle_total := 0.0
	while idle.time < 12.0:
		idle_total += idle.step(DT, {})
	_check(idle_total < -0.3, "beat notes: ignoring notes drains the meter")
	# A tap far too early on a note is a miss.
	var early := FightCatalog.create("beat_notes", SIDE, {"seed": 5})
	var first: Dictionary = early.next_note()
	while early.time < first.t - 0.3:
		early.step(DT, {})
	_check(early.touch(0, first.pos, true) < 0.0, "beat notes: a too-early tap is a miss")
	_check(total > idle_total, "beat notes: hitting notes beats ignoring them")


func _test_tap_tempo() -> void:
	var mode := FightCatalog.create("tap_tempo", SIDE, {"seed": 6, "phase_time": 100.0})
	var beat := 60.0 / 116.0
	var total := 0.0
	var next_tap: float = mode.origin()
	while mode.time < 5.0:
		if mode.time >= next_tap:
			total += mode.touch(0, Vector2(60, 60), true)
			total += mode.touch(0, Vector2(60, 60), false)
			next_tap += beat
		total += mode.step(DT, {})
	_check(mode.phase == "steady", "tap tempo: starts with a steady beat")
	_check(total > 0.1, "tap tempo: tapping on the beat fills the meter")
	var silent := FightCatalog.create("tap_tempo", SIDE, {"seed": 6, "phase_time": 100.0})
	var silent_total := 0.0
	while silent.time < 5.0:
		silent_total += silent.step(DT, {})
	_check(silent_total < -0.1, "tap tempo: missing beats drains it")


## Shaking at `changes` direction changes a second (in the fight's time):
## acceleration swinging back and forth, as a phone being shaken reports it.
func _shake(mode: FightMode, changes: float, frames: int, strength := 14.0) -> float:
	var total := 0.0
	for f in frames:
		var t := mode.time
		mode.motion(Vector3(strength * sin(PI * changes * t), 9.8, 0), true)
		total += mode.step(DT, {})
	return total


## Rubbing back and forth at `changes` reversals a second (no sensor).
func _rub(mode: FightMode, changes: float, frames: int) -> float:
	var total := 0.0
	for f in frames:
		mode.motion(Vector3.ZERO, false)
		var x := 60.0 + 30.0 * cos(PI * changes * mode.time)
		total += mode.step(DT, {0: Vector2(x, 60)})
	return total


func _shake_mode(fast: bool) -> FightMode:
	var mode := FightCatalog.create("shake_rub", SIDE, {"seed": 9, "phase_min": 100.0, "phase_max": 100.0})
	mode.fast = fast
	return mode


func _test_shake_rub() -> void:
	# With a sensor: only the tempo counts, slow or fast.
	var fast_on_fast := _shake(_shake_mode(true), 8.0, 180, 25.0)
	var slow_on_fast := _shake(_shake_mode(true), 2.0, 180)
	var slow_on_slow := _shake(_shake_mode(false), 2.0, 180)
	var fast_on_slow := _shake(_shake_mode(false), 8.0, 180, 25.0)
	_check(fast_on_fast > 0.05, "shake: shaking fast on FAST fills the meter")
	_check(slow_on_fast < 0.0, "shake: shaking slowly on FAST drains it")
	_check(slow_on_slow > 0.05, "shake: shaking slowly on SLOW fills the meter")
	_check(fast_on_slow < 0.0, "shake: shaking fast on SLOW drains it")
	var check := _shake_mode(false)
	_shake(check, 2.0, 180)
	_check(check.has_sensor and check.rate > 1.0 and check.rate < 3.0, "shake: two changes a second read as about 2 (%.1f)" % check.rate)
	# Not shaking at all on SLOW drains too.
	var calm := _shake_mode(false)
	var held := 0.0
	for f in 180:
		calm.motion(Vector3(0, 9.8, 0), true)
		held += calm.step(DT, {})
	_check(held < 0.0, "shake: holding still on SLOW drains it")
	# Without a sensor: rubbing, judged the same way.
	var rub_slow := _shake_mode(false)
	var rubbed_slow := _rub(rub_slow, 2.0, 180)
	_check(not rub_slow.has_sensor, "shake: falls back to rubbing without a sensor")
	_check(rubbed_slow > 0.05, "shake: rubbing slowly on SLOW fills the meter")
	_check(_rub(_shake_mode(true), 8.0, 180) > 0.05, "shake: rubbing fast on FAST fills the meter")
	_check(_rub(_shake_mode(false), 8.0, 180) < 0.0, "shake: rubbing fast on SLOW drains it")
	var still := _shake_mode(false)
	var still_total := 0.0
	for f in 180:
		still.motion(Vector3.ZERO, false)
		still_total += still.step(DT, {0: Vector2(60, 60)})
	_check(still_total < 0.0, "shake: a still finger doesn't count as rubbing")
	var swipe := _shake_mode(false)
	var swiped := 0.0
	for f in 120:
		swipe.motion(Vector3.ZERO, false)
		swiped += swipe.step(DT, {0: Vector2(10 + f * 0.8, 60)})
	_check(swiped < 0.0, "shake: one long swipe isn't rubbing")


## The point of the wake laid at time `z` (clamped to the wake's ends).
func _wake_point(mode: FightMode, z: float) -> Vector2:
	var trail: Array = mode.trail
	if z <= trail[0].z:
		return Vector2(trail[0].x, trail[0].y)
	for i in range(1, trail.size()):
		if trail[i].z >= z:
			var u: float = (z - trail[i - 1].z) / maxf(trail[i].z - trail[i - 1].z, 0.0001)
			return Vector2(trail[i - 1].x, trail[i - 1].y).lerp(Vector2(trail[i].x, trail[i].y), u)
	return Vector2(trail[-1].x, trail[-1].y)


func _test_wake_trail() -> void:
	# Following half a second behind the fish, inside the wake: fills.
	var follow := FightCatalog.create("wake_trail", SIDE, {"seed": 12})
	var gained := 0.0
	var in_all := true
	for f in 300:
		gained += follow.step(DT, {0: _wake_point(follow, follow.time - 0.5)})
		in_all = in_all and (f < 2 or follow.inside)
	_check(gained > 0.3 and in_all, "wake trail: following inside the wake fills the meter")
	# Off the wake: drains.
	var off := FightCatalog.create("wake_trail", SIDE, {"seed": 12})
	var lost := 0.0
	for f in 300:
		lost += off.step(DT, {0: Vector2(-40, -40)})
	_check(lost < -0.3, "wake trail: off the wake drains it")
	# Going back down the wake (towards its tail): wrong way, drains.
	var back := FightCatalog.create("wake_trail", SIDE, {"seed": 12})
	var backwards := 0.0
	var start := back.time - 0.2
	var wrong_way := false
	for f in 60:
		backwards += back.step(DT, {0: _wake_point(back, start - f * DT * 0.8)})
		wrong_way = wrong_way or back.cue == back.tr("Wrong way!")
	_check(backwards < 0.0 and wrong_way, "wake trail: going the wrong way drains it")
	# Standing still in the wake: fine at first, then the wake fades out
	# from under the finger.
	var stay := FightCatalog.create("wake_trail", SIDE, {"seed": 12})
	var spot := _wake_point(stay, stay.time - 0.3)
	stay.step(DT, {0: spot})
	var was_in: bool = stay.inside
	for f in roundi(stay.num("length", 2.0) / DT) + 30:
		stay.step(DT, {0: spot})
	_check(was_in and not stay.inside, "wake trail: standing still, the wake fades out from under you")
	# The fish stays inside the box for a long fight, at both difficulties.
	for d in [0.0, 1.0]:
		var long := FightCatalog.create("wake_trail", SIDE, {"seed": 5}, d)
		var kept := true
		for f in 3600:
			long.step(DT, {})
			kept = kept and long.head.x >= 0.0 and long.head.y >= 0.0 and long.head.x <= SIDE and long.head.y <= SIDE
		var spread := 0.0
		for p in long.trail:
			spread = maxf(spread, Vector2(p.x, p.y).distance_to(long.head))
		_check(kept and spread > 20.0, "wake trail: the fish swims around inside the box (difficulty %d)" % int(d * 10))


func _test_reel_spin() -> void:
	var mode := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
	var total := 0.0
	var a := 0.0
	for f in 240:
		a += TAU * 1.5 * DT  # 1.5 turns a second, clockwise on screen
		total += mode.step(DT, {0: mode.center() + Vector2.from_angle(a) * 35.0})
	_check(total > 0.1, "reel spin: steady clockwise spinning reels in")
	# Touch updates only every third frame (slow phones, browsers) still read as spinning.
	var sparse := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
	var sparse_total := 0.0
	var at := sparse.center() + Vector2(35, 0)
	a = 0.0
	for f in 240:
		a += TAU * 1.5 * DT
		if f % 3 == 0:
			at = sparse.center() + Vector2.from_angle(a) * 35.0
		sparse_total += sparse.step(DT, {0: at})
	_check(sparse_total > 0.1, "reel spin: works when touches update less often than frames")
	var wrong := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
	var lost := 0.0
	a = 0.0
	for f in 240:
		a -= TAU * 1.5 * DT
		lost += wrong.step(DT, {0: wrong.center() + Vector2.from_angle(a) * 35.0})
	_check(lost < 0.0, "reel spin: spinning the wrong way loses line")
	var fast := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
	var snapped := false
	a = 0.0
	for f in 400:
		a += TAU * 4.0 * DT
		if fast.step(DT, {0: fast.center() + Vector2.from_angle(a) * 35.0}) <= -0.2:
			snapped = true
	_check(snapped, "reel spin: spinning far too fast snaps the line")
	# The disc is a wide track: near the label and near the rim both reel;
	# outside the rim doesn't count.
	for r in [mode.inner_radius() + 3.0, mode.outer_radius() - 2.0]:
		var ring := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
		var reeled := 0.0
		a = 0.0
		for f in 240:
			a += TAU * 1.5 * DT
			reeled += ring.step(DT, {0: ring.center() + Vector2.from_angle(a) * r})
		_check(reeled > 0.1, "reel spin: spinning %d px from the middle reels in" % roundi(r))
	var outside := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
	var off_disc := 0.0
	a = 0.0
	for f in 240:
		a += TAU * 1.5 * DT
		off_disc += outside.step(DT, {0: outside.center() + Vector2.from_angle(a) * (outside.outer_radius() + 10.0)})
	_check(off_disc < 0.0 and not outside.on_disc, "reel spin: spinning off the disc doesn't reel")


func _test_difficulty() -> void:
	var easy := FightCatalog.create("slide_guide", SIDE, {"seed": 1}, 0.0)
	var middle := FightCatalog.create("slide_guide", SIDE, {"seed": 1}, 0.5)
	var hard := FightCatalog.create("slide_guide", SIDE, {"seed": 1}, 1.0)
	_check(is_equal_approx(easy.num("radius", 0), 16.0) and is_equal_approx(hard.num("radius", 0), 9.0), "difficulty: [easy, hard] pairs give the ends at 0 and 1")
	_check(is_equal_approx(middle.num("radius", 0), 12.5), "difficulty: the middle blends the pair")
	_check(is_equal_approx(easy.num("missing", 3.0), 3.0), "difficulty: missing keys use the fallback")
	# A finger trailing 12 px behind the ring: still on it when easy, off it when hard.
	var easy_total := 0.0
	var hard_total := 0.0
	for f in 300:
		easy_total += easy.step(DT, {0: easy.target() + Vector2(12, 0)})
		hard_total += hard.step(DT, {0: hard.target() + Vector2(12, 0)})
	_check(easy_total > 0.0 and hard_total < 0.0, "difficulty: the same play passes on easy and fails on hard")
	# Every mode runs at both ends without errors.
	for e in FightCatalog.entries():
		for d in [0.0, 1.0]:
			var mode := FightCatalog.create(e.id, SIDE, {"seed": 4}, d)
			var total := 0.0
			for f in 600:
				total += mode.step(DT, {0: Vector2(60, 60)} if f % 40 < 20 else {})
			_check(is_finite(total), "%s runs at difficulty %d" % [e.id, int(d * 10)])


func _test_session() -> void:
	var s := FightSession.new()
	_check(s.add(0.5) == 0, "session: partial progress is neither catch nor escape")
	s.tick(4.0)
	_check(s.add(0.5) == 1 and s.catches == 1, "session: reaching the top is a catch")
	_check(is_equal_approx(s.average_catch_time(), 4.0), "session: catch time is recorded")
	_check(is_equal_approx(s.progress, FightSession.START), "session: the meter resets after a catch")
	_check(s.add(-1.0) == -1 and s.escapes == 1, "session: hitting zero is an escape")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
