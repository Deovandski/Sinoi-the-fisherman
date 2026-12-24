extends FightMode
## Wave Ride (issue #168, Tiny Wings style; chapter 11): in a storm Sinoi's
## skiff rides the swell while the fish pulls. Press the dive box at the
## bottom left (Deo's playtests, #177 and #180) to dive: the skiff gets
## heavy, faster down the slopes, and stays on the water. Let go to fly off
## a crest. The box glows when it's time to dive. Land along the far side's
## downslope to fill the meter; landing against a wave, or slowing to a
## crawl, drains it.
##
## The accelerator (Deovandski, play testing, issue #386: "the accelerator
## button above the bottom button"): a second box above the dive box. Hold
## it on the water to push the skiff faster ('accel', px/s²); it does
## nothing in the air. It glows when the skiff is slow.
##
## On a controller (#592; Deovandski: "Map >> button to RL and \/ to A"),
## L1 held is the accelerator and A held is the dive; the boxes show them.

const SKIFF_X := 0.45
const BOX_W := 26.0
enum { NONE = 0, DIVE = 1, ACCEL = 2 }

var x := 0.0          # world position of the skiff
var vx := 60.0
var y := 0.0
var vy := 0.0
var air := false
var _airtime := 0.0
var control := NONE
var _holding := false
var _crawling := false
var _pad_held := {}   # button -> held (#592)


func h(wx: float) -> float:
	var a := num("swell", 16.0)
	return side * 0.6 + sin(wx * 0.045) * a + sin(wx * 0.017 + 1.0) * a * 0.6


func slope(wx: float) -> float:
	return (h(wx + 0.5) - h(wx - 0.5))


## How hard the skiff must be pulled down to follow the wave's curve here.
func vy_needed(wx: float) -> float:
	var e := 1.0
	return (h(wx + e) + h(wx - e) - 2.0 * h(wx)) / (e * e) * vx * vx


func _start() -> void:
	y = h(x)


## The dive box, bottom left (the ease-off box above it was removed, #180).
func box() -> Rect2:
	var half := side / 2.0
	return Rect2(_box_x(), half + 1.0, BOX_W, half - 2.0)


## The boxes' left edge: on the right for a left hand (#610).
func _box_x() -> float:
	return side - BOX_W - 1.0 if left_handed() else 1.0


## The accelerator, above the dive box (issue #386).
func accel_box() -> Rect2:
	var half := side / 2.0
	return Rect2(_box_x(), 1.0, BOX_W, half - 2.0)


## Whether a finger is on the dive box or the accelerator (a little round
## either still counts; they meet in the middle).
func control_at(at: Vector2) -> int:
	if box().grow(8.0).has_point(at) and at.y >= side / 2.0:
		return DIVE
	if accel_box().grow(8.0).has_point(at):
		return ACCEL
	return NONE


## How heavy the skiff is for a control, on the water or in the air.
static func weight(ctrl: int, in_air: bool) -> float:
	match ctrl:
		DIVE:
			return 2.5 if in_air else 2.4
	return 1.0


func touch(_index: int, _position: Vector2, _pressed: bool) -> float:
	return 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"lit": [JOY_BUTTON_LEFT_SHOULDER if control_at(hands[0].at) == ACCEL else JOY_BUTTON_A] if hands[0].down else []}


func pad_buttons() -> Array:
	return [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	_pad_held[button] = pressed


func _step(delta: float, fingers: Dictionary) -> float:
	control = NONE
	for f in fingers.values():
		var c := control_at(f)
		if c != NONE:
			control = c
	if _pad_held.get(JOY_BUTTON_LEFT_SHOULDER, false):
		control = ACCEL
	if _pad_held.get(JOY_BUTTON_A, false):
		control = DIVE
	_holding = control == DIVE
	var out := 0.0
	var g := num("gravity", 220.0)
	if not air:
		var s := slope(x)
		var pull := g * weight(control, false)
		vx += pull * s / sqrt(1.0 + s * s) * delta
		if control == ACCEL:
			vx += num("accel", 90.0) * delta
		vx -= num("drag", 0.25) * vx * delta
		vx = clampf(vx, 18.0, num("top", 170.0))
		var next_x := x + vx * delta
		var ground_vy := (h(next_x) - h(x)) / delta
		# Off the crest: the wave curves away faster than gravity can pull
		# the skiff after it (holding keeps it down).
		if not _holding and vy_needed(x) > pull and absf(slope(x)) < 0.2:
			air = true
			_airtime = 0.0
			vy = ground_vy
		x = next_x
		y = h(x)
	else:
		vy += g * weight(control, true) * delta
		x += vx * delta
		y += vy * delta
		_airtime += delta
		if y >= h(x):
			air = false
			var land := atan2(vy, vx)
			var ground := atan(slope(x))
			var good := absf(land - ground) < num("landing", 0.35)
			y = h(x)
			if _airtime > 0.15:
				if good:
					out += num("fill", 0.08)
					judge(1.0)
					pop(Vector2(side * SKIFF_X, y - 10.0), tr("Smooth!"), GREEN)
					sfx("hit")
				else:
					vx *= 0.6
					out -= num("drain", 0.08)
					judge(0.0)
					pop(Vector2(side * SKIFF_X, y - 10.0), tr("Splash!"), RED)
					sfx("miss")
	if vx < num("crawl", 40.0):
		if not _crawling:
			_crawling = true
			judge(0.0)
		out -= num("drain", 0.08) * 0.5 * delta
		cue = tr("Too slow! Hold the top box to speed up.")
	else:
		_crawling = false
		cue = ""
	return out


func has_autoplay() -> bool:
	return true


## Whether to dive now: going downhill, yes; in the air, try the rest of
## the flight both ways and keep whichever lands smoother;
## at a crest that would end in a bad landing, dive to stay down.
func advice() -> int:
	if air:
		return DIVE if _landing_error(DIVE) < _landing_error(NONE) - 0.02 else NONE
	if slope(x) > 0.02:
		return DIVE
	if vy_needed(x) > num("gravity", 220.0) and absf(slope(x)) < 0.2:
		var x1 := x + vx / 60.0
		var v1 := (h(x1) - h(x)) * 60.0
		var err := minf(_landing_error(DIVE, 0.0, x1, h(x1), v1), _landing_error(NONE, 0.0, x1, h(x1), v1))
		if err > num("landing", 0.35) * 0.8:
			return DIVE
	return NONE


func autoplay(_delta: float) -> Dictionary:
	var c := advice()
	if c == NONE and not air and slow():
		return {"fingers": {0: accel_box().get_center()}}
	return {"fingers": {0: box().get_center()} if c != NONE else {}}


## True when the skiff could do with the accelerator: slower than half its
## top speed (the accelerator box glows).
func slow() -> bool:
	return vx < maxf(num("crawl", 40.0) * 1.6, num("top", 170.0) * 0.5)


## How far off the wave's angle the skiff lands if it holds (or not) from now on.
func _landing_error(ctrl: int, flown := _airtime, px := x, py := y, pvy := vy) -> float:
	var g := num("gravity", 220.0) * weight(ctrl, true)
	var dt := 1.0 / 60.0
	for i in 240:
		pvy += g * dt
		px += vx * dt
		py += pvy * dt
		if py >= h(px):
			if flown + i * dt < 0.15:
				return 1.0 + absf(atan2(pvy, vx) - atan(slope(px)))
			return absf(atan2(pvy, vx) - atan(slope(px)))
	return INF


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var cam := x - side * SKIFF_X
	var pts := PackedVector2Array()
	for i in 61:
		var sx := side * i / 60.0
		pts.append(Vector2(sx, h(cam + sx)))
	pts.append(Vector2(side, side))
	pts.append(Vector2(0, side))
	canvas.draw_colored_polygon(pts, Color("124e89"))
	canvas.draw_polyline(pts.slice(0, 61), Color("c0cbdc"), 1.0)
	var p := Vector2(side * SKIFF_X, y)
	var a := atan(slope(x)) if not air else atan2(vy, vx)
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	if FightCatalog.land_only(id):
		# Ride the Swell, on a copy of this game: Sinoi's skiff.
		canvas.draw_colored_polygon(PackedVector2Array([p - d * 7.0 - n * 2.0, p + d * 7.0 - n * 2.0, p + d * 4.0 - n * 5.0, p - d * 5.0 - n * 5.0]), Color("8f563b"))
		canvas.draw_line(p - n * 5.0, p - n * 12.0, WHITE, 1.0)
	else:
		_draw_fish(canvas, p - n * 4.0, a)
	FightMode.text(canvas, Vector2(side - 16.0, 6.0), "%d" % int(vx), WHITE if vx >= num("crawl", 40.0) else RED)
	# The dive box, bottom left: it glows when it's time to dive.
	var r := box()
	var on: bool = control == DIVE
	var hint: bool = advice() == DIVE
	canvas.draw_rect(r, Color(0, 0, 0, 0.35 if not on else 0.15))
	var glow := 0.35 + (0.35 + sin(time * 8.0) * 0.25 if hint else 0.0)
	canvas.draw_rect(r, Color(GOLD if hint else WHITE, 1.0 if on else glow), false, 1.0)
	var c := r.get_center()
	var col := Color(GOLD if hint else WHITE, 0.9 if on or hint else 0.5)
	if on_buttons:
		_glyph(canvas, JOY_BUTTON_A, c, col)
	else:
		for k in 2:
			var tip := c + Vector2(0, 2.0 + k * 5.0)
			canvas.draw_line(tip, tip - Vector2(4, 4.0), col, 1.0)
			canvas.draw_line(tip, tip - Vector2(-4, 4.0), col, 1.0)
	# The accelerator above it: two arrows pointing ahead; it glows when slow.
	var ar := accel_box()
	var pushing: bool = control == ACCEL
	var want := not air and slow()
	canvas.draw_rect(ar, Color(0, 0, 0, 0.35 if not pushing else 0.15))
	var aglow := 0.35 + (0.35 + sin(time * 8.0) * 0.25 if want else 0.0)
	canvas.draw_rect(ar, Color(GREEN if want else WHITE, 1.0 if pushing else aglow), false, 1.0)
	var ac := ar.get_center()
	var acol := Color(GREEN if want else WHITE, 0.9 if pushing or want else 0.5)
	if on_buttons:
		_glyph(canvas, JOY_BUTTON_LEFT_SHOULDER, ac, acol)
	else:
		for k in 2:
			var tip := ac + Vector2(-2.0 + k * 5.0, 0)
			canvas.draw_line(tip, tip - Vector2(4.0, 4), acol, 1.0)
			canvas.draw_line(tip, tip - Vector2(4.0, -4), acol, 1.0)


## The hooked fish racing the swell (#1030; it was Sinoi's skiff), with the
## line running back to him.
func _draw_fish(canvas: CanvasItem, at: Vector2, tilt: float) -> void:
	canvas.draw_line(Vector2(0, side * 0.16), at, Color(1, 1, 1, 0.4), 1.0)
	if fish_art != null:
		var s := fish_art.get_size()
		canvas.draw_set_transform(at, tilt)
		canvas.draw_texture_rect(fish_art, Rect2(-s / 2.0, s), false)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var pts := PackedVector2Array()
	for i in 14:
		var u := i * TAU / 14.0
		pts.append(at + Vector2(cos(u) * 9.0, sin(u) * 3.5).rotated(tilt))
	var tail := at + Vector2(-9.0, 0).rotated(tilt)
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-5, -4).rotated(tilt), tail + Vector2(-5, 4).rotated(tilt)]), Color("8b9bb4"))
	canvas.draw_colored_polygon(pts, Color("c0cbdc"))


## The controller's button for a box (#592), in the box's middle.
func _glyph(canvas: CanvasItem, button: int, at: Vector2, tint: Color) -> void:
	var tex := button_glyph(button)
	canvas.draw_texture(tex, (at - tex.get_size() / 2.0).round(), Color(1, 1, 1, maxf(tint.a, 0.6)))
