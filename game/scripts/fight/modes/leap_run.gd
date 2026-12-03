extends FightMode
## Leap Run (issue #168, Flappy Bird style; chapter 11): the hooked fish
## swims upstream through gaps between rocks. Tap anywhere and it kicks up;
## let it be and it sinks. The `hold` tuning turns it into the hold-to-rise
## variant (Jetpack Joyride style): hold to swim up, let go to sink.
##
## A gap passed fills the meter. Touching a rock drains it and the fish
## wobbles for a moment; there's no game over, the fish swims on.

const FISH_X := 0.3     # where the fish swims, as a share of the box width
const RADIUS := 4.0
const ROCK_W := 12.0

var fish_y := 60.0
var vy := 0.0
var rocks: Array = []    # {x, gap_y, passed, hit}
var _spawn := 0.0
var _hurt := 0.0
var _holding := false
var _bot_down := false


func _start() -> void:
	fish_y = side / 2.0
	vy = 0.0
	_spawn = 0.6


func holds() -> bool:
	return bool(tuning.get("hold", false))


## How high one kick lifts the fish (tuned to stay under the gap).
func rise() -> float:
	return pow(num("kick", 90.0), 2.0) / (2.0 * num("gravity", 210.0))


func gap_size() -> float:
	return num("gap", 40.0)


func touch(_index: int, _position: Vector2, pressed: bool) -> float:
	_holding = pressed
	if pressed and not holds():
		vy = -num("kick", 90.0)
		sfx("tick")
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	if holds():
		_holding = not fingers.is_empty()
		vy += (-num("thrust", 420.0) if _holding else num("gravity", 210.0)) * delta
		vy = clampf(vy, -num("kick", 90.0), num("kick", 90.0) * 1.3)
	else:
		vy += num("gravity", 210.0) * delta
	fish_y += vy * delta
	if fish_y < RADIUS:
		fish_y = RADIUS
		vy = 0.0
	if fish_y > side - RADIUS:
		fish_y = side - RADIUS
		vy = -num("kick", 90.0) * 0.6
		out -= num("drain", 0.1) * 0.5
		judge(0.0, 0.5)
		pop(Vector2(side * FISH_X, side - 12.0), tr("Bump!"), RED)
	_hurt = maxf(_hurt - delta, 0.0)
	# Rocks drift in from the right.
	_spawn -= delta
	if _spawn <= 0.0:
		var margin := gap_size() / 2.0 + 6.0
		var last_y: float = rocks[-1].gap_y if not rocks.is_empty() else side / 2.0
		var reach := num("vary", 0.6) * (side - 2.0 * margin)
		var y := clampf(last_y + rng.randf_range(-reach, reach), margin, side - margin)
		rocks.append({"x": side + ROCK_W, "gap_y": y, "passed": false, "hit": false})
		_spawn = num("spacing", 1.6)
	var fx := side * FISH_X
	for r in rocks:
		r.x -= num("speed", 48.0) * delta
		var over: bool = absf(r.x - fx) < ROCK_W / 2.0 + RADIUS - 1.0
		var outside: bool = absf(fish_y - r.gap_y) > gap_size() / 2.0 - RADIUS + 1.0
		if over and outside and not r.hit and _hurt <= 0.0:
			r.hit = true
			_hurt = 0.6
			out -= num("drain", 0.1)
			judge(0.0)
			sfx("miss")
			pop(Vector2(fx, fish_y), tr("Ouch!"), RED)
		if not r.passed and r.x + ROCK_W / 2.0 < fx - RADIUS:
			r.passed = true
			if not r.hit:
				out += num("fill", 0.09)
				judge(1.0)
				sfx("hit")
				pop(Vector2(fx, r.gap_y), "+", GREEN)
	rocks = rocks.filter(func(r): return r.x > -ROCK_W)
	cue = tr("Hold to swim up!") if holds() and fingers.is_empty() and fish_y > side * 0.7 else ""
	return out


## The fish aims for the middle of the next gap.
func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	var target := side / 2.0
	for r in rocks:
		if r.x + ROCK_W / 2.0 >= side * FISH_X - RADIUS:
			target = r.gap_y
			break
	if holds():
		var up := fish_y > target - 2.0 and vy > -num("kick", 90.0) * 0.4
		return {"fingers": {0: center()} if up else {}}
	var touches := []
	if _bot_down:
		touches.append([0, center(), false])
		_bot_down = false
	elif fish_y > target + rise() / 2.0 and vy > 0.0:
		touches.append([0, center(), true])
		_bot_down = true
	return {"touches": touches}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The stream: a few current lines sliding left.
	for i in 6:
		var y := side * (0.12 + 0.15 * i)
		var x := fposmod(-time * num("speed", 48.0) * 0.6 + i * 37.0, side + 30.0) - 15.0
		canvas.draw_line(Vector2(x, y), Vector2(x + 12.0, y), Color(1, 1, 1, 0.08), 1.0)
	for r in rocks:
		var half := gap_size() / 2.0
		var top := Rect2(r.x - ROCK_W / 2.0, 0.0, ROCK_W, r.gap_y - half)
		var bottom := Rect2(r.x - ROCK_W / 2.0, r.gap_y + half, ROCK_W, side - r.gap_y - half)
		for rect in [top, bottom]:
			canvas.draw_rect(rect, Color("5a6988"))
			canvas.draw_rect(rect, Color("3a4466"), false, 1.0)
		canvas.draw_rect(Rect2(top.position.x, top.end.y - 3.0, ROCK_W, 3.0), Color("8b9bb4"))
		canvas.draw_rect(Rect2(bottom.position.x, bottom.position.y, ROCK_W, 3.0), Color("8b9bb4"))
	var fx := side * FISH_X
	var tilt := clampf(vy / 200.0, -0.6, 0.6)
	var body := Color("feae34") if _hurt <= 0.0 or fmod(time, 0.15) < 0.08 else Color(RED, 0.6)
	var dir := Vector2(cos(tilt), sin(tilt))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(fx, fish_y) - dir * 4.0, Vector2(fx, fish_y) - dir * 8.0 + Vector2(0, -3), Vector2(fx, fish_y) - dir * 8.0 + Vector2(0, 3)]), body.darkened(0.2))
	canvas.draw_circle(Vector2(fx, fish_y), RADIUS, body)
	canvas.draw_circle(Vector2(fx, fish_y) + dir * 2.0 + Vector2(0, -1), 0.8, Color("181425"))
