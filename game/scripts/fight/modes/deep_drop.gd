extends FightMode
## Deep Drop (issue #168, Ridiculous Fishing's dive; chapter 11): the lure
## sinks through the box; slide the slider at the bottom left and right to
## steer it around the fish and jellies coming up (Deo's playtest, #177:
## only the slider steers, so it's clear where the finger goes). The deeper
## it gets without a bump, the better the fish: every few metres fills the
## meter, a bump drains it. On a controller, L1 and R1 (held) or the stick
## move the slider (#592).

const LURE_Y := 0.3

var lure_x := 60.0
var depth := 0.0
var things: Array = []   # {x, y, vx, r, jelly}
var _next_mark := 10.0
var _spawn := 0.0
var _hurt := 0.0
var slider: PadSlider
var _pad_held := {}       # button -> held
var _pad_stick := 0.0


func _start() -> void:
	lure_x = side / 2.0
	slider = PadSlider.new(Rect2(4.0, side - 15.0, side - 8.0, 12.0))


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


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var way := _pad_way()
	if way != 0.0:
		# The whole slider in about 0.8 s, held all the way.
		slider.value = clampf(slider.value + way * 1.25 * delta, 0.0, 1.0)
	if slider.step(fingers) or way != 0.0:
		lure_x = move_toward(lure_x, clampf(slider.x(), 4.0, side - 4.0), delta * num("steer", 140.0))
	var sink := num("sink", 30.0)
	depth += sink * delta / 10.0
	_spawn -= delta
	if _spawn <= 0.0:
		var jelly := rng.randf() < 0.3
		var from_left := rng.randf() < 0.5
		things.append({"x": -8.0 if from_left else side + 8.0, "y": side + 6.0, "vx": rng.randf_range(10, num("swim", 30.0)) * (1.0 if from_left else -1.0) * (0.3 if jelly else 1.0), "r": 4.0 if jelly else rng.randf_range(4.0, 7.0), "jelly": jelly})
		_spawn = num("spacing", 0.6)
	for t in things:
		t.y -= sink * delta
		t.x += t.vx * delta
	_hurt = maxf(_hurt - delta, 0.0)
	var lp := Vector2(lure_x, side * LURE_Y)
	for t in things:
		if _hurt <= 0.0 and lp.distance_to(Vector2(t.x, t.y)) < t.r + 2.5:
			_hurt = 0.7
			out -= num("drain", 0.1)
			judge(0.0)
			pop(lp, tr("Bump!"), RED)
			sfx("miss")
	things = things.filter(func(t): return t.y > -10.0 and t.x > -20.0 and t.x < side + 20.0)
	if depth >= _next_mark:
		_next_mark += num("mark", 4.0)
		if _hurt <= 0.0:
			out += num("fill", 0.06)
			judge(1.0)
			pop(lp + Vector2(10, 0), tr("%d m") % int(depth), GREEN)
			sfx("hit")
	return out


func has_autoplay() -> bool:
	return true


## Steer to the x farthest from anything about to reach the lure.
func autoplay(_delta: float) -> Dictionary:
	var at := slider.point(_safest_x())
	if slider.grabbed < 0:
		return {"touches": [[0, at, true]]}
	return {"fingers": {0: at}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# Darker as it goes deeper.
	canvas.draw_rect(Rect2(0, 0, side, side), Color(0, 0, 0, clampf(depth / 200.0, 0.0, 0.5)))
	for k in 8:
		var y := fposmod(-time * num("sink", 30.0) + k * 17.0, side)
		canvas.draw_line(Vector2(k * 15.0 + 4.0, y), Vector2(k * 15.0 + 4.0, y + 3.0), Color(1, 1, 1, 0.1), 1.0)
	for t in things:
		var p := Vector2(t.x, t.y)
		if t.jelly:
			canvas.draw_circle(p, t.r, Color("b55088"))
			for k in 3:
				canvas.draw_line(p + Vector2(-2 + k * 2, 2), p + Vector2(-2 + k * 2, 7 + sin(time * 6 + k) * 1.5), Color("f6757a"), 1.0)
		else:
			var dir := signf(t.vx)
			canvas.draw_circle(p, t.r * 0.8, Color("8b9bb4"))
			canvas.draw_colored_polygon(PackedVector2Array([p - Vector2(dir * t.r * 0.7, 0), p - Vector2(dir * t.r * 1.4, -3), p - Vector2(dir * t.r * 1.4, 3)]), Color("5a6988"))
	var lp := Vector2(lure_x, side * LURE_Y)
	if hero == null:   # a land game's Sinoi isn't on a line (issue #262)
		canvas.draw_line(Vector2(lure_x, 0), lp, Color(1, 1, 1, 0.5), 1.0)
	var c := GOLD if _hurt <= 0.0 or fmod(time, 0.15) < 0.08 else RED
	if not draw_hero(canvas, lp + Vector2(0, 3), false, _hurt > 0.0 and fmod(time, 0.15) >= 0.08):
		canvas.draw_circle(lp, 2.5, c)
		canvas.draw_arc(lp + Vector2(0, 3), 2.0, 0.0, PI, 6, WHITE, 1.0)
	FightMode.text(canvas, Vector2(side - 14.0, 6.0), tr("%d m") % int(depth), WHITE)
	slider.draw(canvas, GOLD)


## The touch standard (#333): first onto the slider; then, while something
## is about to hit the lure, towards the safest spot.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	if slider.grabbed < 0:
		return aim_rect(at, slider.rect)
	if not _threatened():
		return {"ok": true, "to": at}
	var to := slider.point(_safest_x())
	return {"ok": absf(at.x - to.x) <= 8.0, "to": to}


## True when something will reach the lure where it is now.
func _threatened() -> bool:
	var ly := side * LURE_Y
	for t in things:
		if t.y > ly - 6.0 and t.y < ly + 40.0:
			var eta: float = (t.y - ly) / maxf(num("sink", 30.0), 1.0)
			if absf(t.x + t.vx * eta - lure_x) < t.r + 6.0:
				return true
	return false


## The x farthest from anything about to reach the lure.
func _safest_x() -> float:
	var ly := side * LURE_Y
	var best := lure_x
	var best_score := -INF
	for i in 17:
		var x := 6.0 + (side - 12.0) * i / 16.0
		var score := -absf(x - lure_x) * 0.05
		for t in things:
			if t.y > ly - 6.0 and t.y < ly + 40.0:
				var eta: float = (t.y - ly) / maxf(num("sink", 30.0), 1.0)
				var tx: float = t.x + t.vx * eta
				score -= 30.0 / maxf(absf(x - tx) - t.r, 1.0)
		if score > best_score:
			best_score = score
			best = x
	return best
