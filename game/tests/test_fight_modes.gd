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
	_test_wake_trail_612()
	_test_twin_drift()
	_test_beat_notes()
	_test_tap_tempo()
	_test_shake_rub()
	_test_reel_spin()
	_test_reel_spin_cue_arrow()
	_test_session()
	_test_difficulty()
	if _failures == 0:
		print("All fight mode tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_catalog() -> void:
	var entries := FightCatalog.entries()
	_check(entries.size() >= 7, "catalog lists the 7 first modes and the newer ones (chapter 11, issue #168)")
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
	for id in ["slide_guide", "wake_trail", "shake_rub", "reel_spin", "twin_drift"]:
		_check(ids.has(id), "catalog has %s" % id)
	# Tap Tempo and Beat Notes moved to land (#733): still built, no longer fish games.
	for id in ["tap_tempo", "beat_notes"]:
		_check(not ids.has(id) and FightCatalog.land_only(id) and FightCatalog.create(id, 120.0) != null, "%s is a land game's engine now" % id)
	for id in ["hold_hop", "flick_hookset", "lost_ref"]:
		_check(not ids.has(id), "%s was removed (2026-12-02)" % id)
	# The box: 40 px gap and 80% speed; Reel Spin and Beat Notes play with no gap.
	_check(is_equal_approx(FightCatalog.box_gap(), 40.0) and is_equal_approx(FightCatalog.speed(), 0.8), "the box has a 40 px gap and runs at 80%")
	_check(FightCatalog.gap("reel_spin") == 0.0 and FightCatalog.gap("beat_notes") == 0.0, "Reel Spin and Beat Notes have no gap")
	_check(FightCatalog.gap("slide_guide") == 40.0, "the other modes use the box's gap")
	_check(FightCatalog.gap("wake_trail") == 0.0, "Wake Trail has none: its arrows are in the band (#588)")


## Every mode survives a minute of random poking without errors, keeps its
## judgement totals sane and respects its finger count.
func _test_every_mode_runs() -> void:
	var rng := RandomNumberGenerator.new()
	for e in FightCatalog.entries():
		# Each game's own poking (#739): a game added to the list doesn't change the others'.
		rng.seed = ("poke|" + str(e.id)).hash()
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
				if mode.dpad() and rng.randf() < 0.5:
					# An arrow game takes only its arrows (#588, #592).
					at = mode.dpad_spot([Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][rng.randi() % 4], FightCatalog.box_gap())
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
	# Issue #364: the numbers start at 1 with each group (each its own colour),
	# and the hits-in-a-row counter counts the hits, then a miss resets it.
	var by_group := {}
	for n in mode.notes:
		if not by_group.has(n.group):
			by_group[n.group] = []
		by_group[n.group].append(int(n.number))
	var ok_groups := by_group.size() >= 2
	for g in by_group:
		var nums: Array = by_group[g]
		ok_groups = ok_groups and nums[0] == 1 and nums == range(1, nums.size() + 1)
	_check(ok_groups, "beat notes: each group counts 1, 2, 3… from 1 (%s)" % str(by_group.values().slice(0, 3)))
	_check(mode.streak >= 2 and mode.streak <= hits, "beat notes: hits in a row counted (%d)" % mode.streak)
	var missed := FightCatalog.create("beat_notes", SIDE, {"seed": 5})
	missed.streak = 5
	var first_due: Dictionary = missed.next_note()
	while missed.time < first_due.t + 0.5:
		missed.step(DT, {})
	_check(missed.streak == 0, "beat notes: a miss resets the hits in a row")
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
	# Issue #255: easier at the Sanbi's difficulty (5 to 7): a tap 0.2 s late
	# still counts, and the circles are bigger.
	var late := FightCatalog.create("beat_notes", SIDE, {"seed": 5}, 0.6)
	var due: Dictionary = late.next_note()
	while late.time < due.t + 0.2:
		late.step(DT, {})
	_check(late.touch(0, due.pos, true) > 0.0, "beat notes: at difficulty 6 a tap 0.2 s late still counts")
	_check(late.num("radius", 0.0) >= 11.5 and late.num("preempt", 0.0) >= 1.1, "beat notes: at difficulty 6 the circles are about 12 px and the ring takes about 1.15 s (20% faster since #415)")
	# Issue #415 (Deo: "Scale up beat notes speed by 20%. Too easy right now"):
	# the beat and the closing ring are 20% faster at every difficulty.
	for d in [0.0, 1.0]:
		var fast := FightCatalog.create("beat_notes", SIDE, {"seed": 5}, d)
		_check(is_equal_approx(fast.num("bpm", 0.0), [96.0, 144.0][int(d)]) and absf(fast.num("preempt", 0.0) - [1.5, 0.92][int(d)]) < 0.001, "beat notes: 20%% faster at difficulty %d" % int(d * 10))
	_test_beat_notes_apart()


## Issue #369: a circle never spawns inside another one (or on a drag's path)
## that is on the pad at the same time, on a small and a big pad, easy and hard.
func _test_beat_notes_apart() -> void:
	var worst := INF
	var count := 0
	for pad in [120.0, 185.0]:
		for difficulty in [0.0, 1.0]:
			for s in 6:
				var mode := FightCatalog.create("beat_notes", pad, {"seed": s}, difficulty)
				var r: float = mode.num("radius", 10.0)
				var shown: float = mode.num("preempt", 1.2)
				var late: float = mode.num("ok", 0.18)
				var seen := {}
				var chart: Array = []
				while mode.time < 30.0:
					mode.step(DT, {})
					for n in mode.notes:
						if not seen.has(n.t):
							seen[n.t] = true
							chart.append(n)
				count += chart.size()
				for i in chart.size():
					for j in range(i + 1, chart.size()):
						var a: Dictionary = chart[i]
						var b: Dictionary = chart[j]
						if b.t - shown > a.t + a.dur + late:
							continue
						var spots_a: PackedVector2Array = mode._path_points(a) if a.kind == "drag" else PackedVector2Array([a.pos])
						var spots_b: PackedVector2Array = mode._path_points(b) if b.kind == "drag" else PackedVector2Array([b.pos])
						worst = minf(worst, mode._clearance(spots_b, spots_a) / r)
	_check(count > 200, "beat notes apart: charts generated (%d notes)" % count)
	_check(worst >= 2.0, "beat notes: no circle spawns inside another one on the pad (closest %.2f radii apart)" % worst)


## Where to tap the drum for a note kind (the middle of each part).
## Where L (kind 0, the centre notes) or R (kind 1, the edge notes) is
## played: the drum is a Venn diagram since #682.
func _drum_at(mode: FightMode, kind: int) -> Vector2:
	return mode.spot(kind)


## Plays the drum for `seconds`. `how`: "right" hits every note with the right
## part (both parts for big notes, quick taps on rolls), "wrong" uses the
## other part, "one" hits only the centre of big notes, "none" never taps.
## Returns [meter change, accuracy].
func _drum(mode: FightMode, seconds: float, how: String) -> Array:
	var total := 0.0
	var done := {}
	var frame := 0
	var good := 0.0
	var judged := 0.0
	while mode.time < seconds:
		for n in mode.notes:
			var key := "%.4f" % n.t
			if how == "none" or done.has(key) or n.t > mode.time:
				continue
			if n.kind == 3:  # ROLL: a tap every 6 frames until it ends
				if mode.time <= n.end and frame % 6 == 0:
					total += mode.touch(0, _drum_at(mode, 0), true)
					mode.touch(0, _drum_at(mode, 0), false)
				continue
			done[key] = true
			var kind: int = n.kind
			if how == "wrong":
				kind = 0 if kind == 1 else 1
			if kind == 2:  # BOTH
				total += mode.touch(0, _drum_at(mode, 0), true)
				if how != "one":
					total += mode.touch(1, _drum_at(mode, 1), true)
				mode.touch(0, _drum_at(mode, 0), false)
				mode.touch(1, _drum_at(mode, 1), false)
			else:
				total += mode.touch(0, _drum_at(mode, kind), true)
				mode.touch(0, _drum_at(mode, kind), false)
		total += mode.step(DT, {})
		var j := mode.take_judgement()
		good += j.x
		judged += j.y
		frame += 1
	return [total, good / judged if judged > 0.0 else 0.0]


func _test_tap_tempo() -> void:
	var drum := FightCatalog.create("tap_tempo", SIDE, {"seed": 6})
	_check(drum.region(_drum_at(drum, 0)) == 0 and drum.region(_drum_at(drum, 1)) == 1, "tap tempo: the drum has an L and an R (#682)")
	_check(drum.region(Vector2(2, 2)) == -1, "tap tempo: the corner of the box is off the drum")
	_check(FightCatalog.gap("tap_tempo") == 0.0, "tap tempo: played right under the finger (no gap)")
	var right: Array = _drum(drum, 12.0, "right")
	_check(right[0] > 0.3 and right[1] > 0.9, "tap tempo: hitting every note with the right part fills the meter (%.2f, %d%%)" % [right[0], roundi(right[1] * 100.0)])
	var none: Array = _drum(FightCatalog.create("tap_tempo", SIDE, {"seed": 6}), 12.0, "none")
	_check(none[0] < -0.2, "tap tempo: missing the notes drains it")
	var wrong: Array = _drum(FightCatalog.create("tap_tempo", SIDE, {"seed": 6}), 12.0, "wrong")
	_check(wrong[0] < -0.2 and wrong[1] < 0.2, "tap tempo: the wrong part of the drum is a miss")
	# Big notes need both parts at once.
	var all_big := {"seed": 6, "both": 1.0, "roll": 0.0, "rest": 0.0, "eighth": 0.0, "sixteenth": 0.0}
	var both: Array = _drum(FightCatalog.create("tap_tempo", SIDE, all_big), 8.0, "right")
	var one: Array = _drum(FightCatalog.create("tap_tempo", SIDE, all_big), 8.0, "one")
	_check(both[0] > 0.3 and one[0] < both[0] * 0.6 and one[1] < 0.6, "tap tempo: a big note hit on one part only gets half marks")
	# Harder levels: busier bars, and both-at-once notes and sixteenths only there.
	var counts := []
	for d in [0.0, 1.0]:
		var m := FightCatalog.create("tap_tempo", SIDE, {"seed": 6}, d)
		while m._bars < 40:
			m._write_bar(m._next_bar)
			m._next_bar += m._beat * 4.0
			m._bars += 1
		var kinds := {0: 0, 1: 0, 2: 0, 3: 0}
		var tight := 0
		var last := -10.0
		for n in m.notes:
			kinds[n.kind] += 1
			if n.t - last < m._beat * 0.3:
				tight += 1
			last = n.t
		counts.append([m.notes.size() - kinds[3], kinds[2], tight])
	_check(counts[1][0] > counts[0][0] * 1.4, "tap tempo: hard bars are busier (%d vs %d notes in 40 bars)" % [counts[1][0], counts[0][0]])
	_check(counts[0][1] == 0 and counts[1][1] > 0, "tap tempo: both-at-once notes only at the harder levels")
	_check(counts[0][2] == 0 and counts[1][2] > 0, "tap tempo: sixteenths only at the harder levels")


## Shaking with `strength` m/s^2 swings (with a sensor) for `frames` frames.
func _shake(mode: FightMode, strength: float, frames: int) -> float:
	var total := 0.0
	for f in frames:
		mode.motion(Vector3(strength * sin(f * 0.9), 9.8, 0), true)
		total += mode.step(DT, {})
	return total


func _test_shake_rub() -> void:
	# With a sensor: any shaking fills, harder fills faster.
	var soft := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
	var hard := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
	var soft_total := _shake(soft, 6.0, 180)
	var hard_total := _shake(hard, 24.0, 180)
	_check(soft.has_sensor, "shake: sees the sensor")
	_check(soft_total > 0.05, "shake: shaking fills the meter")
	_check(hard_total > soft_total * 1.5, "shake: shaking harder fills it faster (%.2f vs %.2f)" % [hard_total, soft_total])
	var huge := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
	var huge_total := _shake(huge, 200.0, 180)
	_check(huge_total <= hard_total * 1.6 + 0.01, "shake: the bonus has a ceiling")
	var calm := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
	_check(_shake(calm, 0.0, 180) < 0.0, "shake: not shaking drains it")
	# Without a sensor: rubbing back and forth fills, faster rubbing fills faster.
	var rub_totals := []
	for speed in [0.3, 0.9]:
		var rub := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
		var rubbed := 0.0
		for f in 180:
			rub.motion(Vector3.ZERO, false)
			rubbed += rub.step(DT, {0: Vector2(60.0 + 30.0 * sin(f * speed), 60)})
		_check(not rub.has_sensor, "shake: falls back to rubbing without a sensor")
		rub_totals.append(rubbed)
	_check(rub_totals[0] > 0.05 and rub_totals[1] > rub_totals[0], "shake: rubbing fills the meter, faster rubbing fills it faster")
	var still := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
	var held := 0.0
	for f in 180:
		still.motion(Vector3.ZERO, false)
		held += still.step(DT, {0: Vector2(60, 60)})
	_check(held < 0.0, "shake: a still finger doesn't count as rubbing")
	var swipe := FightCatalog.create("shake_rub", SIDE, {"seed": 9})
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


## Wake Trail, the snake game (issue #588): the fish swims a grid steered by
## the arrows under the box, eats food to fill the meter and grow its wake,
## and bumping the edge or its own wake drains it.
## Issue #612: a quarter more points, and a fresh wake for each fish.
func _test_wake_trail_612() -> void:
	var m = FightCatalog.create("wake_trail", SIDE, {"seed": 3}, 0.0)
	_check(is_equal_approx(m.num("fill", 0.0), 0.175), "wake trail: 25% more for each food")
	m.grow = 6
	for f in 200:
		m.step(DT, {})
	var long: int = m.body.size()
	m.fish_ended()
	_check(long > m.START_LENGTH and m.body.size() == m.START_LENGTH, "wake trail: a fresh, short wake when the fish is caught or lost (%d -> %d)" % [long, m.body.size()])


func _test_wake_trail() -> void:
	var band := FightCatalog.box_gap()
	var m = FightCatalog.create("wake_trail", SIDE, {"seed": 12})
	_check(m.dpad() and m.body.size() == 3 and m.food.x >= 0 and not m.body.has(m.food), "wake trail: a short wake, and food in open water")
	# Only the arrows count: a finger on the fish (in the box) steers nothing.
	var on_fish: Vector2 = (Vector2(m.body[0]) + Vector2(0.5, 0.5)) * m.cell_px()
	for f in 30:
		m.step(DT, {0: on_fish})
	_check(m.facing == Vector2i.RIGHT, "wake trail: a finger on the fish doesn't steer it")
	# The up arrow turns it; straight back into its wake is ignored.
	m.step(DT, {0: m.dpad_spot(Vector2.UP, band)})
	for f in 20:
		m.step(DT, {})
	_check(m.facing == Vector2i.UP, "wake trail: the up arrow turns the fish up")
	m.step(DT, {0: m.dpad_spot(Vector2.DOWN, band)})
	for f in 20:
		m.step(DT, {})
	_check(m.facing == Vector2i.UP, "wake trail: straight back into the wake is ignored")
	# Food right ahead: eaten, the meter fills, the wake grows by two.
	var eat = FightCatalog.create("wake_trail", SIDE, {"seed": 3})
	eat.food = eat.body[0] + eat.facing
	var got := 0.0
	var length: int = eat.body.size()
	for f in roundi(eat.num("tick", 0.2) * 3.5 / DT):
		got += eat.step(DT, {})
	_check(eat.eaten == 1 and got > 0.05 and eat.body.size() == length + 2, "wake trail: eating fills the meter and grows the wake (%d -> %d)" % [length, eat.body.size()])
	# Left alone it swims out one side and back in the other (#612): no snag
	# at the edge, but the meter still drains slowly.
	var lazy = FightCatalog.create("wake_trail", SIDE, {"seed": 4})
	lazy.food = Vector2i(-1, -1)
	var lost := 0.0
	var wrapped := false
	for f in 600:
		var x: int = lazy.body[0].x
		lost += lazy.step(DT, {})
		if absi(lazy.body[0].x - x) > 1:
			wrapped = true
	_check(lazy.crashes == 0 and wrapped and lost < 0.0, "wake trail: it wraps round the edge with no snag")
	# Biting its own wake cuts it there.
	var bite = FightCatalog.create("wake_trail", SIDE, {"seed": 4})
	bite.body.assign([Vector2i(5, 5), Vector2i(4, 5), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5), Vector2i(7, 5)])
	bite.facing = Vector2i.DOWN
	bite.food = Vector2i(0, 0)
	bite._move()
	_check(bite.crashes == 1 and bite.body.size() < 7, "wake trail: biting its own wake cuts it (now %d long)" % bite.body.size())
	# A good player eats its way to a catch, at both difficulties.
	for d in [0.0, 1.0]:
		var bot = FightCatalog.create("wake_trail", SIDE, {"seed": 5}, d)
		var meter := 0.25
		for f in 3600:
			meter += bot.step(DT, bot.autoplay(DT).get("fingers", {}))
		_check(bot.eaten >= 8 and meter > 1.0, "wake trail: the CPU eats its way to a catch (difficulty %d: %d eaten, %d snags)" % [int(d * 10), bot.eaten, bot.crashes])


## Issue #413: "Spin clockwise" / "Spin anticlockwise" come with a turning
## arrow the same way, and any other cue with none.
func _test_reel_spin_cue_arrow() -> void:
	var mode := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 100.0, "reel_max": 100.0})
	mode.step(DT, {})   # no finger: "Spin clockwise"
	_check(mode.cue == tr("Spin clockwise") and mode.cue_turn == 1, "reel spin: 'Spin clockwise' has a clockwise arrow (%s, %d)" % [mode.cue, mode.cue_turn])
	mode.direction = -1
	mode.step(DT, {})
	_check(mode.cue == tr("Spin anticlockwise") and mode.cue_turn == -1, "reel spin: 'Spin anticlockwise' has an anticlockwise arrow")
	var a := 0.0
	for f in 60:
		a -= TAU * 1.5 * DT
		mode.step(DT, {0: mode.center() + Vector2.from_angle(a) * 35.0})
	_check(mode.cue_turn == 0, "reel spin: no arrow on other cues (%s)" % mode.cue)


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
	# Crank it!: the fish swims at the boat. Fast spinning reels in quicker
	# than the normal band and can't snap; slow spinning loses line.
	var crank_opts := {"seed": 10, "reel_min": 0.0, "reel_max": 0.0, "crank_chance": 1.0, "crank_min": 100.0, "crank_max_time": 100.0}
	var cranked := FightCatalog.create("reel_spin", SIDE, crank_opts, 1.0)
	var crank_gain := 0.0
	var crank_snapped := false
	a = 0.0
	for f in 240:
		a += TAU * 4.0 * DT
		var ch: float = cranked.step(DT, {0: cranked.center() + Vector2.from_angle(a) * 35.0})
		crank_gain += ch
		crank_snapped = crank_snapped or ch <= -0.15
	_check(cranked.cranking and crank_gain > total and not crank_snapped, "reel spin: cranking fast reels in quicker than the band and never snaps")
	var lazy := FightCatalog.create("reel_spin", SIDE, crank_opts, 1.0)
	var lazy_total := 0.0
	a = 0.0
	for f in 240:
		a += TAU * 1.2 * DT
		lazy_total += lazy.step(DT, {0: lazy.center() + Vector2.from_angle(a) * 35.0})
	_check(lazy_total < 0.0 and lazy.cue == tr("Faster!"), "reel spin: cranking too slowly loses line")
	# A run at the hardest level: letting go the moment it starts doesn't snap.
	for d in [0.0, 1.0]:
		var calm := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 1.0, "reel_max": 1.0, "crank_chance": 0.0}, d)
		var calm_snapped := false
		a = 0.0
		for f in 240:
			if not calm.running:
				a += TAU * 1.4 * DT
			if calm.step(DT, {0: calm.center() + Vector2.from_angle(a) * 35.0}) <= -0.15:
				calm_snapped = true
		_check(not calm_snapped, "reel spin: stopping as a run starts doesn't snap (difficulty %d)" % int(d * 10))
	# Issue #379: on a run the arrows stand still and the rim is red; a hard
	# fish can turn, and then it's anticlockwise that reels in.
	var runner := FightCatalog.create("reel_spin", SIDE, {"seed": 10, "reel_min": 3.0, "reel_max": 3.0, "crank_chance": 0.0, "run_min": 2.0, "run_max_time": 2.0, "reverse": 1.0}, 1.0)
	while not runner.running:
		runner.step(DT, {})
	var arrows: float = runner._arrows
	for f in 30:
		runner.step(DT, {})
	_check(runner.running and is_equal_approx(runner._arrows, arrows), "reel spin: the arrows stop while the fish runs")
	while runner.running:
		runner.step(DT, {})
	_check(runner.direction == -1, "reel spin: a hard fish turns after a run: reel the other way")
	var anti := 0.0
	a = 0.0
	for f in 150:
		a -= TAU * 1.5 * DT
		anti += runner.step(DT, {0: runner.center() + Vector2.from_angle(a) * 35.0})
	_check(anti > 0.05, "reel spin: then anticlockwise reels in (%.2f)" % anti)
	var easy_turns := 0
	for seed in 20:
		var easy_fish := FightCatalog.create("reel_spin", SIDE, {"seed": seed, "reel_min": 0.5, "reel_max": 0.5, "run_min": 0.5, "run_max_time": 0.5, "crank_min": 0.5, "crank_max_time": 0.5}, 0.0)
		for f in 600:
			easy_fish.step(DT, {})
		easy_turns += int(easy_fish.direction == -1)
	_check(easy_turns == 0 and runner.num("reverse", 0.0) > 0.0, "reel spin: easy fish only ever spin clockwise")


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
