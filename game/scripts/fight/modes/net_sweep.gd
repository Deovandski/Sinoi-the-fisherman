extends FightMode
## Net Sweep (issue #168, Fruit Ninja style; chapter 11): fish leap out of
## the water. Swipe through them to scoop them into the net; three or more
## in one swipe is a combo. Spiny fish are the ones to avoid: lift your
## finger before the swipe reaches one. A fish that falls back unscooped
## drains a little. Touches count right under the finger.

const FISH_R := 5.0

var fish: Array = []    # {p, v, spiny, done}
var _next := 0.0
var _prev := {}         # finger index -> last position
var _combo := 0
var _bot := Vector2(60, 100)
var _bot_down := false


func max_fingers() -> int:
	return 2


func _launch() -> void:
	var x := rng.randf_range(side * 0.15, side * 0.85)
	var vx := (side / 2.0 - x) * rng.randf_range(0.3, 0.9)
	var vy := -sqrt(2.0 * num("gravity", 160.0) * rng.randf_range(side * 0.45, side * 0.85))
	fish.append({"p": Vector2(x, side + 6.0), "v": Vector2(vx, vy), "spiny": rng.randf() < num("spiny", 0.2), "done": false})


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	_next -= delta
	if _next <= 0.0:
		_next = num("spacing", 0.9)
		for k in (2 if rng.randf() < num("pairs", 0.3) else 1):
			_launch()
	for f in fish:
		f.v.y += num("gravity", 160.0) * delta
		f.p += f.v * delta
		if not f.done and f.v.y > 0.0 and f.p.y > side + 8.0:
			f.done = true
			if not f.spiny:
				out -= num("drain", 0.06) * 0.5
				judge(0.0)
				sfx("miss")
	# Each finger's move this frame is a blade.
	for i in fingers:
		var now: Vector2 = fingers[i]
		if _prev.has(i) and _prev[i].distance_to(now) > 2.0:
			out += _sweep(_prev[i], now)
		_prev[i] = now
	for i in _prev.keys():
		if not fingers.has(i):
			_prev.erase(i)
			_end_swipe()
	fish = fish.filter(func(f): return not f.done)
	return out


## How close the net has to pass to scoop a fish: 30% more forgiving on a
## controller (#600; Deovandski: "On controller, make the fish hit box 30%
## more forgiving"), since a stick isn't as quick as a finger. Not the spiny
## ones: those stay as hard to brush past.
func hit_radius(spiny := false) -> float:
	return (FISH_R + 2.0) * (1.3 if on_buttons and not spiny else 1.0)


func _sweep(a: Vector2, b: Vector2) -> float:
	var out := 0.0
	for f in fish:
		if f.done:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(f.p, a, b)
		if closest.distance_to(f.p) > hit_radius(f.spiny):
			continue
		f.done = true
		if f.spiny:
			out -= num("drain", 0.06) * 1.5
			judge(0.0)
			pop(f.p, tr("Ouch! Spiny!"), RED)
			sfx("miss")
			_combo = 0
		else:
			_combo += 1
			out += num("fill", 0.06)
			judge(1.0)
			sfx("hit")
			if _combo == 3:
				out += num("fill", 0.06)
				pop(f.p, tr("Combo!"), GOLD)
	return out


func _end_swipe() -> void:
	_combo = 0


func touch(index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		_prev[index] = at
		_combo = 0
	else:
		_prev.erase(index)
		_end_swipe()
	return 0.0


func has_autoplay() -> bool:
	return true


## Chases the nearest good fish; lifts the finger and comes back down
## beside it when a spiny one is in the way.
func autoplay(delta: float) -> Dictionary:
	var target: Dictionary = {}
	for f in fish:
		if f.done or f.spiny or f.p.y > side - 4.0 or f.p.y < 4.0:
			continue
		if f.p.y > side * 0.7 and f.v.y < 0.0:
			continue   # still on its way up: it's cut in plain view (#1064)
		if target.is_empty() or f.p.distance_to(_bot) < target.p.distance_to(_bot):
			target = f
	if target.is_empty():
		if _bot_down:
			_bot_down = false
			return {"touches": [[0, _bot, false]]}
		return {}
	var aim: Vector2 = target.p + target.v * delta
	var next := _bot.move_toward(aim, 500.0 * delta)
	for f in fish:
		if f.spiny and not f.done and Geometry2D.get_closest_point_to_segment(f.p, _bot, next).distance_to(f.p) < FISH_R + 6.0:
			# Lift, and come down right beside the fish next time.
			_bot = aim + (aim - f.p).normalized() * 3.0
			if _bot_down:
				_bot_down = false
				return {"touches": [[0, next, false]]}
			return {}
	_bot = next
	if not _bot_down:
		_bot_down = true
		return {"touches": [[0, _bot, true]]}
	return {"fingers": {0: _bot}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	for f in fish:
		var body := Color(RED, 0.9) if f.spiny else Color("c0cbdc")
		var dir: Vector2 = (f.v as Vector2).normalized()
		canvas.draw_circle(f.p, FISH_R, body)
		canvas.draw_colored_polygon(PackedVector2Array([f.p - dir * FISH_R, f.p - dir * (FISH_R + 4.0) + dir.orthogonal() * 3.0, f.p - dir * (FISH_R + 4.0) - dir.orthogonal() * 3.0]), body)
		if f.spiny:
			for k in 5:
				var a := k * TAU / 5.0 + time * 2.0
				canvas.draw_line(f.p + Vector2(cos(a), sin(a)) * FISH_R, f.p + Vector2(cos(a), sin(a)) * (FISH_R + 3.0), RED, 1.0)
	for i in _prev:
		canvas.draw_circle(_prev[i], 2.0, Color(WHITE, 0.6))
