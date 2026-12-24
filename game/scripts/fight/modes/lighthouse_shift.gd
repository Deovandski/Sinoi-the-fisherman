extends FightMode
## Lighthouse Keeper Shift (issue #758; Deovandski approved it on 2026-12-13):
## the World Lore's Lighthouse Keeper (Professions.md: "Take care of the
## lighthouse. Pump water into the Fost Stone, Replace Stone, etc."), at
## Forway's lighthouse. The lighthouse stands at the bottom of the box, the
## sea above it, and boats cross it both ways.
##
## - **The glow:** the Fost Stone drinks its water (`thirst`); Pump gives it
##   more (`pump`). Inside the band (`low`..`high`) the beam reaches across
##   the sea; below, it shrinks; above, the drowned stone sputters on and off.
## - **The beam** points where the finger is (or the mouse, or the stick). A
##   boat in the dark loses its bearings, and gets them back in the beam
##   (`recover`); one that's lost `patience` seconds' worth runs on the rocks
##   (the meter drops `crash`). One that crosses the box fills it (`safe`).
## - **The stone wears out** (`life` seconds): it fades, then dims for good
##   and the beam barely reaches. Swap gives a fresh stone, with `swap`
##   seconds of dark while it goes in: best between boats.
##
## Touch: drag in the box for the beam, Pump and Swap under it (one finger
## can do both; two make it easier). A mouse aims with the pointer and
## clicks the buttons. A controller: the stick aims, A pumps, X swaps.

var glow := 0.6
var wear := 0.0
var beam := -PI / 2.0        # where the beam points, up is -PI/2
var boats: Array = []        # {at, speed, dark, gone}
var swapping := 0.0          # seconds left of the swap
var saved := 0
var wrecked := 0
var _next_boat := 0.0
var _pumping := false        # the Pump button lit
var _pad_aim := Vector2.ZERO
var _bot_pump := 0.0
var _brng := RandomNumberGenerator.new()   # the boats, whatever Sinoi does


func _start() -> void:
	_brng.seed = hash("boats|%d" % rng.seed)
	_next_boat = 0.4


func max_fingers() -> int:
	return 2


func stone() -> Vector2:
	return Vector2(side / 2.0, side - 16.0)


## How far the beam reaches now (0 when it's dark).
func reach() -> float:
	if swapping > 0.0:
		return 0.0
	var g := glow
	if wear >= 1.0:
		g = minf(g, num("dim", 0.2))   # a stone dimmed for good
	var lo := num("low", 0.45)
	if g > num("high", 0.8) and fmod(time, 0.5) < 0.25:
		return 0.0                    # drowned: it sputters
	var full := side * 1.15
	return full * clampf(lerpf(0.25, 1.0, g / lo), 0.25, 1.0)


func half_width() -> float:
	return num("width", 0.24)


func lit(at: Vector2) -> bool:
	var off := at - stone()
	if off.length() > reach() or off.length() < 1.0:
		return false
	return absf(angle_difference(beam, off.angle())) <= half_width()


func band_buttons(band: float) -> Dictionary:
	if on_buttons:
		return {}
	var w := floorf(side * 0.4)
	var h := floorf(band - 6.0)
	return {"Pump": Rect2(floorf(side * 0.06), side + 3.0, w, h), "Swap": Rect2(side - floorf(side * 0.06) - w, side + 3.0, w, h)}


func band_label(name: String) -> String:
	return tr("Pump") if name == "Pump" else tr("Swap")


func band_lit(name: String) -> bool:
	return _pumping if name == "Pump" else swapping > 0.0 or wear >= 0.75


func _button_at(at: Vector2) -> String:
	var rects := band_buttons(FightCatalog.box_gap())
	for key in rects:
		if (rects[key] as Rect2).grow(2.0).has_point(at):
			return str(key)
	return ""


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	var b := _button_at(at)
	if b == "Pump":
		_pumping = pressed
		if pressed:
			_pump()
	elif b == "Swap" and pressed:
		_swap()
	return 0.0


func _pump() -> void:
	if swapping > 0.0:
		return
	glow = minf(glow + num("pump", 0.1), 1.0)
	sfx("tick")


func _swap() -> void:
	if swapping > 0.0 or wear < 0.5:
		return   # a fresh stone stays in
	swapping = num("swap", 1.2)
	sfx("tock")


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var lit := []
	for h in hands:
		if h.down and h.at.y > side:   # on Pump or Swap, in the band
			lit.append(JOY_BUTTON_A if h.at.x < side / 2.0 else JOY_BUTTON_X)
	return {"stick": ((hands[0].at - stone()) as Vector2).normalized() if hands[0].at.y <= side else Vector2.ZERO, "lit": lit}


func pad_buttons() -> Array:
	return [JOY_BUTTON_A, JOY_BUTTON_X]


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A:
		_pumping = pressed
		if pressed:
			_pump()
	elif button == JOY_BUTTON_X and pressed:
		_swap()


func pad_axis(stick: Vector2) -> void:
	_pad_aim = stick


## Points the beam at `at`, kept over the sea.
func _aim(at: Vector2) -> void:
	var off := at - stone()
	if off.length() < 2.0:
		return
	beam = clampf(off.angle() if off.angle() < 0.0 else (-PI + 0.2 if off.x < 0.0 else -0.2), -PI + 0.2, -0.2)


func _step(delta: float, fingers: Dictionary) -> float:
	# The beam: a finger in the box, else the mouse, else the stick.
	var aimed := false
	for f in fingers.values():
		if (f as Vector2).y < side:
			_aim(f)
			aimed = true
			break
	if not aimed and on_mouse and hover_at.y >= 0.0 and hover_at.y < side:
		_aim(hover_at)
	if _pad_aim.length() > 0.4:
		beam = clampf(_pad_aim.angle() if _pad_aim.y < 0.0 else beam, -PI + 0.2, -0.2)
	# The stone drinks, wears, and goes in when swapped.
	if swapping > 0.0:
		swapping -= delta
		if swapping <= 0.0:
			swapping = 0.0
			wear = 0.0
			glow = 0.6
			pop(stone() + Vector2(0, -10), tr("Fresh stone"), GREEN)
	else:
		glow = maxf(glow - num("thirst", 0.08) * delta, 0.0)
		wear = minf(wear + delta / num("life", 10.0), 1.0)
	# The boats.
	var out := 0.0
	if time >= _next_boat:
		_launch()
	for b in boats:
		b.at.x += float(b.speed) * delta
		if lit(b.at):
			b.dark = maxf(float(b.dark) - num("recover", 1.0) * delta, 0.0)   # in the light, its crew gets its bearings back
		else:
			b.dark = float(b.dark) + delta
		if float(b.dark) >= num("patience", 2.5):
			b.gone = true
			wrecked += 1
			pop(b.at, tr("On the rocks!"), RED)
			sfx("miss")
			judge(0.0)
			out -= num("crash", 0.2)
		elif (float(b.speed) > 0.0 and b.at.x > side + 6.0) or (float(b.speed) < 0.0 and b.at.x < -6.0):
			b.gone = true
			saved += 1
			pop(Vector2(clampf(b.at.x, 12.0, side - 12.0), b.at.y), tr("Safe!"), GREEN)
			sfx("hit")
			judge(1.0)
			out += num("safe", 0.12)
	boats = boats.filter(func(b): return not bool(b.gone))
	if wear >= 1.0 and swapping <= 0.0:
		cue = tr("The stone has gone dim: swap it")
	elif glow > num("high", 0.8):
		cue = tr("Too much water: it sputters")
	elif glow < num("low", 0.45):
		cue = tr("Pump: the light is weak")
	else:
		cue = tr("Boats home: %d") % saved
	return out


func _launch() -> void:
	var from_left := _brng.randf() < 0.5
	var speed := num("speed", 22.0) * _brng.randf_range(0.8, 1.2)
	var y := _brng.randf_range(side * 0.12, side * 0.62)
	boats.append({"at": Vector2(-4.0 if from_left else side + 4.0, y), "speed": speed if from_left else -speed, "dark": 0.0, "gone": false})
	_next_boat = time + num("every", 3.0) * _brng.randf_range(0.7, 1.3)


func has_autoplay() -> bool:
	return true


## A keeper's habits: pump when the glow sinks under the band's middle,
## swap the stone once it's dim and no boat is close to the rocks, and keep
## the beam on the boat nearest to running aground.
func autoplay(delta: float) -> Dictionary:
	var touches := []
	var rects := band_buttons(FightCatalog.box_gap())
	_bot_pump = maxf(_bot_pump - delta, 0.0)
	var mid := (num("low", 0.45) + num("high", 0.8)) / 2.0
	var worst := 0.0
	for b in boats:
		worst = maxf(worst, float(b.dark) / num("patience", 2.5))
	if swapping <= 0.0 and rects.has("Swap") and (wear >= 1.0 or (wear >= 0.85 and worst < 0.5)):
		var c: Vector2 = (rects["Swap"] as Rect2).get_center()
		touches = [[1, c, true], [1, c, false]]
	elif glow < mid - 0.04 and _bot_pump <= 0.0 and swapping <= 0.0 and rects.has("Pump"):
		_bot_pump = 0.3
		var c: Vector2 = (rects["Pump"] as Rect2).get_center()
		touches = [[1, c, true], [1, c, false]]
	var target := Vector2(side / 2.0, side * 0.3)
	var best := -1.0
	for b in boats:
		var urgency := float(b.dark) / num("patience", 2.5)
		if urgency > best:
			best = urgency
			target = b.at + Vector2(float(b.speed) * 0.2, 0.0)
	var out := {"fingers": {0: target}}   # the beam's finger stays down
	if not touches.is_empty():
		out["touches"] = touches
	return out


func contrast_match() -> Color:
	return GOLD


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var s := stone()
	# The sea's rocks along the bottom, either side of the lighthouse.
	for i in 6:
		var x := 6.0 + i * (side - 12.0) / 5.0
		if absf(x - side / 2.0) < 14.0:
			continue
		canvas.draw_circle(Vector2(x, side - 4.0), 5.0, Color("3a4466"))
	# The beam.
	var r := reach()
	if r > 0.0:
		var pts := PackedVector2Array([s])
		for k in 9:
			pts.append(s + Vector2.from_angle(beam - half_width() + 2.0 * half_width() * k / 8.0) * r)
		canvas.draw_colored_polygon(pts, Color(GOLD, 0.22))
	# The boats, a dark mark over those close to the rocks.
	for b in boats:
		var at: Vector2 = b.at
		var on := lit(at)
		var hull := Color("c0cbdc") if on else Color("5a6988")
		var dir := signf(float(b.speed))
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-9 * dir, -1), at + Vector2(9 * dir, -1), at + Vector2(6 * dir, 4), at + Vector2(-7 * dir, 4)]), hull)
		canvas.draw_line(at + Vector2(0, -1), at + Vector2(0, -11), hull, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(1 * dir, -11), at + Vector2(1 * dir, -3), at + Vector2(7 * dir, -3)]), hull)
		var danger := float(b.dark) / num("patience", 2.5)
		if danger > 0.5:
			canvas.draw_arc(at + Vector2(0, -3), 12.0, -PI / 2.0, -PI / 2.0 + TAU * danger, 16, RED, 1.0)
	# The lighthouse and its stone.
	canvas.draw_rect(Rect2(s.x - 5.0, s.y + 4.0, 10.0, side - s.y - 4.0), Color("eef6fa"))
	canvas.draw_rect(Rect2(s.x - 5.0, s.y + 9.0, 10.0, 3.0), Color("e43b44"))
	canvas.draw_rect(Rect2(s.x - 7.0, s.y - 6.0, 14.0, 10.0), Color("181425"))
	var stone_col := Color("5a6988") if swapping > 0.0 else Color("2ce8f5").lerp(Color("3a4466"), clampf(wear - 0.5, 0.0, 0.5) * 2.0)
	canvas.draw_circle(s, 3.5 + glow * 1.5, stone_col)
	# The glow gauge, up the right side: the band in green.
	var gauge := Rect2(side - 6.0, side * 0.2, 4.0, side * 0.6)
	canvas.draw_rect(gauge, Color("181425"))
	var lo_y := gauge.end.y - gauge.size.y * num("low", 0.45)
	var hi_y := gauge.end.y - gauge.size.y * num("high", 0.8)
	canvas.draw_rect(Rect2(gauge.position.x, hi_y, gauge.size.x, lo_y - hi_y), Color(GREEN, 0.45))
	var gy := gauge.end.y - gauge.size.y * glow
	canvas.draw_rect(Rect2(gauge.position.x - 1.0, gy - 1.0, gauge.size.x + 2.0, 2.0), GOLD)
