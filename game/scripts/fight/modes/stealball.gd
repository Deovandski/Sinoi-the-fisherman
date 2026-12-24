extends FightMode
## Stealball and Flat Steel (issue #742; Deovandski approved them on
## 2026-12-13), the World Lore's table games (Sports, Games and Passtime.md):
## balls in the middle of a square, and players flicking a Pearl ball at them
## to knock them out of the square; every ball knocked out is the shooter's.
##
## Sinoi and an inn rival take turns. On his turn, drag from his Pearl ball
## the way to flick it (further, harder; the first stretch of its path
## shows) and let go. Balls roll, knock each other and slow down; when
## everything stops, every middle ball that ended outside the square goes to
## whoever shot. Then the rival shoots from the far side. Each ball Sinoi
## steals fills the meter a step, each the rival steals empties it a step;
## the first to take most of them wins (at the end, more than the rival).
## A coin toss says who breaks.
## Harder: a better rival and more balls.
##
## Flat Steel is Stealball on a table with the Table Manager's powers on it
## (the lore's bounce, slow, fasten and sink zones, ball split and hard ball):
## the engine "flat_steel" is this same script with "tables" in its tuning,
## each a list of zones, and the override "table" picks tonight's. A ball a
## sink zone takes is the table's, nobody's.
##
## A controller's stick (or the keyboard's arrows) aims and sets the power;
## let it go to flick (`pad_direct`).

enum Turn { SINOI, ROLLING, RIVAL, DONE }

const R := 3.5           # a ball's radius
const REACH := 40.0      # the longest aim
const STOP := 4.0        # below this speed a ball has stopped

var turn := Turn.SINOI
var balls: Array = []    # {at, v, kind: "gem" | "shooter" | "hard", owner, out}
var square := Rect2()
var mine := 0
var theirs := 0
var table := 0
var aim := Vector2.ZERO
var aiming := false
var _shooter_of := "sinoi"   # who shot the rolling turn
var _rival_at := 0.0
var _total := 0


func _start() -> void:
	var w := side * 0.6
	square = Rect2(center() - Vector2(w, w) / 2.0, Vector2(w, w))
	table = int(num("table", 0.0))
	_total = int(roundf((num("balls", 5.0) - 1.0) / 2.0)) * 2 + 1   # always odd: no ties
	var hard := -1
	for z in zones():
		if str(z.kind) == "hard":
			hard = 0
	for i in _total:
		var a := TAU * i / _total + 0.4
		var r := 0.0 if i == 0 else 10.0 + (i % 2) * 5.0   # spread out, so one shot can't take them all
		balls.append({"at": center() + Vector2.from_angle(a) * r, "v": Vector2.ZERO, "kind": "hard" if i == hard else "gem", "out": false})
	# Who breaks: a coin toss (the first shot scatters the most).
	if rng.randf() < 0.5:
		turn = Turn.RIVAL
		_rival_at = 1.0
	else:
		_new_shooter()


## Tonight's table's zones (Flat Steel): [{kind, rect}] in the box's
## pixels. Stealball has none.
func zones() -> Array:
	var tables: Array = tuning.get("tables", [])
	if tables.is_empty():
		return []
	var out := []
	for z in tables[table % tables.size()]:
		var r: Array = z.rect
		out.append({"kind": str(z.kind), "rect": Rect2(square.position + Vector2(float(r[0]), float(r[1])) * square.size.x, Vector2(float(r[2]), float(r[3])) * square.size.x), "used": false})
	return out


var _zones_cache: Array = []


func _zones() -> Array:
	if _zones_cache.is_empty():
		_zones_cache = zones()
	return _zones_cache


## Where Sinoi's Pearl ball waits: along his side, bottom.
func _new_shooter() -> void:
	balls = balls.filter(func(b): return b.kind != "shooter")
	var x := rng.randf_range(square.position.x + 6.0, square.end.x - 6.0)
	balls.append({"at": Vector2(x, side - 8.0), "v": Vector2.ZERO, "kind": "shooter", "out": false})


func shooter() -> Dictionary:
	for b in balls:
		if b.kind == "shooter":
			return b
	return {}


## Middle balls still in play.
func left() -> int:
	return balls.filter(func(b): return b.kind != "shooter" and not b.out).size()


func pad_direct() -> bool:
	return true


func pad_spot(stick: Vector2, _band: float) -> Vector2:
	var s := shooter()
	return (s.at if not s.is_empty() else center()) + stick.limit_length(1.0) * REACH


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if turn != Turn.SINOI:
		aiming = false
		return 0.0
	var s := shooter()
	if pressed:
		aiming = true
		aim = (at - s.at).limit_length(REACH)
		return 0.0
	if aiming:
		aiming = false
		if aim.length() > 5.0:
			_flick(s, aim * num("power", 7.0), "sinoi")
		aim = Vector2.ZERO
	return 0.0


func _flick(s: Dictionary, v: Vector2, who: String) -> void:
	s.v = v
	_shooter_of = who
	turn = Turn.ROLLING
	sfx("tick")


func _step(delta: float, fingers: Dictionary) -> float:
	if turn == Turn.SINOI:
		cue = tr("Your shot!")
		if aiming and not fingers.is_empty():
			aim = ((fingers.values()[0] as Vector2) - shooter().at).limit_length(REACH)
		elif aiming:
			touch(0, shooter().at + aim, false)
		return 0.0
	if turn == Turn.RIVAL:
		cue = tr("Their shot...")
		if time >= _rival_at:
			_rival_shoots()
		return 0.0
	if turn != Turn.ROLLING:
		return 0.0
	_roll(delta)
	if balls.any(func(b): return not b.out and (b.v as Vector2).length() > STOP):
		return 0.0
	return _settle()


## Moves every ball a step: rolling, slowing, knocking, the table's zones.
func _roll(delta: float) -> void:
	var steps := 4
	var dt := delta / steps
	for _i in steps:
		for b in balls:
			if b.out:
				continue
			var friction := num("friction", 1.6)
			for z in _zones():
				if (z.rect as Rect2).has_point(b.at):
					match str(z.kind):
						"slow":
							friction *= 2.5
						"fast":
							friction *= 0.25
						"sink":
							if b.kind != "shooter":
								b.out = true
								b.sunk = true
								pop(b.at, tr("The table takes it"), RED)
						"bounce":
							if not z.used:
								z.used = true
								b.v *= 1.4
						"split":
							if not z.used and b.kind == "shooter":
								z.used = true
								var twin: Dictionary = b.duplicate()
								twin.v = (b.v as Vector2).rotated(0.3) * 0.8
								twin.kind = "shooter"
								b.v = (b.v as Vector2).rotated(-0.3) * 0.8
								balls.append(twin)
			b.v = (b.v as Vector2) * exp(-friction * dt)
			b.at = (b.at as Vector2) + (b.v as Vector2) * dt
			# The box's edge stops a ball dead (off the table).
			if b.at.x < R or b.at.x > side - R or b.at.y < R or b.at.y > side - R:
				b.at = Vector2(clampf(b.at.x, R, side - R), clampf(b.at.y, R, side - R))
				b.v = Vector2.ZERO
		for i in balls.size():
			for j in range(i + 1, balls.size()):
				_knock(balls[i], balls[j])


## Two balls meeting: an even knock, the hard ball barely moving.
func _knock(a: Dictionary, b: Dictionary) -> void:
	if a.out or b.out:
		return
	var d: Vector2 = b.at - a.at
	var dist := d.length()
	if dist >= R * 2.0 or dist <= 0.001:
		return
	var n := d / dist
	var ma := 6.0 if a.kind == "hard" else 1.0
	var mb := 6.0 if b.kind == "hard" else 1.0
	var rel := ((a.v as Vector2) - (b.v as Vector2)).dot(n)
	if rel > 0.0:
		var j := 2.0 * rel / (1.0 / ma + 1.0 / mb)
		a.v = (a.v as Vector2) - n * j / ma
		b.v = (b.v as Vector2) + n * j / mb
	var push := (R * 2.0 - dist) / 2.0
	a.at = (a.at as Vector2) - n * push
	b.at = (b.at as Vector2) + n * push
	sfx("tick")


## Everything stopped: who stole what, then the next turn.
func _settle() -> float:
	var out := 0.0
	var step := 0.5 / ceilf(_total / 2.0 + 0.5)
	for b in balls:
		if b.kind == "shooter" or b.out:
			continue
		if not square.has_point(b.at):
			b.out = true
			if _shooter_of == "sinoi":
				mine += 1
				out += step
				judge(1.0)
				pop(b.at, tr("Stolen!"), GREEN)
				sfx("hit")
			else:
				theirs += 1
				out -= step
				pop(b.at, tr("Theirs!"), RED)
				sfx("miss")
	var need := int(floor(_total / 2.0)) + 1
	if mine >= need or theirs >= need or left() == 0:
		turn = Turn.DONE
		if mine > theirs:
			return out + 1.0
		return out - 1.0
	if _shooter_of == "sinoi":
		turn = Turn.RIVAL
		_rival_at = time + 0.8
		balls = balls.filter(func(b): return b.kind != "shooter")
	else:
		turn = Turn.SINOI
		_new_shooter()
	return out


## The rival's flick, from the far side at the ball nearest the edge, a
## little off by his skill.
func _rival_shoots() -> void:
	var x := rng.randf_range(square.position.x + 6.0, square.end.x - 6.0)
	var s := {"at": Vector2(x, 8.0), "v": Vector2.ZERO, "kind": "shooter", "out": false}
	balls.append(s)
	var target := _best_target(s.at)
	var dir: Vector2 = (target - (s.at as Vector2)).normalized().rotated(rng.randf_range(-1.0, 1.0) * num("rival_miss", 0.15))
	_flick(s, dir * REACH * num("power", 7.0) * rng.randf_range(num("rival_power", 0.85), 1.0), "rival")


## The middle ball the shot should hit: the one nearest the square's edge
## along the way from `from`, past which it would roll out.
func _best_target(from: Vector2) -> Vector2:
	var best := center()
	var best_score := INF
	for b in balls:
		if b.kind == "shooter" or b.out:
			continue
		var way := ((b.at as Vector2) - from).normalized()
		var edge := _to_edge(b.at, way)
		var score := edge + (2.0 if b.kind == "hard" else 0.0) * 20.0
		if score < best_score:
			best_score = score
			best = b.at
	return best


## How far from `at`, going `way`, to the square's edge.
func _to_edge(at: Vector2, way: Vector2) -> float:
	var t := INF
	if way.x > 0.001:
		t = minf(t, (square.end.x - at.x) / way.x)
	elif way.x < -0.001:
		t = minf(t, (square.position.x - at.x) / way.x)
	if way.y > 0.001:
		t = minf(t, (square.end.y - at.y) / way.y)
	elif way.y < -0.001:
		t = minf(t, (square.position.y - at.y) / way.y)
	return t


func has_autoplay() -> bool:
	return true


## It drags from the ball as a person would (#1064), in
## "bot_drag" seconds: a lesson takes its time (lessons.json).
func autoplay(delta: float) -> Dictionary:
	if turn != Turn.SINOI:
		return {}
	var s := shooter()
	var from: Vector2 = s.at
	var at: Vector2 = from + (_best_target(from) - from).normalized() * REACH
	if not aiming:
		_bot_drag = 0.0
		return {"touches": [[0, from, true]]}
	_bot_drag = minf(_bot_drag + delta / maxf(num("bot_drag", 0.0), 0.001), 1.0)
	if _bot_drag >= 1.0 and aim.distance_to(at - from) < 3.0:
		return {"touches": [[0, at, false]]}
	return {"fingers": {0: from.lerp(at, _bot_drag)}}


var _bot_drag := 0.0


func targets() -> Array:
	var s := shooter()
	return [] if s.is_empty() else [{"at": s.at, "radius": REACH}]


func contrast_match() -> Color:
	return GOLD


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	for z in _zones():
		var col: Color = {"slow": Color("3a4466"), "fast": Color("265c42"), "sink": Color("0e0a14"), "bounce": Color("733e39"), "split": Color("5a6988"), "hard": Color(0, 0, 0, 0)}.get(str(z.kind), Color("3a4466"))
		if col.a > 0.0:
			canvas.draw_rect(z.rect, Color(col, 0.7))
			canvas.draw_rect(z.rect, Color(WHITE, 0.25), false, 1.0)
	canvas.draw_rect(square, Color(WHITE, 0.8), false, 1.0)
	for b in balls:
		if b.out:
			continue
		match str(b.kind):
			"shooter":
				canvas.draw_circle(b.at, R, WHITE)
			"hard":
				canvas.draw_circle(b.at, R, Color("5a6988"))
				ring(canvas, b.at, R, Color("181425"), 1.0)
			_:
				canvas.draw_circle(b.at, R, GOLD)
				ring(canvas, b.at, R, Color("181425"), 1.0)
	if aiming and aim.length() > 5.0:
		var s := shooter()
		canvas.draw_line(s.at, s.at + aim * 0.8, Color(GOLD, 0.7), 1.0)
	# Who has stolen what: Sinoi's along the bottom, the rival's along the top.
	for i in mine:
		canvas.draw_circle(Vector2(6.0 + i * 7.0, side - 3.0), 2.0, GREEN)
	for i in theirs:
		canvas.draw_circle(Vector2(side - 6.0 - i * 7.0, 3.0), 2.0, RED)
