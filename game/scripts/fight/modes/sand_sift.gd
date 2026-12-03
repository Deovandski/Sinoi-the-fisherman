extends FightMode
## Sand Sift (issue #168, Deo's GoldPan; chapter 11): a pan of wet sand with
## clams and pearls in it. Shake the phone (or rub up and down) to settle
## them to the bottom, then tilt the pan (hold a finger left or right of the
## middle, or tilt the phone) to wash the sand out. Tilt too steep, or
## before they've settled, and treasures wash out with it. When the sand's
## gone, what's left fills the meter.

const TREASURES := 3

var sand := 1.0           # 0..1 left in the pan
var settled := 0.0        # 0..1
var tilt := 0.0           # -1..1
var kept := TREASURES
var has_sensor := false
var _low := Vector3.ZERO
var _shake := 0.0
var _rub := 0.0
var _last_y := INF
var _last_dir := 0.0
var _turned := 0.0
var _sensor_tilt := 0.0
var _time := 0.0
var _bot_t := 0.0
var _lost_flash := 0.0


func uses_motion() -> bool:
	return true


func motion(acceleration: Vector3, available: bool) -> void:
	has_sensor = available
	if not available:
		return
	if _low == Vector3.ZERO:
		_low = acceleration
	_low = _low.lerp(acceleration, 0.1)
	_shake = lerpf(_shake, (acceleration - _low).length(), 0.2)
	_sensor_tilt = clampf(_low.x / 6.0, -1.0, 1.0)


func _new_pan() -> void:
	sand = 1.0
	settled = 0.0
	kept = TREASURES
	_time = 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	_time += delta
	_lost_flash = maxf(_lost_flash - delta, 0.0)
	# Settling: a shake, or rubbing up and down (it has to keep turning back).
	var settle := 0.0
	tilt = 0.0
	if not fingers.is_empty():
		var f: Vector2 = fingers.values()[0]
		tilt = clampf((f.x - side / 2.0) / (side * 0.4), -1.0, 1.0)
		if _last_y != INF and delta > 0.0:
			var dy := f.y - _last_y
			if absf(dy) > 0.5:
				var dir := signf(dy)
				if dir != _last_dir:
					_turned = 0.3
				_last_dir = dir
			_rub = lerpf(_rub, absf(dy) / delta, 0.2)
		_last_y = f.y
	else:
		_last_y = INF
		_rub = lerpf(_rub, 0.0, 0.2)
	_turned = maxf(_turned - delta, 0.0)
	if has_sensor:
		settle = _shake / num("shake", 6.0)
		if fingers.is_empty():
			tilt = _sensor_tilt
	elif _turned > 0.0:
		settle = _rub / num("rub_speed", 120.0)
	settled = clampf(settled + (settle * num("settle_rate", 0.5) - num("unsettle", 0.08)) * delta, 0.0, 1.0)
	# Washing: tilt pours sand out; too steep, or not settled, loses treasures.
	var t := absf(tilt)
	if t > 0.15:
		sand = maxf(sand - num("wash", 0.35) * t * delta, 0.0)
		var risk := 0.0
		if t > num("steep", 0.8):
			risk += (t - num("steep", 0.8)) * 6.0
		if settled < 0.6:
			risk += (0.6 - settled) * t * 2.0
		if kept > 0 and rng.randf() < risk * delta:
			kept -= 1
			_lost_flash = 0.5
			judge(0.0)
			pop(Vector2(side / 2.0 + signf(tilt) * side * 0.4, side * 0.5), tr("Washed out!"), RED)
			sfx("miss")
			out -= num("drain", 0.06)
	if sand <= 0.02:
		out += num("fill", 0.12) * kept
		judge(float(kept) / TREASURES, 2.0)
		pop(center(), tr("%d of %d kept") % [kept, TREASURES], GREEN if kept == TREASURES else GOLD)
		sfx("hit")
		_new_pan()
	elif _time > num("patience", 14.0):
		judge(0.0)
		pop(center(), tr("The tide came in"), RED)
		sfx("miss")
		out -= num("drain", 0.06)
		_new_pan()
	cue = "" if settled > 0.6 or t > 0.15 else (tr("Shake to settle!") if has_sensor else tr("Rub up and down to settle!"))
	return out


func has_autoplay() -> bool:
	return true


## Rubs until settled, then tilts gently while still rubbing a little.
func autoplay(delta: float) -> Dictionary:
	_bot_t += delta
	var rub := sin(_bot_t * 14.0) * 8.0
	var x := side / 2.0
	if settled > 0.8:
		x = side / 2.0 + side * 0.4 * 0.55
	return {"fingers": {0: Vector2(x, side * 0.6 + rub)}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := center()
	var w := side * 0.8
	var h := side * 0.35
	var ang := tilt * 0.35
	var xf := Transform2D(ang, c)
	canvas.draw_set_transform_matrix(xf)
	# The pan.
	canvas.draw_rect(Rect2(-w / 2.0, -h / 2.0, w, h), Color("5a6988"))
	canvas.draw_rect(Rect2(-w / 2.0 + 3.0, -h / 2.0 + 3.0, w - 6.0, h - 6.0), Color("3a4466"))
	# Sand: a layer that thins as it's washed out.
	var sh := (h - 6.0) * sand
	canvas.draw_rect(Rect2(-w / 2.0 + 3.0, h / 2.0 - 3.0 - sh, w - 6.0, sh), Color("e4a672"))
	# Treasures: they sink as they settle.
	for k in kept:
		var x := -w / 4.0 + k * w / 4.0
		var y := lerpf(h / 2.0 - 3.0 - sh * 0.9, h / 2.0 - 7.0, settled)
		if k == 1:
			canvas.draw_circle(Vector2(x, y), 2.5, Color("eef6fa"))
		else:
			canvas.draw_arc(Vector2(x, y), 3.0, PI, TAU, 6, Color("feae34"), 2.0)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Settled gauge, bottom.
	canvas.draw_rect(Rect2(8, side - 8, side - 16, 3), Color(0, 0, 0, 0.4))
	canvas.draw_rect(Rect2(8, side - 8, (side - 16) * settled, 3), GREEN if settled > 0.6 else GOLD)
	if _lost_flash > 0.0:
		canvas.draw_rect(Rect2(0, 0, side, side), Color(RED, _lost_flash * 0.2))
