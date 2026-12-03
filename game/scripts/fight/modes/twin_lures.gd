extends FightMode
## Twin Lures (issue #168, Duet style; chapter 11): two lures on one ring at
## the bottom of the box. Press the left half to turn the ring one way and
## the right half to turn it the other; neither lure may touch the debris
## drifting down. Each piece that goes by fills the meter, a hit drains it.

const RING_Y := 0.78

var angle := 0.0
var debris: Array = []   # {x, y, w, h, vx, hit, done}
var _spawn := 0.0
var _hurt := 0.0
var _think := 0
var _plan := 0.0
var _plan_left := 0.0


func max_fingers() -> int:
	return 2


func radius() -> float:
	return num("radius", 20.0)


func lures() -> Array:
	var c := Vector2(side / 2.0, side * RING_Y)
	return [c + Vector2(cos(angle), sin(angle)) * radius(), c - Vector2(cos(angle), sin(angle)) * radius()]


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var turn := 0.0
	for p in fingers.values():
		turn += -1.0 if p.x < side / 2.0 else 1.0
	angle += clampf(turn, -1.0, 1.0) * num("spin", 3.2) * delta
	_spawn -= delta
	if _spawn <= 0.0:
		var w := rng.randf_range(10.0, num("width", 30.0))
		var x: float = [rng.randf_range(0, side / 2.0 - w), side / 2.0 - w / 2.0, rng.randf_range(side / 2.0, side - w)][rng.randi_range(0, 2)]
		debris.append({"x": x, "y": -8.0, "w": w, "h": 6.0, "vx": (rng.randf_range(-10, 10) if difficulty > 0.5 else 0.0), "hit": false, "done": false})
		_spawn = num("spacing", 1.2)
	_hurt = maxf(_hurt - delta, 0.0)
	for d in debris:
		d.y += num("speed", 40.0) * delta
		d.x = clampf(d.x + d.vx * delta, 0.0, side - d.w)
		var rect := Rect2(d.x, d.y, d.w, d.h).grow(2.5)
		for l in lures():
			if not d.hit and rect.has_point(l):
				d.hit = true
				_hurt = 0.4
				out -= num("drain", 0.1)
				judge(0.0)
				pop(l, tr("Snag!"), RED)
				sfx("miss")
		if not d.done and d.y > side * RING_Y + radius() + 4.0:
			d.done = true
			if not d.hit:
				out += num("fill", 0.07)
				judge(1.0)
				sfx("hit")
	debris = debris.filter(func(d): return d.y < side + 10.0)
	return out


func has_autoplay() -> bool:
	return true


## Tries "turn one way for a while, then stop" plans against where the
## debris will be, and follows the one that snags least.
func autoplay(_delta: float) -> Dictionary:
	_think -= 1
	if _think <= 0:
		_think = 4
		var best := INF
		for dir in [0.0, -1.0, 1.0]:
			for k in (1 if dir == 0.0 else 8):
				var turn_for := 0.1 + k * 0.1
				var cost := _plan_cost(dir, turn_for) + turn_for * 0.05
				if cost < best:
					best = cost
					_plan = dir
					_plan_left = turn_for
	_plan_left -= 1.0 / 60.0
	if _plan == 0.0 or _plan_left <= 0.0:
		return {"fingers": {}}
	return {"fingers": {0: Vector2(side * (0.25 if _plan < 0.0 else 0.75), side * 0.9)}}


## How badly a plan snags: each piece hit, sooner counting more.
func _plan_cost(dir: float, turn_for: float) -> float:
	var c := Vector2(side / 2.0, side * RING_Y)
	var dt := 1.0 / 30.0
	var a := angle
	var cost := 0.0
	var hit := {}
	for i in 45:
		var t := i * dt
		if t < turn_for:
			a += dir * num("spin", 3.2) * dt
		var arm := Vector2(cos(a), sin(a)) * radius()
		for n in debris.size():
			var d: Dictionary = debris[n]
			if d.hit or hit.has(n):
				continue
			var dy: float = d.y + num("speed", 40.0) * t
			var dx: float = clampf(d.x + d.vx * t, 0.0, side - d.w)
			var rect := Rect2(dx, dy, d.w, d.h).grow(3.5)
			if rect.has_point(c + arm) or rect.has_point(c - arm):
				hit[n] = true
				cost += 1.0 + (1.5 - t)
	return cost


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := Vector2(side / 2.0, side * RING_Y)
	ring(canvas, c, radius(), Color(1, 1, 1, 0.25))
	canvas.draw_line(Vector2(side / 2.0, side * 0.9), Vector2(side / 2.0, side), Color(1, 1, 1, 0.1), 1.0)
	for d in debris:
		canvas.draw_rect(Rect2(d.x, d.y, d.w, d.h), Color("8f563b") if not d.hit else Color(RED, 0.6))
	var ls := lures()
	canvas.draw_circle(ls[0], 3.0, Color("ef476f"))
	canvas.draw_circle(ls[1], 3.0, Color("22d3ee"))
