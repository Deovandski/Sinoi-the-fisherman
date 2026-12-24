extends FightMode
## Off the Rocks (issue #1025; the mini game review of 2026-12-22, item N4,
## approved by Deovandski): the hooked fish, from above, bolts for the
## nearest rock to cut the line. Pull the other way to turn it, and keep it
## in open water as the boat draws you both along. The Ormorea lives in the
## rocks under Forway's lighthouse, the Kasabodi in its nest, the Medgarupa
## in its reef cave. Snags that break the line are Radica's handhelds'.
##
## Open water fills the meter; the line rubbing on a rock drains it. Lean and
## Drag is left or right only: this is steering every way, round things.
##
## One finger, anywhere: the fish is pulled towards it, harder the farther
## it is (a Slide game, the finger right on the box). A controller pulls with
## the stick, the keyboard with its arrows. Harder: more rocks, more and
## stronger bolts, a weaker pull. Generous timing gives a longer warning
## before a bolt (`tell`, access.json).

const ROCK := Color("5a6988")
const ROCK_LIGHT := Color("8b9bb4")
const FISH_R := 5.0
const BOAT := 16.0          # room kept clear above the boat

var fish := Vector2.ZERO
var rocks: Array = []         # {at: Vector2, r: float, spin: float}
var pull := Vector2.ZERO      # the player's, -1 to 1 each way
var bolt := 0.0               # seconds left of a bolt
var tell := 0.0               # seconds left of the flick before one
var facing := Vector2.UP
var rubbing := false
var _bolt_in := 0.0
var _rub_sound := 0.0
var _pad := Vector2.ZERO
var _foam: Array = []


func max_fingers() -> int:
	return 1


func k() -> float:
	return side / 120.0


func _start() -> void:
	fish = Vector2(side * 0.5, side * 0.6)
	_bolt_in = num("every", 2.4)
	for i in int(round(num("rocks", 3.0))):
		_add_rock(rng.randf_range(-0.1, 0.45) * side)
	for i in 10:
		_foam.append(Vector2(rng.randf() * side, rng.randf() * side))


## A new rock at height `y`, clear of the others so there's always a way through.
func _add_rock(y: float) -> void:
	var r := num("size", 11.0) * k() * rng.randf_range(0.85, 1.15)
	var at := Vector2.ZERO
	for i in 200:   # higher up each try, so it always finds room
		at = Vector2(rng.randf_range(0.08, 0.92) * side, y - i * 2.0 * k())
		if rocks.all(func(o): return (o.at as Vector2).distance_to(at) > float(o.r) + r + 26.0 * k()):
			break
	rocks.append({"at": at, "r": r, "spin": rng.randf() * TAU})


## How far a point is from the nearest rock's edge.
func clearance(at: Vector2, ahead := 0.0) -> float:
	var best := INF
	var down := Vector2(0, num("scroll", 13.0) * k() * ahead)
	for o in rocks:
		best = minf(best, at.distance_to(o.at + down) - float(o.r))
	return best


func nearest() -> Dictionary:
	var pick := {}
	for o in rocks:
		if (o.at as Vector2).y > side + float(o.r):
			continue
		if pick.is_empty() or fish.distance_to(o.at) - float(o.r) < fish.distance_to(pick.at) - float(pick.r):
			pick = o
	return pick


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": ((hands[0].at - fish) as Vector2 / (side * 0.33)).limit_length(1.0)}


func pad_stick_only() -> bool:
	return true


func pad_axis(stick: Vector2) -> void:
	_pad = stick


## Rubbing: how near a rock's edge counts.
func rub_reach() -> float:
	return FISH_R * k() + num("shy", 2.0) * k()


func _step(delta: float, fingers: Dictionary) -> float:
	# The pull: towards the finger, full from a third of the box away.
	if on_buttons:
		pull = _pad.limit_length(1.0)
	elif not fingers.is_empty():
		pull = ((fingers.values()[0] as Vector2 - fish) / (side * 0.33)).limit_length(1.0)
	else:
		pull = Vector2.ZERO
	# The boat draws on: the rocks come down the box, new ones from the top.
	for o in rocks:
		o.at.y += num("scroll", 13.0) * k() * delta
	rocks = rocks.filter(func(o): return o.at.y < side + float(o.r) + 6.0)
	while rocks.size() < int(round(num("rocks", 3.0))):
		_add_rock(-14.0 * k())
	# The fish: always drawn to cover, and now and then it bolts for it.
	var to := Vector2.UP
	var near := nearest()
	if not near.is_empty():
		to = (near.at as Vector2 - fish).normalized()
	_bolt_in -= delta
	if bolt > 0.0:
		bolt -= delta
	elif tell > 0.0:
		tell -= delta
		if tell <= 0.0:
			bolt = num("bolt_time", 0.7)
			sfx("tock")
	elif _bolt_in <= 0.0:
		_bolt_in = num("every", 2.4) * rng.randf_range(0.7, 1.3)
		tell = num("tell", 0.4)
	var own := to * (num("bolt", 40.0) if bolt > 0.0 else num("swim", 16.0)) * k()
	var vel := own + pull * num("pull", 46.0) * k()
	fish += vel * delta
	var m := 8.0 * k()
	fish = Vector2(clampf(fish.x, m, side - m), clampf(fish.y, m, side - BOAT * k()))   # never under the boat
	# Rocks are hard: it can press against one, not swim through.
	for o in rocks:
		var gap: Vector2 = fish - o.at
		var least: float = float(o.r) + FISH_R * 0.7 * k()
		if gap.length() < least:
			fish = o.at + (gap.normalized() if gap.length() > 0.1 else Vector2.DOWN) * least
	if vel.length() > 2.0:
		facing = facing.slerp(vel.normalized(), clampf(10.0 * delta, 0.0, 1.0)) if facing.dot(vel) > -0.99 * vel.length() else vel.normalized()
	# The line: open water or stone.
	var c := clearance(fish)
	rubbing = c <= rub_reach()
	_rub_sound = maxf(_rub_sound - delta, 0.0)
	if rubbing:
		judge(0.0, delta)
		if _rub_sound <= 0.0:
			_rub_sound = 0.8
			pop(fish, tr("The line's rubbing!"), RED)
			sfx("miss")
		return -num("drain", 0.12) * delta
	if c >= num("clear", 9.0) * k():
		judge(1.0, delta)
		return num("fill", 0.07) * delta
	judge(0.5, delta)
	return 0.0


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	cue = tr("It's bolting! Pull away") if tell > 0.0 or bolt > 0.0 else tr("Keep it off the rocks")
	return out


## The best way to pull: the direction that leaves it clearest of the rocks
## a moment from now, with the open middle breaking ties.
func advice() -> Vector2:
	var best := Vector2.DOWN
	var top := -INF
	var near := nearest()
	var own := Vector2.ZERO
	if not near.is_empty():
		own = (near.at as Vector2 - fish).normalized() * (num("bolt", 40.0) if bolt > 0.0 or tell > 0.0 else num("swim", 16.0)) * k()
	var m := 8.0 * k()
	for i in 17:
		var dir := Vector2.ZERO if i == 16 else Vector2.from_angle(i * TAU / 16.0)
		var worst := INF
		for t in [0.25, 0.6, 1.1]:
			var at: Vector2 = fish + (own + dir * num("pull", 46.0) * k()) * t
			at = Vector2(clampf(at.x, m, side - m), clampf(at.y, m, side - BOAT * k()))
			worst = minf(worst, clearance(at, t))
		var score := minf(worst, 20.0 * k()) - (fish + dir * 20.0 * k()).distance_to(Vector2(side * 0.5, side * 0.62)) * 0.08
		if score > top:
			top = score
			best = dir
	return best


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	return {"fingers": {0: clamp_in_pad(fish + advice() * side * 0.33, 2.0)}}


## Off when the pull leads it onto a rock; then the finger belongs the best way out.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var dir := ((at - fish) / (side * 0.33)).limit_length(1.0)
	var near := nearest()
	var own := Vector2.ZERO
	if not near.is_empty():
		own = (near.at as Vector2 - fish).normalized() * num("swim", 16.0) * k()
	var soon := fish + (own + dir * num("pull", 46.0) * k()) * 0.4
	return {"ok": clearance(soon, 0.4) > rub_reach(), "to": clamp_in_pad(fish + advice() * side * 0.33, 4.0)}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	# The water sliding past.
	for f in _foam:
		var y := fposmod(f.y + time * num("scroll", 13.0) * kk, side)
		canvas.draw_line(Vector2(f.x, y), Vector2(f.x + 6.0 * kk, y), Color(1, 1, 1, 0.14), 1.0)
	for o in rocks:
		_rock(canvas, o, kk)
	# The line from the boat at the bottom.
	var boat := Vector2(side * 0.5, side)
	var ink := RED if rubbing else (GREEN if clearance(fish) >= num("clear", 9.0) * kk else WHITE)
	canvas.draw_line(boat, fish, ink, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([boat + Vector2(-9, 0) * kk, boat + Vector2(-5, -6) * kk, boat + Vector2(5, -6) * kk, boat + Vector2(9, 0) * kk]), Color("8f563b"))
	# The pull, as an arrow the way the fish is being led.
	if pull.length() > 0.15:
		var tip := fish + pull * 20.0 * kk
		var d := pull.normalized()
		canvas.draw_line(fish + d * 7.0 * kk, tip, CYAN, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([tip + d * 3.0 * kk, tip + d.orthogonal() * 3.0 * kk, tip - d.orthogonal() * 3.0 * kk]), CYAN)
	# The fish from above; it flicks before it bolts.
	var way := facing
	if tell > 0.0:
		way = way.rotated(sin(time * 40.0) * 0.5)
	var pts := PackedVector2Array()
	for i in 14:
		var a := i * TAU / 14.0
		pts.append(fish + (Vector2(cos(a) * 8.0, sin(a) * 3.5) * kk).rotated(way.angle()))
	var tail := fish - way * 8.0 * kk
	var wag := way.orthogonal() * sin(time * (22.0 if bolt > 0.0 else 9.0)) * 2.0 * kk
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail - way * 5.0 * kk + way.orthogonal() * 3.5 * kk + wag, tail - way * 5.0 * kk - way.orthogonal() * 3.5 * kk + wag]), Color("3d5a6c"))
	canvas.draw_colored_polygon(pts, Color("8fb3c9"))
	if tell > 0.0 or bolt > 0.0:
		ring(canvas, fish, 11.0 * kk, GOLD, 1.0)


func _rock(canvas: CanvasItem, o: Dictionary, kk: float) -> void:
	var pts := PackedVector2Array()
	var lit := PackedVector2Array()
	for i in 9:
		var a: float = float(o.spin) + i * TAU / 9.0
		var r: float = float(o.r) * (0.88 + 0.14 * sin(i * 2.7 + float(o.spin)))
		pts.append(o.at + Vector2(cos(a), sin(a)) * r)
		lit.append(o.at + Vector2(cos(a), sin(a)) * r * 0.55 + Vector2(-1.5, -2.0) * kk)
	canvas.draw_arc(o.at, float(o.r) + 2.0 * kk, 0, TAU, 20, Color(1, 1, 1, 0.3), 1.0)
	canvas.draw_colored_polygon(pts, ROCK)
	canvas.draw_colored_polygon(lit, ROCK_LIGHT)
