extends FightMode
## Patch the Boat (issue #767; Deovandski approved it on 2026-12-13): a wave
## cracks the hull at sea and the water comes in. Seal each crack by tracing
## it with the pitch, from its start (the white dot) to its tip, before the
## water rises: the World Lore's Boat Repair, done in a hurry. An open crack
## keeps spreading, its tip creeping on, and a long one splits off a branch,
## which is a crack of its own to trace, so it plays differently from Knot
## Tying's fixed line. Every open crack lets water in (the meter drains); a
## crack sealed fills it a step. Harder: more cracks, faster water, faster
## spreading.
##
## Touch: drag along the crack, right under the finger. A controller's stick
## (or the keyboard's arrows) moves the pitch brush, always down (`no_hold`
## in pad_play.json). Generous timing widens how far off the line still
## counts ("tolerance", access.json).

const STEP := 5.0          # how far a crack's tip creeps at a time

var cracks: Array = []      # {points: Array[Vector2], done: float (px along), sealed, grow, branched}
var water := 0.0            # 0 to 1, for the picture
var _spawn := 0.0
var _brush := Vector2.INF


func _start() -> void:
	for i in int(roundf(num("start_cracks", 1.0))):
		_new_crack(Vector2.INF)
	_spawn = num("spacing", 5.0)


## A new crack, from `from` (a branch) or somewhere on the hull.
func _new_crack(from: Vector2) -> void:
	var start := from
	if start == Vector2.INF:
		start = Vector2(rng.randf_range(side * 0.15, side * 0.85), rng.randf_range(side * 0.15, side * 0.85))
	var heading := rng.randf_range(-PI, PI)
	var pts: Array = [start]
	for k in 4:
		heading += rng.randf_range(-0.6, 0.6)
		pts.append(_inside((pts[-1] as Vector2) + Vector2.from_angle(heading) * STEP))
	cracks.append({"points": pts, "done": 0.0, "sealed": false, "grow": num("grow", 1.4), "heading": heading, "branched": from != Vector2.INF})


func _inside(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 6.0, side - 6.0), clampf(p.y, 6.0, side - 6.0))


## A crack's length, along its points.
static func length_of(pts: Array) -> float:
	var total := 0.0
	for i in range(1, pts.size()):
		total += (pts[i] as Vector2).distance_to(pts[i - 1])
	return total


## The point `d` px along a crack.
static func point_at(pts: Array, d: float) -> Vector2:
	var left := d
	for i in range(1, pts.size()):
		var seg := (pts[i] as Vector2).distance_to(pts[i - 1])
		if left <= seg:
			return (pts[i - 1] as Vector2).lerp(pts[i], left / maxf(seg, 0.001))
		left -= seg
	return pts[-1]


## How far off the line still counts.
func tolerance() -> float:
	return num("tolerance", 5.0)


func open_cracks() -> int:
	return cracks.filter(func(c): return not c.sealed).size()


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	_brush = at if pressed else Vector2.INF
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var gained := 0.0
	_brush = Vector2.INF if fingers.is_empty() else fingers.values()[0]
	# The pitch: the brush near the sealed end of a crack moves the seal on.
	if _brush != Vector2.INF:
		for c in cracks:
			if c.sealed:
				continue
			var head := point_at(c.points, c.done)
			for k in 6:
				var ahead: float = c.done + 2.0
				if _brush.distance_to(point_at(c.points, ahead)) <= tolerance() and _brush.distance_to(head) <= tolerance() + 6.0:
					c.done = ahead
					head = point_at(c.points, c.done)
			if c.done >= length_of(c.points) - 1.0:
				c.sealed = true
				gained += num("fill", 0.12)
				judge(1.0)
				pop((c.points[-1] as Vector2) + Vector2(0, -8), tr("Sealed!"), GREEN)
				sfx("hit")
	# The open cracks spread, and a long one splits.
	for c in cracks:
		if c.sealed:
			continue
		c.grow -= delta
		if c.grow <= 0.0 and length_of(c.points) < side * 0.6:
			c.grow = num("grow", 1.4)
			c.heading += rng.randf_range(-0.5, 0.5)
			c.points.append(_inside((c.points[-1] as Vector2) + Vector2.from_angle(c.heading) * STEP))
			if not c.branched and length_of(c.points) > num("branch_at", 40.0) and rng.randf() < 0.5:
				c.branched = true
				_new_crack(point_at(c.points, length_of(c.points) * 0.5))
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = num("spacing", 5.0) * rng.randf_range(0.8, 1.2)
		_new_crack(Vector2.INF)
		sfx("miss")
	# The water: every open crack lets some in.
	var leak := open_cracks() * num("leak", 0.012) * delta
	water = clampf(water + leak - gained * 0.5, 0.0, 1.0)
	return out + gained - leak


func has_autoplay() -> bool:
	return true


## Trace the oldest open crack from its seal onwards. In a lesson (#1064) at a
## hand's pace ("bot_speed", pixels a second); else as fast as the brush seals.
func autoplay(delta: float) -> Dictionary:
	for c in cracks:
		if not c.sealed:
			var to := point_at(c.points, c.done + 2.0)
			var pace := num("bot_speed", 0.0)
			_bot = to if _bot == Vector2.INF or pace <= 0.0 else _bot.move_toward(to, pace * delta)
			return {"fingers": {0: _bot}}
	return {} if _bot == Vector2.INF or num("bot_speed", 0.0) <= 0.0 else {"fingers": {0: _bot}}


var _bot := Vector2.INF


func targets() -> Array:
	for c in cracks:
		if not c.sealed:
			return [{"at": point_at(c.points, c.done), "radius": tolerance()}]
	return []


func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	for c in cracks:
		if not c.sealed:
			var to := point_at(c.points, c.done + 2.0)
			return {"ok": at.distance_to(to) <= tolerance(), "to": to}
	return {"ok": true, "to": at}


func contrast_match() -> Color:
	return GOLD


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The hull's planks.
	var y := 10.0
	while y < side:
		canvas.draw_line(Vector2(0, y), Vector2(side, y), Color("5b3a29"), 1.0)
		y += 12.0
	# The water coming in, from the bottom.
	if water > 0.0:
		canvas.draw_rect(Rect2(0, side * (1.0 - water * 0.6), side, side * water * 0.6), Color(FightStage.BOX_WATER, 0.6))
	for c in cracks:
		var pts: Array = c.points
		for i in range(1, pts.size()):
			canvas.draw_line(pts[i - 1], pts[i], Color("0e0a14"), 2.0)
		if c.done > 0.0:
			# The pitch over the sealed part.
			var prev: Vector2 = pts[0]
			var d := 0.0
			while d < c.done:
				d = minf(d + 2.0, c.done)
				var p := point_at(pts, d)
				canvas.draw_line(prev, p, GOLD, 2.0)
				prev = p
		if not c.sealed:
			canvas.draw_circle(point_at(pts, c.done), 1.5, WHITE)   # where to go on from
	if _brush != Vector2.INF:
		ring(canvas, _brush, tolerance(), Color(WHITE, 0.4), 1.0)
