extends FightMode
## Net It (issue #740; proposals doc F8, approved by Deovandski with no
## changes): the finish of a big fish's fight. Tired, it breaches beside the
## boat: slide the landing net under its arc and lift as it drops in. The
## World Lore's Fisherman carries the catch out of the boat (Professions.md).
##
## Each breach leaps from a swirl in the water to where it will land. Netted,
## the meter fills a big step; a miss (lifted too soon or too late, or the
## net in the wrong place) drains it, and the fish leaps again. Two good
## nets land most fish. Easy: a faint ripple shows where it will land.
## Harder: a faster breach and a smaller net.
##
## Touch: hold a finger to put the net in the water and slide it; let go to
## lift. A controller (#592) slides the net with the stick and lifts with A;
## the keyboard's arrows and Space (or K) do the same. Section of every fish
## that reaches 1 m (Deovandski, 2026-12-18). Generous timing widens the lift
## window (`lift`, access.json).

const POLE := Color("c8a26a")

enum Phase { SWIRL, AIR, AFTER }

var phase := Phase.SWIRL
var phase_left := 0.0
var net_x := 0.0
var net_down := false          # in the water, ready to lift
var lifted := 0.0              # seconds the net shows lifted
var x_from := 0.0
var x_to := 0.0
var air := 1.0
var height := 40.0
var netted := false            # the last breach ended in the net
var _caught_show := 0.0
var _since_land := 0.0
var _missed := false
var _pad_x := 0.0
var _pad_lift := false
var _auto_down := true


func max_fingers() -> int:
	return 1


func water_y() -> float:
	return side * 0.68


## Half the net's width.
func net_half() -> float:
	return num("net", 26.0) * side / 120.0 / 2.0


func _start() -> void:
	net_x = side / 2.0
	_next_breach()


func _next_breach() -> void:
	phase = Phase.SWIRL
	phase_left = num("gap", 1.2) * rng.randf_range(0.8, 1.2)
	var m := side * 0.15
	x_from = rng.randf_range(m, side - m)
	var reach := rng.randf_range(side * 0.2, side * 0.5)
	var way := 1.0 if rng.randf() < 0.5 else -1.0
	if x_from + way * reach < m or x_from + way * reach > side - m:
		way = -way
	x_to = clampf(x_from + way * reach, m, side - m)
	air = num("air", 1.4) * rng.randf_range(0.9, 1.1)
	height = num("height", 40.0) * side / 120.0
	netted = false
	_missed = false


## Where the fish is in the air, `t` seconds after it leapt.
func fish_at(t: float) -> Vector2:
	var u := clampf(t / air, 0.0, 1.0)
	return Vector2(lerpf(x_from, x_to, u), water_y() - 4.0 * height * u * (1.0 - u))


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if on_buttons:
		return 0.0
	if pressed:
		net_down = true
		net_x = clampf(at.x, net_half(), side - net_half())
		return 0.0
	if net_down:
		net_down = false
		return _lift()
	return 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2(hands[0].tilt.x, 0.0), "lit": [JOY_BUTTON_A] if hands[0].lifted else []}


## A controller (#592): the stick slides the net, A lifts it.
func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A and pressed:
		_pad_lift = true


func pad_axis(stick: Vector2) -> void:
	_pad_x = stick.x if absf(stick.x) > 0.15 else 0.0


## What counts: the fish in the air (GOLD) in high contrast (#610).
func contrast_match() -> Color:
	return GOLD


## Lift the net: in the lift window and under the fish, it's netted.
func _lift() -> float:
	lifted = 0.4
	var landing := phase == Phase.AIR or (phase == Phase.AFTER and not netted and _since_land <= num("late", 0.1))
	var left := phase_left if phase == Phase.AIR else -_since_land
	if landing and left <= num("lift", 0.3) and absf(x_to - net_x) <= net_half():
		netted = true
		_caught_show = 0.6
		phase = Phase.AFTER
		phase_left = 0.7
		_since_land = 1.0
		judge(1.0)
		pop(Vector2(net_x, water_y() - 10.0), tr("Netted!"), GREEN)
		sfx("hit")
		return num("fill", 0.45)
	if phase == Phase.AIR:
		pop(Vector2(net_x, water_y() - 10.0), tr("Too soon!") if phase_left > num("lift", 0.3) else tr("Missed it!"), RED)
		sfx("miss")
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	lifted = maxf(lifted - delta, 0.0)
	_caught_show = maxf(_caught_show - delta, 0.0)
	if on_buttons:
		net_down = lifted <= 0.0
		net_x = clampf(net_x + _pad_x * num("net_speed", 70.0) * side / 120.0 * delta, net_half(), side - net_half())
		if _pad_lift:
			_pad_lift = false
			if lifted <= 0.0:
				out += _lift()
	elif not fingers.is_empty():
		# A finger held down holds the net in the water (again, once it's back down).
		if not net_down and lifted <= 0.0:
			net_down = true
		var at: Vector2 = fingers.values()[0]
		if net_down:
			net_x = clampf(at.x, net_half(), side - net_half())
	elif net_down and not on_mouse:
		net_down = false   # every finger gone without a lift (a test, a lost touch)
	phase_left -= delta
	match phase:
		Phase.SWIRL:
			if phase_left <= 0.0:
				phase = Phase.AIR
				phase_left = air
				sfx("tick")
		Phase.AIR:
			if phase_left <= 0.0:
				phase = Phase.AFTER
				phase_left = 0.6
				_since_land = 0.0
		Phase.AFTER:
			_since_land += delta
			if not netted and not _missed and _since_land > num("late", 0.1):
				# It dropped back into the water: missed.
				_missed = true
				out -= num("miss", 0.12)
				judge(0.0)
				pop(Vector2(x_to, water_y() - 10.0), tr("Splash!"), RED)
				sfx("miss")
			if phase_left <= 0.0:
				_next_breach()
	if phase == Phase.AIR:
		cue = tr("Lift!") if phase_left <= num("lift", 0.3) + 0.15 else tr("Under it!")
	else:
		cue = tr("Slide the net")
	return out


func has_autoplay() -> bool:
	return true


## Put the net where it will land, and let go as it drops in.
func autoplay(_delta: float) -> Dictionary:
	var at := Vector2(x_to if phase == Phase.AIR else x_from, water_y())
	if phase == Phase.AIR and _auto_down and phase_left <= num("lift", 0.3) * 0.75:
		_auto_down = false
		return {"touches": [[0, at, false]], "fingers": {}}
	if (phase == Phase.AIR or (phase == Phase.AFTER and _since_land < 0.3)) and not _auto_down:
		return {"fingers": {}}
	if not _auto_down:
		_auto_down = true
		return {"touches": [[0, at, true]], "fingers": {0: at}}
	return {"fingers": {0: at}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := side / 120.0
	var wy := water_y()
	# The boat's side, and the water beside it.
	canvas.draw_rect(Rect2(0, 0, side, 6.0 * kk), Color("5b3a29"))
	canvas.draw_line(Vector2(0, wy), Vector2(side, wy), Color(1, 1, 1, 0.5), 1.0)
	for i in 3:
		var x := fposmod(time * 10.0 * kk + i * 41.0 * kk, side)
		canvas.draw_line(Vector2(x, wy + (6.0 + i * 8.0) * kk), Vector2(x + 10.0 * kk, wy + (6.0 + i * 8.0) * kk), Color(1, 1, 1, 0.12), 1.0)
	# Where it will leap: a swirl in the water.
	if phase == Phase.SWIRL:
		var r := (3.0 + 3.0 * fposmod(time * 2.0, 1.0)) * kk
		ring(canvas, Vector2(x_from, wy + 2.0 * kk), r, Color(WHITE, 0.6), 1.0)
	# Easy: a faint ripple where it will land.
	if num("hint", 0.0) > 0.5 and phase != Phase.AFTER:
		canvas.draw_arc(Vector2(x_to, wy + 1.0 * kk), 4.0 * kk, PI, TAU, 10, Color(WHITE, 0.3), 1.0)
	# The fish, leaping.
	if phase == Phase.AIR:
		var t := air - phase_left
		var p := fish_at(t)
		var ahead := fish_at(t + 0.05)
		_fish(canvas, p, (ahead - p).angle(), kk)
	elif phase == Phase.AFTER and not netted:
		for s in [-1.0, 1.0]:
			canvas.draw_line(Vector2(x_to, wy), Vector2(x_to + s * 5.0 * kk, wy - 6.0 * kk), WHITE, 1.0)
	# The net: its pole from the boat, the hoop in the water or lifted.
	var up := lifted > 0.0 or not net_down
	var hoop_y := wy - (10.0 * kk if up else -3.0 * kk)
	var hoop := Vector2(net_x, hoop_y)
	canvas.draw_line(Vector2(net_x - net_half() * 0.3, 6.0 * kk), hoop + Vector2(-net_half(), 0), POLE, 2.0 * kk)
	canvas.draw_arc(hoop, net_half(), 0.0, PI, 16, Color(WHITE, 0.7), 1.0)
	canvas.draw_line(hoop - Vector2(net_half(), 0), hoop + Vector2(net_half(), 0), POLE, 2.0 * kk)
	if netted and _caught_show > 0.0:
		_fish(canvas, hoop + Vector2(0, 3.0 * kk), 0.0, kk)
	if on_buttons and phase == Phase.AIR and phase_left <= num("lift", 0.3) + 0.15:
		var g := button_glyph(JOY_BUTTON_A)
		if g != null:
			canvas.draw_texture(g, (hoop + Vector2(0, -net_half() - 6.0 * kk) - g.get_size() / 2.0).round())


func _fish(canvas: CanvasItem, at: Vector2, angle: float, kk: float) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := i * TAU / 12.0
		pts.append(at + Vector2(cos(a) * 9.0, sin(a) * 3.5).rotated(angle) * kk)
	canvas.draw_colored_polygon(pts, GOLD)
	var tail := at - Vector2(9.0, 0).rotated(angle) * kk
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-5.0, -3.5).rotated(angle) * kk, tail + Vector2(-5.0, 3.5).rotated(angle) * kk]), GOLD)
	canvas.draw_circle(at + Vector2(6.0, -1.0).rotated(angle) * kk, 1.0 * kk, Color("0e0a14"))
