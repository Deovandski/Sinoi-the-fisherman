extends FightMode
## Coral Spiral (issue #168, Helix Jump style; chapter 11): the lure drops
## down a column of coral rings. Slide along the strip at the top to turn
## the rings (Deo's playtest, #177: only the strip turns them, so it's clear
## where the finger goes) so the lure falls through each one's gap. Red (stinging) coral drains the meter when
## the lure lands on it. Three rings in a row without a bounce make a dive
## that breaks through the next ring.
## On a controller, L1 and R1 (held) or the left stick turn the rings (#592;
## Deovandski: "let the left thumbstick left/right movement allow for control").

const BALL_X := 0.5
const BALL_SCREEN_Y := 0.35
const SPACING := 34.0

var offset := 0.0        # how far the rings are turned (wraps at `side`)
var ball_y := 0.0        # world y, grows going down
var vy := 0.0
var rings: Array = []    # {y, gap, reds: [[x, w]], passed}
var streak := 0
var _bot_x := 60.0
var slider: PadSlider
var _pad_held := {}       # button -> held
var _pad_stick := 0.0


var _stuck := 0   # bounces in a row on plain coral

func _start() -> void:
	slider = PadSlider.new(Rect2(4.0, 3.0, side - 8.0, 12.0))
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


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var way: float = hands[0].tilt.x
	return {"lit": [] if absf(way) < 0.2 else [JOY_BUTTON_LEFT_SHOULDER if way < 0.0 else JOY_BUTTON_RIGHT_SHOULDER]}


## A controller (#592): L1 and R1 (held) or the stick left and right.
func pad_buttons() -> Array:
	return [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]


func pad_button(button: int, pressed: bool) -> void:
	_pad_held[button] = pressed


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick.x if absf(stick.x) > 0.2 else 0.0


## -1 to 1: how hard a controller steers left or right right now.
func _pad_way() -> float:
	var way := _pad_stick
	if _pad_held.get(JOY_BUTTON_LEFT_SHOULDER, false):
		way -= 1.0
	if _pad_held.get(JOY_BUTTON_RIGHT_SHOULDER, false):
		way += 1.0
	return clampf(way, -1.0, 1.0)


func touch(index: int, at: Vector2, pressed: bool) -> float:
	slider.touch(index, at, pressed)
	return 0.0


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
	if slider.step(fingers):
		offset = fposmod(offset + slider.moved * num("turn", 1.0), side)
	# A controller turns the rings like a drag along the strip (#592): about a
	# box's width a second, held all the way.
	offset = fposmod(offset + _pad_way() * side * 0.9 * delta * num("turn", 1.0), side)
	slider.turn = offset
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
## Slides along the strip to turn the next ring's gap under the lure.
func autoplay(_delta: float) -> Dictionary:
	var target_offset := offset
	for ring in rings:
		if not ring.passed and ring.y >= ball_y:
			target_offset = fposmod(side * BALL_X - float(ring.gap), side)
			break
	var diff := fposmod(target_offset - offset + side / 2.0, side) - side / 2.0
	if slider.grabbed < 0 or _bot_x < slider.rect.position.x + 10.0 or _bot_x > slider.rect.end.x - 10.0:
		# (Re)place the finger in the middle of the strip.
		_bot_x = slider.rect.get_center().x
		var at := slider.point(_bot_x)
		if slider.grabbed >= 0:
			return {"touches": [[0, at, false]]}
		return {"touches": [[0, at, true]]}
	if absf(diff) >= 0.5:
		_bot_x += clampf(diff, -3.0, 3.0) / num("turn", 1.0)
	return {"fingers": {0: slider.point(_bot_x)}}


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
	slider.draw(canvas, GOLD, false)
	var bp := Vector2(side * BALL_X, ball_y - cam)
	canvas.draw_line(Vector2(bp.x, 0), bp, Color(1, 1, 1, 0.35), 1.0)
	canvas.draw_circle(bp, 3.0, GOLD if streak < 3 else Color("fe5b59"))
	if streak >= 3:
		ring(canvas, bp, 5.0 + sin(time * 20.0), Color("feae34"))


## The touch standard (#333): the finger belongs on the slider.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	return aim_rect(at, slider.rect)
