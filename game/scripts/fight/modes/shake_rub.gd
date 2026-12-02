extends FightMode
## Shake: the fish switches between SLOW and FAST. Shake the phone slowly or
## fast to match (WarioWare: Smooth Moves' shakes, a "button mashing" catch
## from fishing games). Deovandski (2026-12-02): two plain speeds instead of
## the old gauge with a line to hold, which was too hard to get right.
##
## Only the tempo counts, not how hard: how many times a second the phone
## changes direction. Shaken back and forth, the phone's acceleration (gravity
## removed) swings one way along the shake, then the other: each swing past
## `peak` m/s^2 the other way is one change. Changes are counted over the last
## second.
## Slow is up to `slow_max` changes a second, fast from `fast_min`; in
## between counts half. Rates are in the fight's own time, which runs at the
## box's speed (80%): 4 a second there is about 3.2 a second of real time.
##
## Phones without a motion sensor (and desktops) fall back to rubbing: move
## a finger back and forth, slowly or fast, like WarioWare: Touched!'s rub
## games. There, each reversal of the finger counts.

var fast := false
var rate := 0.0          # direction changes per second, smoothed
var has_sensor := false
var phase_end := 0.0
var _low_pass := Vector3.ZERO
var _axis := Vector3.ZERO   # the direction the phone is being shaken along
var _swing := 0          # which way the last swing went (-1, 1; 0 none yet)
var _changes: Array[float] = []   # times of recent direction changes
var _last_finger: Variant = null
var _last_dir := 0.0
var _has_dir := false


func _start() -> void:
	fast = rng.randf() < 0.5
	phase_end = _phase_time()


func uses_motion() -> bool:
	return true


func motion(acceleration: Vector3, available: bool) -> void:
	has_sensor = available
	if not available:
		return
	# High-pass: remove gravity and slow tilts, keep the shake.
	if _low_pass == Vector3.ZERO:
		_low_pass = acceleration
	_low_pass = _low_pass.lerp(acceleration, 0.1)
	var shake := acceleration - _low_pass
	var peak := num("peak", 3.0)
	if shake.length() < peak:
		return
	# Follow the shake's axis (either way along it is the same axis).
	if _axis == Vector3.ZERO:
		_axis = shake.normalized()
	var along := shake.dot(_axis)
	_axis = _axis.lerp((shake if along >= 0.0 else -shake).normalized(), 0.05).normalized()
	var way := 1 if along > 0.0 else -1
	if absf(along) >= peak and way != _swing:
		if _swing != 0:
			_changes.append(time)
		_swing = way


func _step(delta: float, fingers: Dictionary) -> float:
	if time >= phase_end:
		fast = not fast
		phase_end = time + _phase_time()
		sfx("tock")
	if not has_sensor:
		_read_rub(fingers)
	_changes = _changes.filter(func(t): return time - t <= 1.0)
	rate = lerpf(rate, float(_changes.size()), 1.0 - exp(-6.0 * delta))
	var slow_max := num("slow_max", 4.0)
	var fast_min := num("fast_min", 6.0)
	if fast:
		cue = tr("Shake FAST!") if has_sensor else tr("Rub FAST!")
		if rate >= fast_min:
			judge(1.0, delta)
			return num("fill", 0.12) * delta
		if rate > slow_max:
			judge(0.5, delta)
			cue = tr("Faster!")
			return 0.0
		judge(0.0, delta)
		return -num("drain", 0.06) * delta
	cue = tr("Shake slow...") if has_sensor else tr("Rub slow...")
	if rate >= fast_min:
		judge(0.0, delta)
		cue = tr("Too fast!")
		return -num("wrong", 0.09) * delta
	if rate > slow_max:
		judge(0.5, delta)
		cue = tr("Slower...")
		return 0.0
	if rate < num("slow_min", 0.8):
		judge(0.0, delta)
		cue = tr("Keep shaking!") if has_sensor else tr("Keep rubbing!")
		return -num("drain", 0.06) * delta
	judge(1.0, delta)
	return num("fill", 0.12) * delta


## True when the tempo matches the phase right now.
func matching() -> bool:
	if fast:
		return rate >= num("fast_min", 6.0)
	return rate >= num("slow_min", 0.8) and rate <= num("slow_max", 4.0)


func _phase_time() -> float:
	return rng.randf_range(num("phase_min", 2.5), num("phase_max", 4.0))


## Rubbing: every time the finger turns back counts as a change of direction.
func _read_rub(fingers: Dictionary) -> void:
	var finger: Variant = null
	for p in fingers.values():
		finger = p
		break
	if finger != null and _last_finger != null:
		var move: Vector2 = finger - _last_finger
		if move.length() >= num("rub_min_move", 1.5):
			var dir := move.angle()
			if _has_dir and absf(wrapf(dir - _last_dir, -PI, PI)) > PI * 0.6:
				_changes.append(time)
			_last_dir = dir
			_has_dir = true
	if finger == null:
		_has_dir = false
	_last_finger = finger


func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	var c := center()
	if not shadow:
		return
	# Two big lamps, SLOW and FAST: the one to play is gold, and it turns
	# green while the tempo matches. No line to hold.
	var w := side * 0.36
	var h := 18.0
	var y := side * 0.14
	for k in 2:
		var is_fast := k == 1
		var lamp := Rect2(Vector2(c.x + (4.0 if is_fast else -4.0 - w), y), Vector2(w, h))
		var live := is_fast == fast
		var color := (GREEN if matching() else GOLD) if live else Color(1, 1, 1, 0.25)
		canvas.draw_rect(lamp, Color(color, 0.25 if live else 0.06))
		canvas.draw_rect(lamp, color, false, 2.0 if live else 1.0)
		text(canvas, lamp.get_center(), tr("FAST") if is_fast else tr("SLOW"), color, 8)
	# Your tempo, as a dot on a short scale under the lamps: left half slow,
	# right half fast.
	var scale := Rect2(Vector2(c.x - w - 4.0, y + h + 8.0), Vector2(w * 2.0 + 8.0, 3.0))
	canvas.draw_rect(scale, Color(1, 1, 1, 0.12))
	var at := scale.position.x + scale.size.x * clampf(rate / (num("fast_min", 6.0) * 1.5), 0.0, 1.0)
	canvas.draw_circle(Vector2(at, scale.get_center().y), 3.0, WHITE)
	# The fish wobbles at the tempo to match: a guide to shake along with.
	var beat := 5.5 if fast else 2.0
	var wobble := Vector2(sin(time * TAU * beat / 2.0) * (5.0 if fast else 10.0), 0.0)
	var fish := c + Vector2(0, side * 0.14) + wobble
	canvas.draw_circle(fish, 10.0, Color(0.94, 0.28, 0.44, 0.7))
	canvas.draw_colored_polygon(PackedVector2Array([fish + Vector2(8, 0), fish + Vector2(18, -7), fish + Vector2(18, 7)]), Color(0.94, 0.28, 0.44, 0.7))
	text(canvas, Vector2(c.x, side - 12), tr("Shake the phone") if has_sensor else tr("Rub back and forth"), Color(1, 1, 1, 0.7))
