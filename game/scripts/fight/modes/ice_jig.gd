extends FightMode
## Ice Jig (issue #168, Deo's IceFlasher; chapter 11): winter fishing
## through the ice. Move your finger up and down to jig: the flasher's
## fish mark creeps in towards the lure. When the rod tip flashes, flick up
## hard to set the hook (a flick at any other time spooks it). Then hold to
## reel and let go to ease off until the fish is up; too much tension snaps
## the line.
##
## A vinyl track on the right shows what to do (Deo's playtest, #180, in
## place of the fixed line gauge): its grooves slide up and down in the jig's
## rhythm, only up when the flick is coming, and with the reel; and it says
## "Slow" or "Faster" when your jig or your reeling needs it.
##
## Rhythm (Deovandski, play testing, issue #389: "the scoring on getting the
## fisher closer to be the rhythm of the user going up/down consistently"):
## each turn of the jig draws the fish in by 'jig' times how steady the last
## few strokes were (each about as long as the one before), from a quarter
## for a ragged jig to a little more than full for a steady one. The track
## says "Steady" when the rhythm wanders. The flick's window is 0.4 s longer.
## 20% more forgiving since #600 (Deovandski: "let's be 20% more forgiving on
## the rhytm check"): 'strict' 2.0, was 2.5.
##
## On a controller there's no button (#600; Deo: "No A button. the left
## thumbstick up/down act as the input"): the stick's height is the finger's,
## jig it up and down, flick it up hard on the flash, and hold it down to reel.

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
var advice := ""          # "slower", "faster" or "" (shown on the track)
var _groove := 0.0        # how far the track's grooves have slid
var _since_jig := 0.0
var _strokes: Array[float] = []   # the last few strokes' lengths (s), for the rhythm
var _last_turn := -1.0
## How steady the jig's rhythm is, 0..1 (issue #389).
var rhythm := 0.0
var _bot_t := 0.0
var _bot_y := 60.0


func green() -> Vector2:
	return Vector2(num("green_low", 0.35), num("green_high", 0.7))


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2(0.0, clampf((hands[0].at.y - side * 0.6) / (side * PAD_RANGE), -1.0, 1.0)) if hands[0].down else Vector2.ZERO}


## A controller (#600): the stick alone.
func pad_stick_only() -> bool:
	return true


var _stick := Vector2.ZERO


func pad_axis(stick: Vector2) -> void:
	_stick = stick


## Where the stick puts the finger: its height around the lure's line.
func stick_finger() -> Vector2:
	return Vector2(side * 0.7, side * 0.6 + _stick.y * side * PAD_RANGE)


const PAD_RANGE := 0.18


func _step(delta: float, fingers: Dictionary) -> float:
	if on_buttons:
		# On a controller the stick is the finger: always there while jigging;
		# reeling while it's held down.
		fingers = {} if phase == Phase.REEL and _stick.y < 0.3 else {0: stick_finger()}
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
	if on_buttons:
		# A flick has to reach the top: a stick let go from down springs back
		# to the middle just as fast, and that isn't a flick.
		flick = flick and _stick.y < -0.7
	advice = ""
	match phase:
		Phase.JIG:
			_groove += sin(time * 6.0) * 30.0 * delta
			interest = maxf(interest - num("fade", 0.08) * delta, 0.0)
			_since_jig += delta
			var too_fast := absf(_speed) > num("jig_max", 260.0) and not flick
			if jigged > 0.0:
				_since_jig = 0.0
				_stroke()
				if not too_fast:
					interest = minf(interest + num("jig", 0.09) * (0.25 + 0.95 * rhythm), 1.0)
				_idle = 0.0
			if too_fast:
				advice = "slower"
			elif _since_jig > 0.7:
				advice = "faster"
				_strokes.clear()
				rhythm = 0.0
			elif _strokes.size() >= 3 and rhythm < 0.5:
				advice = "steady"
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
			_groove -= 40.0 * delta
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
			_groove -= (60.0 if reeling else 10.0) * delta
			if tension > g.y:
				advice = "slower"
			elif tension < g.x:
				advice = "faster"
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


## A turn of the jig: remembers the stroke's length and works out how
## steady the last few were (1 when they're all the same length).
func _stroke() -> void:
	if _last_turn >= 0.0:
		var length := time - _last_turn
		if length > 0.05 and length < 1.0:
			_strokes.append(length)
			if _strokes.size() > 4:
				_strokes.pop_front()
	_last_turn = time
	if _strokes.size() < 2:
		rhythm = 0.3
		return
	var mean := 0.0
	for l in _strokes:
		mean += l
	mean /= _strokes.size()
	var spread := 0.0
	for l in _strokes:
		spread += absf(l - mean)
	spread /= _strokes.size()
	rhythm = clampf(1.0 - num("strict", 2.0) * spread / maxf(mean, 0.01), 0.0, 1.0)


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
	# The vinyl track, right: grooves sliding the way to move, and advice.
	var tr_rect := track()
	canvas.draw_rect(tr_rect, Color("181425"))
	var y0 := fposmod(_groove, 4.0)
	var gy := tr_rect.position.y + y0
	while gy < tr_rect.end.y:
		canvas.draw_line(Vector2(tr_rect.position.x + 1.0, gy), Vector2(tr_rect.end.x - 1.0, gy), Color(1, 1, 1, 0.12), 1.0)
		gy += 4.0
	# A sheen down the middle, like light on a record.
	canvas.draw_line(Vector2(tr_rect.get_center().x - 2.0, tr_rect.position.y), Vector2(tr_rect.get_center().x - 2.0, tr_rect.end.y), Color(1, 1, 1, 0.1), 2.0)
	var up_only := phase == Phase.FLASH
	var going_up := up_only or (phase == Phase.REEL) or sin(time * 6.0) > 0.0
	var mid := tr_rect.get_center()
	var col := GOLD if up_only else Color(WHITE, 0.8)
	for k in 3:
		var chev := mid + Vector2(0, (k - 1) * 12.0 + (-3.0 if going_up else 3.0))
		var d := -1.0 if going_up else 1.0
		canvas.draw_line(chev, chev - Vector2(4, d * 4.0), col, 1.0)
		canvas.draw_line(chev, chev - Vector2(-4, d * 4.0), col, 1.0)
	var border := GOLD if up_only else (GREEN if advice == "" else RED)
	canvas.draw_rect(tr_rect, Color(border, 0.7), false, 1.0)
	if advice == "slower":
		text(canvas, Vector2(mid.x - 2.0, tr_rect.end.y - 4.0), tr("Slow"), RED, 7)
	elif advice == "faster":
		text(canvas, Vector2(mid.x - 2.0, tr_rect.end.y - 4.0), tr("Faster"), GOLD, 7)
	elif advice == "steady":
		text(canvas, Vector2(mid.x - 2.0, tr_rect.end.y - 4.0), tr("Steady"), GOLD, 7)
	if phase == Phase.REEL:
		progress_arc(canvas, c, r + 4.0, landed, GOLD, 2.0)


## The vinyl track down the right side.
func track() -> Rect2:
	# On the left for a left hand (#610).
	return Rect2(4.0 if left_handed() else side - 22.0, side * 0.18, 18.0, side * 0.78)
