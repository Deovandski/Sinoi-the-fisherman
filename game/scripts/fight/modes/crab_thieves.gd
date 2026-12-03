extends FightMode
## Crab Thieves (issue #168, Deo's WhackAMole; chapter 11): crabs pop out
## of the holes around the bait box. Tap each one before it grabs the bait.
## A crab tapped fills the meter; one that gets away with bait drains it,
## and so does tapping an empty hole. Up to two fingers, touched right
## under the finger.

const HOLES := 6

var crabs: Array = []   # {hole, up (seconds left), done}
var _next := 0.5


func max_fingers() -> int:
	return 2


func hole(i: int) -> Vector2:
	var a := -PI / 2.0 + i * TAU / HOLES
	return center() + Vector2(cos(a) * side * 0.36, sin(a) * side * 0.34)


func _busy(i: int) -> bool:
	for c in crabs:
		if c.hole == i and not c.done:
			return true
	return false


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	_next -= delta
	if _next <= 0.0:
		_next = num("spacing", 0.9) * rng.randf_range(0.7, 1.3)
		var i := rng.randi_range(0, HOLES - 1)
		if not _busy(i):
			crabs.append({"hole": i, "up": num("up", 1.2), "done": false, "t": 0.0})
	for c in crabs:
		c.t += delta
		if c.done:
			continue
		c.up -= delta
		if c.up <= 0.0:
			c.done = true
			out -= num("drain", 0.08)
			judge(0.0)
			pop(hole(c.hole), tr("Bait stolen!"), RED)
			sfx("miss")
	crabs = crabs.filter(func(c): return not c.done)
	return out


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	for c in crabs:
		if not c.done and at.distance_to(hole(c.hole)) <= num("reach", 12.0):
			c.done = true
			c.up = 0.0
			judge(1.0)
			pop(hole(c.hole) + Vector2(0, -10), tr("Bonk!"), GREEN)
			sfx("hit")
			return num("fill", 0.07)
	judge(0.0)
	sfx("miss")
	return -num("drain", 0.08) * 0.4


func has_autoplay() -> bool:
	return true


## Taps a crab once it has been up a moment (a person's reaction).
func autoplay(_delta: float) -> Dictionary:
	for c in crabs:
		if not c.done and c.t > 0.25:
			var at := hole(c.hole)
			return {"touches": [[0, at, true], [0, at, false]]}
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The bait box in the middle.
	var c := center()
	canvas.draw_rect(Rect2(c - Vector2(10, 7), Vector2(20, 14)), Color("8f563b"))
	canvas.draw_rect(Rect2(c - Vector2(10, 7), Vector2(20, 3)), Color("b86f50"))
	for i in HOLES:
		var h := hole(i)
		canvas.draw_circle(h, 7.0, Color(0, 0, 0, 0.4))
	for crab in crabs:
		if crab.done:
			continue
		var h := hole(crab.hole)
		var rise := clampf(crab.t / 0.15, 0.0, 1.0)
		var body := h + Vector2(0, -2.0 * rise)
		canvas.draw_circle(body, 4.0 + rise, Color("e43b44"))
		for s in [-1.0, 1.0]:
			canvas.draw_circle(body + Vector2(6.0 * s, -2.0), 2.0, Color("e43b44"))
			canvas.draw_line(body + Vector2(3.0 * s, -3.0), body + Vector2(2.0 * s, -6.0), WHITE, 1.0)
		# How long until it grabs the bait.
		progress_arc(canvas, h, 9.0, crab.up / num("up", 1.2), FAINT, 1.0)
