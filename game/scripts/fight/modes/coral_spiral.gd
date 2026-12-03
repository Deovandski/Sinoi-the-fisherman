extends FightMode
## Coral Spiral (issue #168, Helix Jump style; chapter 11): the lure drops
## down a column of coral rings. Drag sideways to turn the rings so the lure
## falls through each one's gap. Red (stinging) coral drains the meter when
## the lure lands on it. Three rings in a row without a bounce make a dive
## that breaks through the next ring.

const BALL_X := 0.5
const BALL_SCREEN_Y := 0.35
const SPACING := 34.0

var offset := 0.0        # how far the rings are turned (wraps at `side`)
var ball_y := 0.0        # world y, grows going down
var vy := 0.0
var rings: Array = []    # {y, gap, reds: [[x, w]], passed}
var streak := 0
var _last_finger := Vector2.INF
var _bot_x := 60.0


var _stuck := 0   # bounces in a row on plain coral

func _start() -> void:
	for i in 6:
		_add_ring()
	ball_y = rings[0].y - 20.0


func _add_ring() -> void:
	var y: float = (rings[-1].y + SPACING) if not rings.is_empty() else 30.0
	var reds := []
	if rng.randf() < num("red", 0.5):
		for k in rng.randi_range(1, 2):
			reds.append([rng.randf_range(0, side), num("red_w", 18.0)])
	rings.append({"y": y, "gap": rng.randf_range(0, side), "reds": reds, "passed": false})


func gap_w() -> float:
	return num("gap", 30.0)


## Whether strip position `x` (before turning) is open, red, or solid.
func _at(ring: Dictionary, screen_x: float) -> String:
	var x := fposmod(screen_x - offset, side)
	var d := fposmod(x - float(ring.gap) + gap_w() / 2.0, side)
	if d < gap_w():
		return "gap"
	for r in ring.reds:
		var e := fposmod(x - float(r[0]), side)
		if e < float(r[1]):
			return "red"
	return "solid"


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	if not fingers.is_empty():
		var f: Vector2 = fingers.values()[0]
		if _last_finger != Vector2.INF:
			offset = fposmod(offset + (f.x - _last_finger.x) * num("turn", 1.0), side)
		_last_finger = f
	else:
		_last_finger = Vector2.INF
	vy = minf(vy + num("gravity", 260.0) * delta, 160.0)
	var next_y := ball_y + vy * delta
	var bx := side * BALL_X
	for ring in rings:
		if ring.passed or not (ball_y <= ring.y and next_y >= ring.y):
			continue
		var what := _at(ring, bx)
		if what == "gap" or streak >= 3:
			ring.passed = true
			_stuck = 0
			if what != "gap":
				pop(Vector2(bx, side * BALL_SCREEN_Y), tr("Dive!"), GOLD)
				streak = 0
			else:
				streak += 1
			out += num("fill", 0.06)
			judge(1.0)
			sfx("hit")
		else:
			next_y = ring.y - 0.1
			vy = -num("bounce", 120.0)
			streak = 0
			if what == "red":
				out -= num("drain", 0.1)
				judge(0.0)
				pop(Vector2(bx, side * BALL_SCREEN_Y), tr("Ouch!"), RED)
				sfx("miss")
			else:
				sfx("tock")
				_stuck += 1
				if _stuck >= 4:
					# Bouncing on the same coral: the fish is getting away.
					_stuck = 0
					out -= num("drain", 0.1) * 0.5
					judge(0.0)
					pop(Vector2(bx, side * BALL_SCREEN_Y), tr("Turn the coral!"), RED)
		break
	ball_y = next_y
	while rings[-1].y < ball_y + side:
		_add_ring()
	rings = rings.filter(func(r): return r.y > ball_y - side)
	return out


func has_autoplay() -> bool:
	return true


## Drags the next ring's gap under the lure, steering clear of red.
func autoplay(_delta: float) -> Dictionary:
	var target_offset := offset
	for ring in rings:
		if not ring.passed and ring.y >= ball_y:
			target_offset = fposmod(side * BALL_X - float(ring.gap), side)
			break
	var diff := fposmod(target_offset - offset + side / 2.0, side) - side / 2.0
	var step := clampf(diff, -3.0, 3.0)
	if absf(diff) < 0.5:
		_bot_x = side / 2.0
		return {}
	if _last_finger == Vector2.INF:
		_bot_x = side / 2.0
		return {"fingers": {0: Vector2(_bot_x, side * 0.8)}}
	_bot_x = _last_finger.x + step / num("turn", 1.0)
	return {"fingers": {0: Vector2(_bot_x, side * 0.8)}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var cam := ball_y - side * BALL_SCREEN_Y
	canvas.draw_rect(Rect2(side * 0.5 - 2.0, 0, 4.0, side), Color(1, 1, 1, 0.05))
	for ring in rings:
		var y: float = ring.y - cam
		if y < -4.0 or y > side + 4.0:
			continue
		var x := 0.0
		while x < side:
			var what := _at(ring, x)
			if what != "gap":
				canvas.draw_rect(Rect2(x, y, 2.0, 4.0), Color("f6757a") if what == "red" else Color("e8b796") if int(x) % 6 < 3 else Color("c28569"))
			x += 2.0
	var bp := Vector2(side * BALL_X, ball_y - cam)
	canvas.draw_line(Vector2(bp.x, 0), bp, Color(1, 1, 1, 0.35), 1.0)
	canvas.draw_circle(bp, 3.0, GOLD if streak < 3 else Color("fe5b59"))
	if streak >= 3:
		ring(canvas, bp, 5.0 + sin(time * 20.0), Color("feae34"))
