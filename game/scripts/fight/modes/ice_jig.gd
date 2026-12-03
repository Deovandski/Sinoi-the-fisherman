extends FightMode
## Ice Jig (issue #168, Deo's IceFlasher; chapter 11): winter fishing
## through the ice. Move your finger up and down to jig: the flasher's
## fish mark creeps in towards the lure. When the rod tip flashes, flick up
## hard to set the hook (a flick at any other time spooks it). Then hold to
## reel and let go to ease off, keeping the line gauge in the green until
## the fish is up. Too much tension snaps the line.

enum Phase { JIG, FLASH, REEL }

var phase := Phase.JIG
var interest := 0.0       # 0..1: how close the fish is (the flasher mark)
var tension := 0.3        # 0..1: the line gauge
var landed := 0.0         # 0..1 while reeling
var _flash_in := 0.0
var _flash_left := 0.0
var _last := Vector2.INF
var _last_dir := 0.0
var _speed := 0.0         # the finger's up/down speed (px/s, up is negative)
var _pull := 0.0
var _idle := 0.0
var _bot_t := 0.0
var _bot_y := 60.0


func green() -> Vector2:
	return Vector2(num("green_low", 0.35), num("green_high", 0.7))


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	# Read the finger: speed, and turns (a jig is a turn back).
	var jigged := 0.0
	if not fingers.is_empty():
		var f: Vector2 = fingers.values()[0]
		if _last != Vector2.INF and delta > 0.0:
			var dy := f.y - _last.y
			_speed = lerpf(_speed, dy / delta, 0.5)
			if absf(dy) > 0.3:
				var dir := signf(dy)
				if dir != _last_dir and _last_dir != 0.0:
					jigged = 1.0
				_last_dir = dir
		_last = f
	else:
		_last = Vector2.INF
		_speed = 0.0
	var flick := _speed < -num("flick", 320.0)
	match phase:
		Phase.JIG:
			interest = maxf(interest - num("fade", 0.08) * delta, 0.0)
			if jigged > 0.0:
				interest = minf(interest + num("jig", 0.09), 1.0)
				_idle = 0.0
			if flick and interest > 0.05:
				out += _spooked()
			elif interest >= 1.0:
				phase = Phase.FLASH
				_flash_in = rng.randf_range(0.2, 1.0)
				_flash_left = num("window", 0.45)
			_idle += delta
			if _idle > num("patience", 6.0):
				_idle = 0.0
				judge(0.0)
				pop(Vector2(side / 2.0, side * 0.3), tr("Nothing's interested"), RED)
				sfx("miss")
				out -= num("drain", 0.08) * 0.5
		Phase.FLASH:
			if _flash_in > 0.0:
				_flash_in -= delta
				if flick:
					out += _spooked()
			else:
				_flash_left -= delta
				if flick:
					phase = Phase.REEL
					tension = 0.5
					landed = 0.0
					judge(1.0)
					pop(Vector2(side / 2.0, side * 0.3), tr("Hooked!"), GREEN)
					sfx("hit")
					out += num("fill", 0.08) * 0.5
				elif _flash_left <= 0.0:
					out += _spooked()
		Phase.REEL:
			_pull = lerpf(_pull, rng.randf_range(-1.0, 1.0), 2.0 * delta)
			var reeling := not fingers.is_empty()
			tension += (num("rise", 0.7) if reeling else -num("ease", 0.6)) * delta + _pull * num("pull", 0.25) * delta
			tension = clampf(tension, 0.0, 1.0)
			var g := green()
			var inside := tension >= g.x and tension <= g.y
			judge(1.0 if inside else 0.0, delta)
			if inside and reeling:
				landed += delta / num("reel_time", 3.0)
			if tension >= 1.0:
				phase = Phase.JIG
				interest = 0.0
				pop(Vector2(side / 2.0, side * 0.3), tr("Snap!"), RED)
				sfx("miss")
				out -= num("drain", 0.08)
			elif landed >= 1.0:
				phase = Phase.JIG
				interest = 0.0
				pop(Vector2(side / 2.0, side * 0.3), tr("Up through the ice!"), GOLD)
				sfx("hit")
				out += num("fill", 0.08) * 2.0
	return out


func _spooked() -> float:
	phase = Phase.JIG
	interest = 0.0
	judge(0.0)
	pop(Vector2(side / 2.0, side * 0.3), tr("Spooked it"), RED)
	sfx("miss")
	return -num("drain", 0.08) * 0.5


func flashing() -> bool:
	return phase == Phase.FLASH and _flash_in <= 0.0


func has_autoplay() -> bool:
	return true


## Jigs gently, flicks on the flash, and keeps the gauge in the green.
func autoplay(delta: float) -> Dictionary:
	_bot_t += delta
	var x := side * 0.7
	match phase:
		Phase.JIG:
			_bot_y = move_toward(_bot_y, side * 0.6 + sin(_bot_t * 12.0) * 6.0, 100.0 * delta)
			return {"fingers": {0: Vector2(x, _bot_y)}}
		Phase.FLASH:
			if flashing():
				_bot_y -= 12.0
			else:
				_bot_y = move_toward(_bot_y, side * 0.6, 40.0 * delta)
			return {"fingers": {0: Vector2(x, _bot_y)}}
	var mid := (green().x + green().y) / 2.0
	if tension < mid:
		return {"fingers": {0: Vector2(x, side * 0.6)}}
	return {"fingers": {}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The ice and the hole.
	canvas.draw_rect(Rect2(0, 0, side, side * 0.14), Color("c0cbdc"))
	canvas.draw_rect(Rect2(side * 0.66, side * 0.1, side * 0.1, side * 0.05), Color("181425"))
	# The flasher: a dial, the lure at the centre, the fish mark coming in.
	var c := Vector2(side * 0.3, side * 0.48)
	var r := side * 0.22
	canvas.draw_circle(c, r, Color(0, 0, 0, 0.45))
	ring(canvas, c, r, Color(WHITE, 0.4))
	ring(canvas, c, r * 0.5, Color(WHITE, 0.15))
	canvas.draw_arc(c, r * 0.15, -0.3, 0.3, 6, GREEN, 3.0)
	var a := time * 3.0
	var dist := r * (1.0 - interest * 0.85) if phase != Phase.REEL else r * 0.15
	canvas.draw_arc(c, dist, a - 0.25, a + 0.25, 6, RED if interest < 0.6 else GOLD, 3.0)
	# The rod tip over the hole: flashes when it's time to flick.
	var tip := Vector2(side * 0.71, side * 0.06)
	canvas.draw_line(tip + Vector2(14, 10), tip, Color("8f563b"), 2.0)
	canvas.draw_line(tip, tip + Vector2(0, side * 0.1), Color(WHITE, 0.5), 1.0)
	if flashing():
		canvas.draw_circle(tip, 4.0, GOLD)
		text(canvas, Vector2(side * 0.71, side * 0.3), tr("Flick!"), GOLD, 8)
	# The line gauge, right: the green band, and the tension.
	var gx := side - 10.0
	var top := side * 0.25
	var h := side * 0.65
	canvas.draw_rect(Rect2(gx, top, 5, h), Color(0, 0, 0, 0.45))
	var g := green()
	canvas.draw_rect(Rect2(gx, top + h * (1.0 - g.y), 5, h * (g.y - g.x)), Color(GREEN, 0.5))
	if phase == Phase.REEL:
		var ty := top + h * (1.0 - tension)
		canvas.draw_line(Vector2(gx - 3, ty), Vector2(gx + 8, ty), WHITE, 2.0)
		progress_arc(canvas, c, r + 4.0, landed, GOLD, 2.0)
