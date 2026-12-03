extends FightMode
## Cast Length (issue #168, Stick Hero style; chapter 11): a ripple shows
## where the fish is. Hold to pay out line, let go to cast: the lure has to
## land inside the ripple. The middle fills more; short or long drains, and
## the fish moves. Wait too long and it swims off anyway.

const ROD_Y := 0.92    # the rod tip, near the bottom of the box

var length := 0.0      # line paid out so far (pixels up from the rod)
var holding := false
var target := 60.0     # the ripple: distance up from the rod
var target_x := 60.0
var lure := Vector2(-1, -1)   # where the last cast landed (shown briefly)
var _lure_time := 0.0
var _wait := 0.0
var _bot := 0


func rod() -> Vector2:
	return Vector2(side / 2.0, side * ROD_Y)


func radius() -> float:
	return num("radius", 10.0)


## The longest cast: the top of the box.
func max_length() -> float:
	return side * ROD_Y - 6.0


func _start() -> void:
	_new_target()


func _new_target() -> void:
	target = rng.randf_range(side * 0.25, max_length() - radius())
	target_x = side / 2.0
	_wait = 0.0


## Where the ripple is now (it drifts at higher levels).
func ripple() -> Vector2:
	var drift := sin(time * 0.9) * num("drift", 0.0)
	return Vector2(target_x + drift, rod().y - target)


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if pressed and not holding:
		holding = true
		length = 0.0
		sfx("tick")
		return 0.0
	if not pressed and holding:
		return _cast()
	return 0.0


func _cast() -> float:
	holding = false
	var r := ripple()
	lure = Vector2(rod().x, rod().y - length)
	_lure_time = 0.8
	var off := absf(lure.y - r.y)
	var out := 0.0
	if off <= radius():
		var closeness := 1.0 - off / radius()
		out = num("fill", 0.1) * (0.6 + 0.8 * closeness)
		judge(0.5 + 0.5 * closeness)
		pop(r + Vector2(0, -10), tr("Perfect!") if closeness > 0.7 else tr("In!"), GREEN)
		sfx("hit")
	else:
		out = -num("drain", 0.08)
		judge(0.0)
		pop(lure + Vector2(0, -8), tr("Too short") if lure.y > r.y else tr("Too long"), RED)
		sfx("miss")
	_new_target()
	return out


func _step(delta: float, _fingers: Dictionary) -> float:
	_lure_time = maxf(_lure_time - delta, 0.0)
	if holding:
		length += num("speed", 80.0) * delta
		if length >= max_length():
			length = max_length()
			return _cast()
		return 0.0
	_wait += delta
	if _wait > num("patience", 4.0):
		judge(0.0)
		pop(ripple(), tr("It swam off"), RED)
		sfx("miss")
		_new_target()
		return -num("drain", 0.08) * 0.5
	return 0.0


func has_autoplay() -> bool:
	return true


## Holds until the line reaches the ripple (aiming a little past the middle
## for the frame it takes to let go), then lets go.
func autoplay(delta: float) -> Dictionary:
	var at := center()
	if not holding:
		_bot += 1
		if _bot < 20:
			return {}
		_bot = 0
		return {"touches": [[0, at, true]]}
	if length + num("speed", 80.0) * delta >= rod().y - ripple().y:
		return {"touches": [[0, at, false]]}
	return {"fingers": {0: at}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var r := ripple()
	var ripple_size := radius() + sin(time * 4.0) * 1.0
	ring(canvas, r, ripple_size, Color(WHITE, 0.6))
	ring(canvas, r, ripple_size * 0.5, Color(WHITE, 0.35))
	# The fish's shadow under the ripple.
	canvas.draw_circle(r + Vector2(0, 1), 3.0, Color(0, 0, 0, 0.35))
	# The rod and the line paid out.
	var p := rod()
	canvas.draw_line(p + Vector2(0, 6), p, Color("8f563b"), 2.0)
	if holding:
		canvas.draw_line(p, p - Vector2(0, length), GOLD, 1.0)
		canvas.draw_circle(p - Vector2(0, length), 2.0, GOLD)
	if _lure_time > 0.0:
		canvas.draw_circle(lure, 2.0, Color(GOLD, _lure_time / 0.8))
		ring(canvas, lure, 4.0 + (0.8 - _lure_time) * 10.0, Color(WHITE, _lure_time / 0.8))
	# How long until it swims off.
	if not holding:
		progress_arc(canvas, r, radius() + 4.0, 1.0 - _wait / num("patience", 4.0), FAINT, 1.0)
