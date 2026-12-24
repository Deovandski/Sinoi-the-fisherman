extends FightMode
## Fish Catch Fish (issue #736; proposals doc F3, approved by Deovandski with
## no changes): catching a fish by hand, the World Lore's sport of the same
## name (Sports, Games and Passtime.md). A fish rests in the shallows. Stroke
## it slowly, along its body, and its calm bar fills; stroke too fast and it
## bolts to another spot. Once it's calm, flick up to grab it, before it
## wakes. The only game that wants slow and gentle, then fast once.
##
## A good grab fills the meter in one go; a bolt drains it, and so does a
## grab too late. Harder: a narrower safe speed, fish that drift about, and a
## shorter grab window.
##
## Touch: one finger strokes along the fish, then flicks up. A controller
## (#592) moves the hand with the stick, gently, and grabs with A; the
## keyboard's arrows and Space (or K) do the same. The stroke-speed check is
## its own: Shake Rub's code is Ready and locked. Generous timing widens the
## grab window (`grab`, access.json).

const SAND := Color("c2a878")
const FISH := Color("8fb3c9")
const FISH_DARK := Color("3d5a6c")

var fish := Vector2.ZERO      # the fish's middle
var facing := 1.0             # 1 head to the right, -1 to the left
var calm := 0.0               # 0 to 1: full opens the grab window
var window := 0.0             # seconds left to grab, 0 while it isn't open
var dart := 0.0               # seconds left of a bolt (it can't be stroked)
var stroking := false         # a gentle stroke on its body this frame
var bolted := false           # the dart is a bolt (not a grab's wriggle)
var too_fast := false
var speed := 0.0              # the hand's speed, px a second, smoothed
var _flick := Vector2.ZERO    # the hand's velocity, quickly smoothed
var _hand := Vector2.INF      # the touch finger or the controller's hand
var _last := Vector2.INF
var _dart_from := Vector2.ZERO
var _dart_to := Vector2.ZERO
var _drift := Vector2.ZERO
var _pebbles: Array = []
var _pad_stick := Vector2.ZERO
var _pad_hand := Vector2.INF
var _pad_grab := false
var _auto := Vector2.INF      # autoplay's hand
var _auto_way := 1.0
var _auto_wait := 0.0
var _auto_flick := 0.0


func max_fingers() -> int:
	return 1


## Pixels scale with the box (the numbers are for a 120 px box).
func k() -> float:
	return side / 120.0


func _start() -> void:
	for i in 14:
		_pebbles.append([Vector2(rng.randf_range(4.0, side - 4.0), rng.randf_range(4.0, side - 4.0)), rng.randf_range(1.0, 2.5)])
	fish = _spot()
	facing = 1.0 if rng.randf() < 0.5 else -1.0
	_drift = Vector2.from_angle(rng.randf_range(0.0, TAU))


func _spot() -> Vector2:
	var m := 26.0 * k()
	return Vector2(rng.randf_range(m, side - m), rng.randf_range(m, side - m))


## Half the fish's length.
func half_length() -> float:
	return 13.0 * k()


func head() -> Vector2:
	return fish + Vector2(half_length() * facing, 0.0)


func tail() -> Vector2:
	return fish - Vector2(half_length() * facing, 0.0)


## How far from the fish's body still counts as stroking it.
func reach() -> float:
	return num("reach", 14.0) * k()


func on_body(at: Vector2) -> bool:
	if at == Vector2.INF:
		return false
	return Geometry2D.get_closest_point_to_segment(at, tail(), head()).distance_to(at) <= reach()


## The fastest stroke that keeps it calm.
func safe_speed() -> float:
	return num("safe", 40.0) * k()


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	_hand = at if pressed else Vector2.INF
	_last = Vector2.INF     # a new press isn't a movement
	return 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": hands[0].tilt, "lit": [JOY_BUTTON_A] if window > 0.0 and hands[0].tilt.y < -0.5 else []}


## A controller (#592): the stick moves the hand, A grabs.
func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A and pressed:
		_pad_grab = true


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick


## What counts: the stroke's colour, GOLD for the calm fish to grab (#610).
func contrast_match() -> Color:
	return GOLD


func _step(delta: float, fingers: Dictionary) -> float:
	var out := -num("drain", 0.01) * delta
	# Where the hand is: the touch finger, or the controller's own hand.
	if on_buttons:
		if _pad_hand == Vector2.INF:
			_pad_hand = Vector2(side / 2.0, side * 0.85)
			_last = Vector2.INF
		_pad_hand = clamp_in_pad(_pad_hand + _pad_stick * num("pad_speed", 34.0) * k() * delta, 2.0)
		_hand = _pad_hand
	else:
		_pad_hand = Vector2.INF
		if not fingers.is_empty():
			_hand = fingers.values()[0]
	# Its speed: slowly smoothed for the gentle stroke, quickly for a flick.
	var vel := Vector2.ZERO
	if _hand != Vector2.INF and _last != Vector2.INF and delta > 0.0:
		vel = (_hand - _last) / delta
	_last = _hand
	if _hand == Vector2.INF:
		vel = Vector2.ZERO
	speed = lerpf(speed, vel.length(), 1.0 - exp(-delta / 0.25))
	_flick = _flick.lerp(vel, 1.0 - exp(-delta / 0.05))
	# A bolt: the fish darts away and can't be touched until it settles.
	if dart > 0.0:
		dart = maxf(dart - delta, 0.0)
		fish = _dart_from.lerp(_dart_to, 1.0 - dart / 0.35)
		if dart <= 0.0:
			speed = 0.0   # it settles: a fresh start for the stroke
			bolted = false
		stroking = false
		_pad_grab = false
		return out
	# Harder: it drifts about while you work.
	var drift := num("shift", 0.0) * k()
	if drift > 0.0:
		_drift = _drift.rotated(rng.randf_range(-1.2, 1.2) * delta)
		var m := 24.0 * k()
		var next := fish + _drift * drift * delta
		if next.x < m or next.x > side - m:
			_drift.x = -_drift.x
		if next.y < m or next.y > side - m:
			_drift.y = -_drift.y
		fish = Vector2(clampf(next.x, m, side - m), clampf(next.y, m, side - m))
		if absf(_drift.x) > 0.3:
			facing = signf(_drift.x)
	var near := on_body(_hand) or (_hand != Vector2.INF and _hand.distance_to(fish) <= half_length() + reach() + 8.0 * k())
	# The grab: a flick up (or A) while the window is open.
	var flicked := near and _flick.y < -num("flick", 100.0) * k() and absf(_flick.y) > absf(_flick.x)
	if window > 0.0:
		window = maxf(window - delta, 0.0)
		if flicked or _pad_grab:
			_pad_grab = false
			out += num("fill", 0.35)
			judge(1.0)
			pop(fish + Vector2(0, -12.0 * k()), tr("Got it!"), GREEN)
			sfx("hit")
			_settle_new()
			return out
		if window <= 0.0:
			out -= num("late", 0.06)
			judge(0.0)
			pop(fish + Vector2(0, -12.0 * k()), tr("Too slow!"), RED)
			sfx("miss")
			calm = 0.4
		stroking = false
		too_fast = false
		return out
	if _pad_grab:
		# A grab before it's calm startles it.
		_pad_grab = false
		_bolt(out)
		return out - num("bolt", 0.08)
	# The stroke: gentle and along its body raises the calm; too fast, it bolts.
	too_fast = on_body(_hand) and speed > safe_speed()
	stroking = on_body(_hand) and not too_fast and speed >= num("min_speed", 3.0) * k()
	if too_fast:
		_bolt(out)
		return out - num("bolt", 0.08)
	if on_body(_hand):
		# The hand on the fish: judged a little all the time, by how gently it strokes.
		judge(1.0 if stroking else 0.0, delta * 0.2)
	if stroking:
		calm = minf(calm + delta / num("calm_time", 2.5), 1.0)
		if calm >= 1.0:
			window = num("grab", 1.6)
			sfx("tick")
	else:
		calm = maxf(calm - num("decay", 0.1) * delta, 0.0)
	return out


func _bolt(_out: float) -> void:
	judge(0.0)
	pop(fish + Vector2(0, -12.0 * k()), tr("It bolted!"), RED)
	sfx("miss")
	calm *= 0.3
	window = 0.0
	_start_dart()
	bolted = true


func _start_dart() -> void:
	_dart_from = fish
	_dart_to = _spot()
	for i in 4:
		if _dart_to.distance_to(fish) > side * 0.3:
			break
		_dart_to = _spot()
	facing = signf(_dart_to.x - fish.x) if absf(_dart_to.x - fish.x) > 1.0 else facing
	dart = 0.35
	too_fast = false
	stroking = false


## After a grab it wriggles free, and the next one starts over.
func _settle_new() -> void:
	calm = 0.0
	window = 0.0
	_start_dart()


func _process_cue() -> void:
	if window > 0.0:
		cue = tr("Grab it!")
	elif too_fast or bolted:
		cue = tr("Gently!")
	else:
		cue = tr("Stroke it slowly")


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	_process_cue()
	return out


func has_autoplay() -> bool:
	return true


## Stroke back and forth along the fish at an easy pace; when it's calm,
## wait a moment and flick up.
func autoplay(delta: float) -> Dictionary:
	if _auto == Vector2.INF:
		_auto = Vector2(side / 2.0, side * 0.85)
	if dart > 0.0:
		_auto_flick = 0.0
		return {"fingers": {0: _auto}}
	if window > 0.0:
		_auto_wait += delta
		if _auto_wait > 0.15 and _auto_flick < 0.15:
			# One quick flick up, then hold still.
			_auto_flick += delta
			_auto = clamp_in_pad(_auto + Vector2(0.0, -num("flick", 100.0) * k() * 1.8 * delta), 2.0)
		return {"fingers": {0: _auto}}
	_auto_wait = 0.0
	_auto_flick = 0.0
	var pace := safe_speed() * 0.4 + num("shift", 0.0) * k() * 0.6
	var target: Vector2
	if not on_body(_auto):
		target = fish
	else:
		var end := head() if _auto_way > 0.0 else tail()
		if _auto.distance_to(end) < 2.0 * k():
			_auto_way = -_auto_way
			end = head() if _auto_way > 0.0 else tail()
		target = end
	_auto = _auto.move_toward(target, pace * delta)
	return {"fingers": {0: _auto}}


## Where the finger belongs: on the fish's body.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var to := Geometry2D.get_closest_point_to_segment(at, tail(), head())
	return {"ok": on_body(at), "to": to}


func targets() -> Array:
	return [{"at": fish, "radius": reach()}]


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	# The shallows: sand and pebbles under clear water.
	canvas.draw_rect(Rect2(0, 0, side, side), Color(SAND.r, SAND.g, SAND.b, 0.25))
	for p in _pebbles:
		canvas.draw_circle(p[0], float(p[1]) * kk, Color(SAND.darkened(0.35), 0.6))
	for i in 3:
		var y := side * (0.2 + 0.3 * i) + sin(time * 0.8 + i) * 3.0
		canvas.draw_line(Vector2(0, y), Vector2(side, y + 4.0), Color(1, 1, 1, 0.08), 2.0)
	# The fish, a little restless while it isn't calm.
	var wiggle := 0.0 if window > 0.0 else sin(time * (14.0 if dart > 0.0 else 5.0)) * (1.0 - calm) * 1.5 * kk
	_fish_shape(canvas, fish + Vector2(0, wiggle * 0.3), facing, kk, wiggle, window > 0.0)
	# Its calm bar, above it.
	var bar := Rect2(fish + Vector2(-12.0, -11.0) * kk, Vector2(24.0, 2.0) * kk)
	canvas.draw_rect(bar, Color(0, 0, 0, 0.5))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * calm, bar.size.y)), GOLD if window > 0.0 else GREEN)
	# Open: a gold ring counting the grab window down.
	if window > 0.0:
		var r := (half_length() + 5.0 * kk) * (1.0 + 0.06 * sin(time * 12.0))
		ring(canvas, fish, r, Color(GOLD, 0.35), 1.0)
		progress_arc(canvas, fish, r, window / maxf(num("grab", 1.6), 0.01), GOLD, 1.5)
		if on_buttons:
			var g := button_glyph(JOY_BUTTON_A)
			if g != null:
				canvas.draw_texture(g, (fish + Vector2(0, -r - 6.0 * kk) - g.get_size() / 2.0).round())
		else:
			_up_arrow(canvas, fish + Vector2(0, -r - 5.0 * kk), kk)
	# The controller's hand.
	if on_buttons and _pad_hand != Vector2.INF:
		var c := RED if too_fast else (GREEN if stroking else WHITE)
		ring(canvas, _pad_hand, 3.0 * kk, c, 1.0)
		canvas.draw_circle(_pad_hand, 1.0 * kk, c)
	elif _hand != Vector2.INF and too_fast:
		ring(canvas, _hand, 4.0 * kk, RED, 1.0)


func _up_arrow(canvas: CanvasItem, at: Vector2, kk: float) -> void:
	var lift := fmod(time * 2.0, 1.0) * -3.0 * kk
	var tip := at + Vector2(0, lift - 3.0 * kk)
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-3.0, 3.0) * kk, tip + Vector2(3.0, 3.0) * kk]), GOLD)
	canvas.draw_line(tip + Vector2(0, 3.0 * kk), tip + Vector2(0, 6.0 * kk), GOLD, 1.0)


func _fish_shape(canvas: CanvasItem, at: Vector2, dir: float, kk: float, wiggle: float, glow: bool) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		var a := i * TAU / 14.0
		pts.append(at + Vector2(cos(a) * 11.0 * dir, sin(a) * 4.5) * kk)
	var tail_at := at - Vector2(11.0 * dir, 0) * kk
	var fin := PackedVector2Array([tail_at, tail_at + Vector2(-6.0 * dir, -4.5 + wiggle) * kk, tail_at + Vector2(-6.0 * dir, 4.5 + wiggle) * kk])
	canvas.draw_colored_polygon(fin, FISH_DARK)
	canvas.draw_colored_polygon(pts, FISH)
	pts.append(pts[0])
	canvas.draw_polyline(pts, GOLD if glow else FISH_DARK, 1.0)
	canvas.draw_circle(at + Vector2(7.0 * dir, -1.0) * kk, 1.0 * kk, Color("0e0a14"))
