extends FightMode
## Reel Spin: slide one finger clockwise around a disc to wind in line
## (osu!'s spinner, made into a reel). The disc is a wide track, like a
## vinyl record: the finger counts anywhere between the label in the middle
## and the rim, right under the finger (no gap: Deovandski, 2026-12-02).
## Spin speed has to sit in a band:
## too slow and the fish pulls line back, too fast and tension builds.
## Now and then the fish makes a run: ease off (nearly stop) until it
## tires, or the tension snaps the line and costs a big chunk of meter.
## Other times it turns and swims at the boat ("Crank it!"): the line goes
## slack, so spin fast to take it up. Fast spinning reels in quicker then
## and can't snap the line; too slow and the fish gains on the slack.
##
## Issue #379 (Deovandski, play testing): while the fish runs, the arrows
## round the rim stop and the rim turns red ("let it go"), as it turns gold
## for "Crank it!". At harder difficulties the reeling can turn
## anticlockwise too, back and forth ('reverse' in fight_modes.json: the
## chance a new stretch of reeling goes the other way; under 0 means never,
## so easy fights only spin clockwise).

var spin := 0.0          # smoothed turns per second, clockwise positive
var tension := 0.0       # 0..1, snaps at 1
var running := false
var cranking := false     # the fish swims at the boat: spin fast
var _phase_start := 0.0
var _arrows := 0.0       # where the arrows are; they hurry while cranking, stop on a run
## Which way to reel: 1 clockwise, -1 anticlockwise (issue #379).
var direction := 1
var phase_end := 0.0
var angle := -PI / 2.0   # handle angle
var on_disc := false     # the finger is on the disc's track
var _last_angle := 0.0
var _has_last := false
var _turned := 0.0                 # total angle turned, radians
var _samples: Array[Vector2] = []  # (time, total angle) over the last 0.25 s


func _start() -> void:
	phase_end = rng.randf_range(num("reel_min", 3.0), num("reel_max", 5.0))


func _step(delta: float, fingers: Dictionary) -> float:
	if not running:
		_arrows += delta * (2.5 if cranking else 0.5) * direction
	if time >= phase_end:
		_phase_start = time
		if running or cranking:
			running = false
			cranking = false
			phase_end = time + rng.randf_range(num("reel_min", 3.0), num("reel_max", 5.0))
			# Harder fish turn: reel the other way now (issue #379).
			if rng.randf() < num("reverse", 0.0):
				direction = -direction
				pop(center(), tr("OTHER WAY!"), GOLD)
				sfx("tock")
		elif rng.randf() < num("crank_chance", 0.4):
			cranking = true
			phase_end = time + rng.randf_range(num("crank_min", 1.5), num("crank_max_time", 2.0))
			pop(center(), tr("CRANK IT!"), GOLD)
			sfx("tock")
		else:
			running = true
			phase_end = time + rng.randf_range(num("run_min", 1.5), num("run_max_time", 2.5))
			pop(center(), tr("RUN!"), RED)
			sfx("tock")
	_read_spin(delta, fingers)
	cue_turn = 0   # set again below when the cue names a way to spin (issue #413)
	# The spin that counts: the way he should be reeling is positive.
	var turn := spin * direction
	var change := 0.0
	var low := num("band_low", 0.8)
	var high := num("band_high", 2.2)
	var limit := num("run_max", 0.35) if running else high
	# A run gives a moment to let go before the tension climbs: the turn
	# reading needs about a third of a second to drop, and so do people.
	var grace := running and time - _phase_start < num("run_grace", 0.5)
	if cranking:
		limit = INF
	if turn > limit and not grace:
		tension += num("tension_up", 1.2) * delta * (2.0 if running else 1.0)
	else:
		tension -= num("tension_down", 0.6) * delta
	tension = clampf(tension, 0.0, 1.0)
	if tension >= 1.0:
		tension = 0.0
		judge(0.0)
		pop(center(), tr("SNAP!"), RED)
		sfx("miss")
		return -num("snap", 0.25)
	if cranking:
		var fast := num("crank_low", 2.0)
		if turn >= fast:
			cue = tr("Cranking!")
			judge(1.0, delta)
			change += num("fill", 0.09) * num("crank_fill", 1.5) * delta
		else:
			cue = tr("Onto the disc!") if not on_disc and not fingers.is_empty() else tr("Faster!")
			judge(clampf(turn / fast, 0.0, 1.0) * 0.5, delta)
			change -= num("drain", 0.04) * delta
	elif running:
		cue = tr("Ease off!") if turn > limit else tr("Let it run...")
		judge(1.0 if turn <= limit else 0.0, delta)
		change += num("drain", 0.04) * 0.25 * delta if turn <= limit else 0.0
	else:
		if turn >= low and turn <= high:
			cue = tr("Reeling")
			judge(1.0, delta)
			change += num("fill", 0.09) * delta
		elif turn < low:
			if not on_disc and not fingers.is_empty():
				cue = tr("Onto the disc!")
			else:
				if turn < -0.1:
					cue = tr("Other way!")
				else:
					cue = tr("Spin clockwise") if direction > 0 else tr("Spin anticlockwise")
					cue_turn = direction   # an arrow after the words (issue #413)
			judge(0.0, delta)
			change -= num("drain", 0.04) * delta
		else:
			cue = tr("Too fast!")
			judge(0.5, delta)
	return change


## The disc's track: from the label to the rim (a little past it, for slack).
func inner_radius() -> float:
	return side * num("disc_inner", 0.12)


func outer_radius() -> float:
	return side * num("disc_outer", 0.42)


func on_track(p: Vector2) -> bool:
	var d := p.distance_to(center())
	return d >= inner_radius() and d <= outer_radius() + 4.0


## Spin speed over the last quarter second of finger movement, so phones
## (and browsers) that report touches less often than every frame still read
## a steady speed.
func _read_spin(delta: float, fingers: Dictionary) -> void:
	var c := center()
	var finger: Variant = null
	for p in fingers.values():
		finger = p
		break
	on_disc = finger != null and on_track(finger)
	if on_disc:
		var a: float = (finger - c).angle()
		if _has_last:
			_turned += wrapf(a - _last_angle, -PI, PI)
		_last_angle = a
		_has_last = true
		angle = a
		_samples.append(Vector2(time, _turned))
	else:
		_has_last = false
		_samples.clear()
	while _samples.size() > 1 and time - _samples[0].x > 0.25:
		_samples.pop_front()
	var raw := 0.0
	if _samples.size() > 1:
		var span: float = _samples[-1].x - _samples[0].x
		if span > 0.05:
			raw = (_samples[-1].y - _samples[0].y) / TAU / span
	spin = lerpf(spin, raw, 1.0 - exp(-10.0 * delta))


func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	var c := center()
	var outer := outer_radius()
	var inner := inner_radius()
	if not shadow:
		ring(canvas, c, outer, FAINT)
		return
	# The disc: a dark record with grooves, a blue label in the middle. The
	# grooves turn with the handle, so the disc looks like it's spinning.
	canvas.draw_circle(c, outer, Color("0b1824"))
	var r := inner + 4.0
	while r < outer - 2.0:
		ring(canvas, c, r, Color(1, 1, 1, 0.06))
		r += 5.0
	for k in 4:
		var a := angle + k * TAU / 4.0
		canvas.draw_line(c + Vector2.from_angle(a) * (inner + 3.0), c + Vector2.from_angle(a) * (outer - 3.0), Color(1, 1, 1, 0.05), 1.0)
	# The rim: red while the fish runs (let it go), gold while it swims at
	# the boat (crank it), else green under the finger (issue #379).
	var rim := BLUE
	if running:
		rim = RED
	elif cranking:
		rim = GOLD
	elif on_disc:
		rim = GREEN
	ring(canvas, c, outer, rim, 2.0)
	canvas.draw_circle(c, inner, Color(0.07, 0.54, 0.7, 0.55))
	ring(canvas, c, inner, Color(1, 1, 1, 0.25))
	var knob := c + Vector2.from_angle(angle) * (outer - 6.0)
	canvas.draw_line(c + Vector2.from_angle(angle) * inner, knob, Color(1, 1, 1, 0.35), 2.0)
	canvas.draw_circle(knob, 4.0, GOLD)
	# Arrows just outside the rim, the way to reel; still and red on a run.
	for k in 3:
		var a := -PI / 2.0 + k * TAU / 3.0 + _arrows
		var tip := c + Vector2.from_angle(a) * (outer + 4.0)
		var back := c + Vector2.from_angle(a - 0.18 * direction) * (outer + 4.0)
		var arrow := Color(1, 1, 1, 0.4)
		if running:
			arrow = Color(RED, 0.9)
		elif cranking:
			arrow = Color(GOLD, 0.8)
		canvas.draw_line(back, tip, arrow, 1.0)
		# A small head, so the way reads even when they stand still.
		var side_dir := Vector2.from_angle(a - 0.18 * direction).direction_to(tip)
		canvas.draw_line(tip, tip - side_dir.rotated(0.7) * 2.0, arrow, 1.0)
		canvas.draw_line(tip, tip - side_dir.rotated(-0.7) * 2.0, arrow, 1.0)
	# Speed meter (left) with the target band, tension meter (right).
	var top := 3.0
	var meter := Rect2(4, 8, 4, side - 16)
	canvas.draw_rect(meter, Color(1, 1, 1, 0.12))
	var low := 0.0 if running else num("band_low", 0.8)
	var high := num("run_max", 0.35) if running else num("band_high", 2.2)
	var band := Color(0.02, 0.84, 0.63, 0.5)
	if cranking:
		low = num("crank_low", 2.0)
		high = top
		band = Color(GOLD, 0.6)
	canvas.draw_rect(Rect2(meter.position.x, meter.end.y - meter.size.y * high / top, meter.size.x, meter.size.y * (high - low) / top), band)
	var y := meter.end.y - meter.size.y * clampf(spin * direction / top, 0.0, 1.0)
	canvas.draw_rect(Rect2(meter.position.x - 2, y - 1, meter.size.x + 4, 2), WHITE)
	var t_meter := Rect2(side - 8, 8, 4, side - 16)
	canvas.draw_rect(t_meter, Color(1, 1, 1, 0.12))
	canvas.draw_rect(Rect2(t_meter.position.x, t_meter.end.y - t_meter.size.y * tension, t_meter.size.x, t_meter.size.y * tension), RED.lerp(GOLD, 1.0 - tension))
	text(canvas, Vector2(side - 6, 4), "T", Color(1, 1, 1, 0.6), 6)


## The touch standard (#333): anywhere on the disc's track; off it, the
## arrow points at the middle of the track.
## A controller cranks with the left stick itself (issue #590; Deovandski:
## "the left thumbstick itself is valid for the rotation rather than having
## a 'Mouse point'"): pushed any way, the finger is on the track at that
## angle; turn the stick round to wind. Let go to ease off.
func pad_direct() -> bool:
	return true


func pad_spot(stick: Vector2, _band: float) -> Vector2:
	return center() + stick.normalized() * (inner_radius() + outer_radius()) / 2.0


func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var c := center()
	var dir := (at - c).normalized() if at != c else Vector2.UP
	return {"ok": on_track(at), "to": c + dir * (inner_radius() + outer_radius()) / 2.0}


## A good player (issue #333): reels in the band, lets the fish run, and
## cranks when it swims at the boat.
var _bot_angle := -PI / 2.0


func has_autoplay() -> bool:
	return true


func autoplay(delta: float) -> Dictionary:
	var rate := (num("band_low", 0.8) + num("band_high", 2.2)) / 2.0
	if cranking:
		rate = num("crank_low", 2.0) * 1.4
	elif running:
		rate = 0.0
	_bot_angle += rate * TAU * delta * direction
	return {"fingers": {0: center() + Vector2.from_angle(_bot_angle) * (inner_radius() + outer_radius()) / 2.0}}
