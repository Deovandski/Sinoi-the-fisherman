extends FightMode
## Shake: just shake the phone. One meter shows how hard you're shaking;
## any shaking fills the catch meter, and shaking harder fills it faster
## (up to `bonus_max` times as fast). Deovandski (2026-12-02): it's a relief
## section, a breather between the hard parts of a fish with several
## sections, so there's nothing to get wrong except stopping.
##
## How hard: the phone's acceleration with gravity removed (a high-pass
## filter), smoothed, over `shake_threshold` m/s^2; 1.0 is a good shake.
## Below `start` (a lazy wiggle) it drains slowly.
##
## Phones without a motion sensor (and desktops) fall back to rubbing: move
## a finger back and forth, like WarioWare: Touched!'s rub games. Only
## back-and-forth counts (the finger has to keep turning back), so one long
## swipe doesn't fill it; faster rubbing counts as harder.

var level := 0.0         # 0..~3, 1.0 = a good shake
var has_sensor := false
var _low_pass := Vector3.ZERO
var _sensor_energy := 0.0
var _rub_energy := 0.0
var _last_finger: Variant = null
var _last_dir := 0.0
var _turns: Array[float] = []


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
	var shake := (acceleration - _low_pass).length()
	_sensor_energy = lerpf(_sensor_energy, shake, 0.2)


func _step(delta: float, fingers: Dictionary) -> float:
	if not has_sensor:
		_read_rub(delta, fingers)
	level = _sensor_energy / num("shake_threshold", 6.0) if has_sensor else _rub_energy / num("rub_speed", 180.0)
	if level < num("start", 0.3):
		judge(0.0, delta)
		cue = tr("Shake!") if has_sensor else tr("Rub back and forth!")
		return -num("drain", 0.04) * delta
	# Any real shaking fills; harder fills faster, up to bonus_max.
	var power := clampf(level, num("start", 0.3), num("bonus_max", 2.5))
	judge(minf(level, 1.0), delta)
	if level >= 1.6:
		cue = tr("Great shaking!")
	elif level >= 1.0:
		cue = tr("Harder fills faster!")
	else:
		cue = tr("Harder!")
	return num("fill", 0.13) * power * delta


## Rub energy: finger speed, counted only while the finger keeps reversing
## direction (at least two turns in the last second).
func _read_rub(delta: float, fingers: Dictionary) -> void:
	_turns = _turns.filter(func(t): return time - t < 1.0)
	var speed := 0.0
	var finger: Variant = null
	for p in fingers.values():
		finger = p
		break
	if finger != null and _last_finger != null and delta > 0.0:
		var move: Vector2 = finger - _last_finger
		speed = move.length() / delta
		if move.length() > 1.5:
			var dir := move.angle()
			if absf(wrapf(dir - _last_dir, -PI, PI)) > PI * 0.6:
				_turns.append(time)
			_last_dir = dir
	_last_finger = finger
	var target := speed if _turns.size() >= 2 else 0.0
	_rub_energy = lerpf(_rub_energy, target, 1.0 - exp(-5.0 * delta))


func _draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	var c := center()
	if not shadow:
		return
	# The shake meter: a tall bar. Past the white line is a good shake; the
	# gold part above it is the bonus for shaking harder.
	var top := num("bonus_max", 2.5)
	var bar := Rect2(side * 0.12, 10, 10, side - 20)
	canvas.draw_rect(bar, Color(1, 1, 1, 0.12))
	var good_y := bar.end.y - bar.size.y / top
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x, good_y - bar.position.y)), Color(1, 0.82, 0.4, 0.12))
	var fill := clampf(level / top, 0.0, 1.0)
	var color := GOLD if level >= 1.0 else (GREEN if level >= num("start", 0.3) else Color(1, 1, 1, 0.4))
	canvas.draw_rect(Rect2(bar.position.x, bar.end.y - bar.size.y * fill, bar.size.x, bar.size.y * fill), color)
	canvas.draw_line(Vector2(bar.position.x - 3, good_y), Vector2(bar.end.x + 3, good_y), WHITE, 1.0)
	var start_y := bar.end.y - bar.size.y * num("start", 0.3) / top
	canvas.draw_line(Vector2(bar.position.x - 2, start_y), Vector2(bar.end.x + 2, start_y), Color(1, 1, 1, 0.4), 1.0)
	if level >= num("start", 0.3):
		text(canvas, Vector2(bar.end.x + 14, bar.position.y + 4), "x%.1f" % clampf(level, 0.0, top), GOLD)
	# The fish wobbles as hard as you shake.
	var wobble := Vector2(sin(time * 40.0), cos(time * 33.0)) * minf(level, 2.5) * 4.0
	var fish := c + Vector2(side * 0.1, 0) + wobble
	canvas.draw_circle(fish, 10.0, Color(0.94, 0.28, 0.44, 0.7))
	canvas.draw_colored_polygon(PackedVector2Array([fish + Vector2(8, 0), fish + Vector2(18, -7), fish + Vector2(18, 7)]), Color(0.94, 0.28, 0.44, 0.7))
	text(canvas, Vector2(c.x + side * 0.1, side - 12), tr("Shake the phone") if has_sensor else tr("Rub back and forth"), Color(1, 1, 1, 0.7))


## A good player (issue #333): with no motion sensor (a desktop, the intro
## card's preview), rubs back and forth quickly.
func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	return {"fingers": {0: center() + Vector2(sin(time * TAU * 2.5) * 22.0, 10.0)}}
