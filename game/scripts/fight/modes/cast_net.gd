extends FightMode
## Throw the Cast Net (issue #737; proposals doc F4, approved by Deovandski
## with no changes): the net trip's own action, not a fish section. With the
## net on, from a boat, a bite plays this instead of a fight (#349's nets bring
## 2 to 5 catches). A school's shadows swim under the boat:
##
## - hold to gather the net (its ring fills);
## - drag where to throw, and let go: a longer drag (a smooth arc) spreads it
##   wider, and a net let go before it's gathered spreads less;
## - it sinks for a moment, its ring widening where it landed;
## - tap to close it while shadows are inside the ring.
##
## Shadows inside fill the meter (one throw with two or more lands the haul);
## an empty net drains it, and so does waiting too long to close. The widest
## spread that landed fish is `best_spread`: the trip gives a wider spread
## more of the net's catches (the net's haul range, 2 to 5 in all).
## Harder: faster schools, a deeper sink and wind that bends the throw.
##
## Touch and the mouse as above. A controller (#592) holds A to gather, aims
## with the stick, lets A go to throw (the stick pushed further spreads it
## wider), and presses A to close; the keyboard's Space and arrows the same.
## Generous timing gives longer to close (`close`, access.json).

enum Phase { READY, GATHER, SINK, OPEN, DONE }

const NET := Color("c0cbdc")

var phase := Phase.READY
var gather := 0.0              # 0..1, how gathered the net is
var aim := Vector2.ZERO        # where it will land
var landed := Vector2.ZERO     # where it landed
var radius := 0.0              # the ring's radius now
var spread := 0.0              # this throw's spread, 0..1
var best_spread := 0.0         # the widest throw that landed fish
var left := 0.0                # seconds of the phase left
var school: Array = []         # [Vector2] the shadows
var _school_at := Vector2.ZERO
var _school_way := Vector2.RIGHT
var _wind := Vector2.ZERO
var _press_at := Vector2.INF
var _path := 0.0
var _last := Vector2.INF
var _pad_held := false
var _pad_stick := Vector2.ZERO
var _show := 0.0
var _caught_in := 0
var _auto_t := 0.0


func max_fingers() -> int:
	return 1


func k() -> float:
	return side / 120.0


func _start() -> void:
	_school_at = Vector2(rng.randf_range(0.3, 0.7), rng.randf_range(0.3, 0.7)) * side
	_school_way = Vector2.from_angle(rng.randf_range(0.0, TAU))
	for i in int(num("shadows", 6.0)):
		school.append(Vector2(rng.randf_range(-10, 10), rng.randf_range(-8, 8)) * k())
	aim = center()
	_new_wind()


func _new_wind() -> void:
	_wind = Vector2.from_angle(rng.randf_range(0.0, TAU)) * num("wind", 0.0) * k()


## The biggest a ring gets (a full spread).
func max_radius() -> float:
	return num("ring", 26.0) * k()


func shadow(i: int) -> Vector2:
	return _school_at + school[i]


## How many shadows are inside the ring.
func inside() -> int:
	var n := 0
	for i in school.size():
		if shadow(i).distance_to(landed) <= radius:
			n += 1
	return n


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if on_buttons:
		return 0.0
	if pressed:
		return _press(at)
	return _release(at)


func _press(at: Vector2) -> float:
	match phase:
		Phase.READY:
			phase = Phase.GATHER
			gather = 0.0
			_press_at = at
			_last = at
			_path = 0.0
			aim = clamp_in_pad(at, 6.0)
			sfx("tick")
		Phase.OPEN:
			return _close()
	return 0.0


func _release(at: Vector2) -> float:
	if phase != Phase.GATHER:
		return 0.0
	var arc := clampf(_path / (side * 0.35), 0.0, 1.0)
	_throw(at, arc)
	return 0.0


func _throw(at: Vector2, arc: float) -> void:
	spread = clampf(gather, 0.0, 1.0) * (0.55 + 0.45 * arc)
	landed = clamp_in_pad(at + _wind, 6.0)
	radius = max_radius() * 0.3
	phase = Phase.SINK
	left = num("sink", 1.0)
	sfx("hit")


## Close the net: shadows inside fill the meter.
func _close() -> float:
	var n := inside()
	_caught_in = n
	phase = Phase.DONE
	left = 0.8
	_show = 0.8
	if n <= 0:
		judge(0.0)
		pop(landed, tr("Empty!"), RED)
		sfx("miss")
		return -num("empty", 0.1)
	judge(clampf(n / 3.0, 0.0, 1.0))
	best_spread = maxf(best_spread, spread)
	pop(landed, tr_n("%d inside!", "%d inside!", n) % n, GREEN)
	sfx("hit")
	return num("fill", 0.3) + num("each", 0.25) * minf(n, 3.0)


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2.ZERO if hands[0].down else hands[0].tilt, "lit": [JOY_BUTTON_A] if hands[0].down else []}


## A controller (#592): A gathers, throws and closes; the stick aims.
func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button != JOY_BUTTON_A:
		return
	_pad_held = pressed
	if pressed:
		if phase == Phase.READY:
			_press(aim)
		elif phase == Phase.OPEN:
			_pad_close = true
	elif phase == Phase.GATHER:
		_throw(aim, clampf(_pad_reach, 0.0, 1.0))


var _pad_close := false
var _pad_reach := 0.0


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick


## The colour that counts: the ring, GREEN when shadows are in it (#610).
func contrast_match() -> Color:
	return GREEN


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	_show = maxf(_show - delta, 0.0)
	# The school swims about, turning now and then.
	var speed := num("swim", 12.0) * k()
	_school_way = _school_way.rotated(rng.randf_range(-1.5, 1.5) * delta)
	var next := _school_at + _school_way * speed * delta
	var m := 14.0 * k()
	if next.x < m or next.x > side - m:
		_school_way.x = -_school_way.x
	if next.y < m or next.y > side - m:
		_school_way.y = -_school_way.y
	_school_at = Vector2(clampf(next.x, m, side - m), clampf(next.y, m, side - m))
	for i in school.size():
		school[i] = (school[i] as Vector2) + Vector2(sin(time * 2.0 + i), cos(time * 1.7 + i * 1.3)) * 2.0 * k() * delta
	match phase:
		Phase.GATHER:
			gather = minf(gather + delta / num("gather", 0.8), 1.0)
			if on_buttons:
				if _pad_stick.length() > 0.1:
					aim = clamp_in_pad(aim + _pad_stick * num("aim_speed", 90.0) * k() * delta, 6.0)
				_pad_reach = maxf(_pad_reach, _pad_stick.length())
			elif not fingers.is_empty():
				var at: Vector2 = fingers.values()[0]
				if _last != Vector2.INF:
					_path += at.distance_to(_last)
				_last = at
				aim = clamp_in_pad(at, 6.0)
		Phase.SINK:
			left -= delta
			radius = lerpf(max_radius() * 0.3, max_radius() * maxf(spread, 0.25), clampf(1.0 - left / maxf(num("sink", 1.0), 0.01), 0.0, 1.0))
			if left <= 0.0:
				phase = Phase.OPEN
				left = num("close", 2.5)
				radius = max_radius() * maxf(spread, 0.25)
		Phase.OPEN:
			if _pad_close:
				_pad_close = false
				out += _close()
			else:
				left -= delta
				if left <= 0.0:
					# Too slow to close: the school slipped out from under it.
					phase = Phase.DONE
					left = 0.8
					judge(0.0)
					pop(landed, tr("Too late!"), RED)
					sfx("miss")
					out -= num("empty", 0.1)
		Phase.DONE:
			left -= delta
			if left <= 0.0:
				phase = Phase.READY
				gather = 0.0
				_pad_reach = 0.0
				_new_wind()
		Phase.READY:
			if on_buttons and _pad_stick.length() > 0.1:
				aim = clamp_in_pad(aim + _pad_stick * num("aim_speed", 90.0) * k() * delta, 6.0)
	cue = _cue()
	return out


func _cue() -> String:
	match phase:
		Phase.READY:
			return tr("Hold to gather the net")
		Phase.GATHER:
			return tr("Drag, then let go to throw")
		Phase.SINK:
			return tr("It sinks…")
		Phase.OPEN:
			return tr("Close it!")
	return ""


func has_autoplay() -> bool:
	return true


## Gather, drag an arc towards where the school will be, let go; close when
## most of the school is inside.
func autoplay(delta: float) -> Dictionary:
	_auto_t += delta
	var lead := _school_at + _school_way * num("swim", 12.0) * k() * num("sink", 1.0) - _wind
	match phase:
		Phase.READY:
			_auto_t = 0.0
			var from := clamp_in_pad(lead + Vector2(-side * 0.3, 0.0), 6.0)
			return {"touches": [[0, from, true]], "fingers": {0: from}}
		Phase.GATHER:
			var u := clampf(_auto_t / maxf(num("gather", 0.8), 0.01), 0.0, 1.0)
			var at := clamp_in_pad(lead + Vector2(-side * 0.3 * (1.0 - u), -side * 0.1 * sin(u * PI)), 6.0)
			if gather >= 1.0 and _path > side * 0.3:
				return {"touches": [[0, lead, false]], "fingers": {}}
			return {"fingers": {0: at}}
		Phase.OPEN:
			if inside() >= mini(3, school.size()) or left < num("close", 2.5) * 0.5 and inside() > 0:
				return {"touches": [[0, landed, true], [0, landed, false]], "fingers": {}}
	return {"fingers": {}}


func targets() -> Array:
	if phase == Phase.OPEN:
		return [{"at": landed, "radius": radius}]
	return []


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	# The water, and the school's shadows under it.
	for i in 3:
		var y := side * (0.25 + 0.25 * i) + sin(time + i) * 2.0
		canvas.draw_line(Vector2(0, y), Vector2(side, y + 3.0), Color(1, 1, 1, 0.07), 2.0)
	for i in school.size():
		var p := shadow(i)
		var dir := _school_way.angle()
		var pts := PackedVector2Array()
		for a in 10:
			var t := a * TAU / 10.0
			pts.append(p + Vector2(cos(t) * 4.0, sin(t) * 1.6).rotated(dir) * kk)
		canvas.draw_colored_polygon(pts, Color(0.02, 0.04, 0.08, 0.55))
	# Wind: an arrow at the top, when there's any.
	if _wind.length() > 0.5:
		var at := Vector2(side - 12.0 * kk, 8.0 * kk)
		canvas.draw_line(at - _wind.normalized() * 5.0 * kk, at + _wind.normalized() * 5.0 * kk, WHITE, 1.0)
		canvas.draw_circle(at + _wind.normalized() * 5.0 * kk, 1.5 * kk, WHITE)
	match phase:
		Phase.READY, Phase.GATHER:
			# Where it will land, and how gathered it is.
			ring(canvas, aim + _wind, max_radius() * 0.3, Color(NET, 0.6), 1.0)
			if phase == Phase.GATHER:
				progress_arc(canvas, aim + _wind, max_radius() * 0.3 + 3.0 * kk, gather, GOLD, 1.5)
		Phase.SINK, Phase.OPEN, Phase.DONE:
			var c := GREEN if phase == Phase.OPEN and inside() > 0 else NET
			ring(canvas, landed, radius, c, 1.0)
			for a in 8:
				var t := a * TAU / 8.0
				canvas.draw_line(landed, landed + Vector2.from_angle(t) * radius, Color(NET, 0.25), 1.0)
			if phase == Phase.OPEN:
				progress_arc(canvas, landed, radius + 2.0 * kk, left / maxf(num("close", 2.5), 0.01), GOLD, 1.0)
				if on_buttons:
					var g := button_glyph(JOY_BUTTON_A)
					if g != null:
						canvas.draw_texture(g, (landed + Vector2(0, -radius - 6.0 * kk) - g.get_size() / 2.0).round())
