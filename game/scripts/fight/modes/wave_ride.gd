extends FightMode
## Wave Ride (issue #168, Tiny Wings style; chapter 11): in a storm Sinoi's
## skiff rides the swell while the fish pulls. Two boxes on the left, one
## above the other (Deo's playtest, #177): follow the wave with a finger
## there. The bottom box dives (heavy: faster down the slopes, and it keeps
## the skiff on the water); the top box eases off (light: slower down the
## slopes, easier up them, and it floats in the air). The box to use next
## glows. Fly off a crest and land along the far side's downslope to fill
## the meter; landing against a wave, or slowing to a crawl, drains it.

const SKIFF_X := 0.45
const BOX_W := 26.0
enum { EASE = -1, NONE = 0, DIVE = 1 }

var x := 0.0          # world position of the skiff
var vx := 60.0
var y := 0.0
var vy := 0.0
var air := false
var _airtime := 0.0
var control := NONE
var _holding := false
var _crawling := false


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


## The two boxes on the left: ease off (top) and dive (bottom).
func box(which: int) -> Rect2:
	var half := side / 2.0
	return Rect2(1.0, 1.0 if which == EASE else half + 1.0, BOX_W, half - 2.0)


## Which box a finger is in (a little past the boxes still counts).
func control_at(at: Vector2) -> int:
	if at.x > BOX_W + 8.0:
		return NONE
	return EASE if at.y < side / 2.0 else DIVE


## How heavy the skiff is for a control, on the water or in the air.
static func weight(ctrl: int, in_air: bool) -> float:
	match ctrl:
		DIVE:
			return 2.5 if in_air else 2.4
		EASE:
			return 0.6 if in_air else 0.55
	return 1.0


func touch(_index: int, _position: Vector2, _pressed: bool) -> float:
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	control = NONE
	for f in fingers.values():
		var c := control_at(f)
		if c != NONE:
			control = c
	_holding = control == DIVE
	var out := 0.0
	var g := num("gravity", 220.0)
	if not air:
		var s := slope(x)
		var pull := g * weight(control, false)
		vx += pull * s / sqrt(1.0 + s * s) * delta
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
		cue = tr("Too slow! Dive down the waves.")
	else:
		_crawling = false
		cue = ""
	return out


func has_autoplay() -> bool:
	return true


## The box to use now: dive going downhill, ease off going up; in the air,
## try the rest of the flight both ways and keep whichever lands smoother;
## at a crest that would end in a bad landing, dive to stay down.
func advice() -> int:
	if air:
		var best := NONE
		var best_err := _landing_error(NONE)
		for c in [DIVE, EASE]:
			var err := _landing_error(c)
			if err < best_err - 0.02:
				best = c
				best_err = err
		return best
	if slope(x) > 0.02:
		return DIVE
	if vy_needed(x) > num("gravity", 220.0) and absf(slope(x)) < 0.2:
		var x1 := x + vx / 60.0
		var v1 := (h(x1) - h(x)) * 60.0
		var err := minf(minf(_landing_error(DIVE, 0.0, x1, h(x1), v1), _landing_error(EASE, 0.0, x1, h(x1), v1)), _landing_error(NONE, 0.0, x1, h(x1), v1))
		if err > num("landing", 0.35) * 0.8:
			return DIVE
	return NONE


func autoplay(_delta: float) -> Dictionary:
	var c := advice()
	return {"fingers": {0: box(c).get_center()} if c != NONE else {}}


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
	canvas.draw_colored_polygon(PackedVector2Array([p - d * 7.0 - n * 2.0, p + d * 7.0 - n * 2.0, p + d * 4.0 - n * 5.0, p - d * 5.0 - n * 5.0]), Color("8f563b"))
	canvas.draw_line(p - n * 5.0, p - n * 12.0, WHITE, 1.0)
	FightMode.text(canvas, Vector2(side - 16.0, 6.0), "%d" % int(vx), WHITE if vx >= num("crawl", 40.0) else RED)
	# The two boxes: ease off (top) and dive (bottom). The one to use glows.
	var next := advice()
	for which in [EASE, DIVE]:
		var r := box(which)
		var on: bool = control == which
		var hint: bool = which == next
		canvas.draw_rect(r, Color(0, 0, 0, 0.35 if not on else 0.15))
		var glow := 0.35 + (0.35 + sin(time * 8.0) * 0.25 if hint else 0.0)
		canvas.draw_rect(r, Color(GOLD if hint else WHITE, 1.0 if on else glow), false, 1.0)
		var c := r.get_center()
		var dir := -1.0 if which == EASE else 1.0
		var col := Color(GOLD if hint else WHITE, 0.9 if on or hint else 0.5)
		for k in 2:
			var tip := c + Vector2(0, dir * (2.0 + k * 5.0))
			canvas.draw_line(tip, tip - Vector2(4, dir * 4.0), col, 1.0)
			canvas.draw_line(tip, tip - Vector2(-4, dir * 4.0), col, 1.0)
