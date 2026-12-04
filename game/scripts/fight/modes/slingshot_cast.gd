extends FightMode
## Slingshot Cast (issue #168, Angry Birds style; chapter 11): press, drag
## back and let go. How far and which way you pulled sets where the lure
## lands, and the wind (the arrow at the top) pushes it sideways. Landing
## near the fish fills the meter; a wide miss drains it. Wait too long and
## the fish moves on.

const ANCHOR_Y := 0.62
const FLIGHT := 0.55   # seconds in the air

var target := Vector2(60, 30)
var wind := 0.0        # sideways push for this cast (pixels at landing)
var pulling := false
var pull_from := Vector2.ZERO
var pull := Vector2.ZERO
var flying := false
var _flight := 0.0
var _land := Vector2.ZERO
var _wait := 0.0
var _bot: Array = []
var _bot_rest := 0.0


func anchor() -> Vector2:
	return Vector2(side / 2.0, side * ANCHOR_Y)


func max_pull() -> float:
	return side * 0.4


## Where a pull lands (before the wind): straight out the other way.
func landing(p: Vector2) -> Vector2:
	return anchor() - p * num("reach", 1.6) + Vector2(wind, 0)


func _start() -> void:
	_new_target()


## The farthest a full pull throws.
func max_reach() -> float:
	return max_pull() * num("reach", 1.6)


func _new_target() -> void:
	var w := num("wind", 10.0)
	wind = rng.randf_range(-w, w)
	# Only where a pull can reach, wind included (#180: corner targets were
	# out of reach, so the lure fell short "still on its way").
	for k in 30:
		target = Vector2(rng.randf_range(side * 0.15, side * 0.85), rng.randf_range(side * 0.08, side * 0.4))
		if (target - Vector2(wind, 0)).distance_to(anchor()) <= max_reach() * 0.85:
			break
	_wait = 0.0


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if flying:
		return 0.0
	if pressed and not pulling:
		pulling = true
		pull_from = at
		pull = Vector2.ZERO
	elif not pressed and pulling:
		pulling = false
		if pull.length() < 6.0:
			return 0.0
		flying = true
		_flight = 0.0
		_land = landing(pull)
		sfx("tock")
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	if pulling and fingers.has(0):
		pull = ((fingers[0] as Vector2) - pull_from).limit_length(max_pull())
	if flying:
		_flight += delta
		if _flight >= FLIGHT:
			flying = false
			return _score()
		return 0.0
	if not pulling:
		_wait += delta
		if _wait > num("patience", 5.0):
			judge(0.0)
			pop(target, tr("It swam off"), RED)
			sfx("miss")
			_new_target()
			return -num("drain", 0.08) * 0.5
	return 0.0


func _score() -> float:
	var off := _land.distance_to(target)
	var r := num("radius", 12.0)
	var out := 0.0
	if off <= r:
		var closeness := 1.0 - off / r
		out = num("fill", 0.12) * (0.6 + 0.8 * closeness)
		judge(0.5 + 0.5 * closeness)
		pop(target + Vector2(0, -10), tr("Perfect!") if closeness > 0.7 else tr("In!"), GREEN)
		sfx("hit")
	else:
		out = -num("drain", 0.08)
		judge(0.0)
		pop(_land + Vector2(0, -8), tr("Missed"), RED)
		sfx("miss")
	_new_target()
	return out


func has_autoplay() -> bool:
	return true


## Works out the pull that lands on the fish (wind included), then drags it
## out over a few frames and lets go.
func autoplay(delta: float) -> Dictionary:
	if not _bot.is_empty():
		var s: Array = _bot.pop_front()
		return {"touches": [s]} if s.size() == 3 else {"fingers": {0: s[0]}}
	if flying or pulling:
		return {}
	_bot_rest += delta
	if _bot_rest < 0.4:
		return {}
	_bot_rest = 0.0
	var want := (anchor() + Vector2(wind, 0) - target) / num("reach", 1.6)
	var from := Vector2(side / 2.0, side * 0.5)
	_bot = [[0, from, true]]
	for k in range(1, 7):
		_bot.append([from + want * k / 6.0])
	_bot.append([0, from + want, false])
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var r := num("radius", 12.0)
	ring(canvas, target, r, Color(WHITE, 0.5))
	canvas.draw_circle(target, 3.0, Color(0, 0, 0, 0.35))
	progress_arc(canvas, target, r + 3.0, 1.0 - _wait / num("patience", 5.0), FAINT, 1.0)
	# The wind, top left: an arrow as long as its push.
	var w0 := Vector2(side / 2.0, 6.0)
	canvas.draw_line(w0, w0 + Vector2(wind, 0), Color(WHITE, 0.7), 1.0)
	if absf(wind) > 1.0:
		var tip := w0 + Vector2(wind, 0)
		var back := -signf(wind) * 3.0
		canvas.draw_line(tip, tip + Vector2(back, -2), Color(WHITE, 0.7), 1.0)
		canvas.draw_line(tip, tip + Vector2(back, 2), Color(WHITE, 0.7), 1.0)
	# The rod and the band.
	var a := anchor()
	canvas.draw_line(a + Vector2(-6, 10), a, Color("8f563b"), 2.0)
	canvas.draw_line(a + Vector2(6, 10), a, Color("8f563b"), 2.0)
	if pulling:
		var hand := a + pull
		canvas.draw_line(a + Vector2(-5, 0), hand, Color(GOLD, 0.8), 1.0)
		canvas.draw_line(a + Vector2(5, 0), hand, Color(GOLD, 0.8), 1.0)
		canvas.draw_circle(hand, 2.5, GOLD)
		# Only the start of the way it will go: the rest is the skill.
		var dir := -pull.normalized()
		canvas.draw_line(a, a + dir * minf(pull.length(), 14.0), FAINT, 1.0)
	if flying:
		var t := _flight / FLIGHT
		var p := a.lerp(_land, t)
		var height := sin(t * PI) * 5.0
		canvas.draw_circle(p + Vector2(0, 3), 1.5, Color(0, 0, 0, 0.3))
		canvas.draw_circle(p - Vector2(0, height), 1.5 + height * 0.3, GOLD)
