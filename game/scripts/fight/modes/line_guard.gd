extends FightMode
## Line Guard (issue #168, Rise Up style; chapter 11): the line rises to the
## surface on its own. Drag Sinoi's net to push driftwood and ice away from
## the bobber; shove too hard and the pieces go spinning. Each piece that
## goes by without touching the bobber fills the meter, a touch drains it.

const BOBBER_Y := 0.72
const BOBBER_R := 4.0

var hand := Vector2(60, 100)
var pieces: Array = []    # {p, v, r, hit, done}
var _hand_prev := Vector2.INF
var _spawn := 0.0
var _bot_target := Vector2(60, 100)


## The net's size: it grows with the difficulty, as the pieces come
## faster and thicker (Deo's playtest, #177).
func net_r() -> float:
	return num("net", 9.0)


func bobber() -> Vector2:
	return Vector2(side / 2.0 + sin(time * 0.8) * 6.0, side * BOBBER_Y)


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var hand_v := Vector2.ZERO
	if not fingers.is_empty():
		var f: Vector2 = fingers.values()[0]
		if _hand_prev != Vector2.INF and delta > 0.0:
			hand_v = (f - _hand_prev) / delta
		hand = f
		_hand_prev = f
	else:
		_hand_prev = Vector2.INF
	_spawn -= delta
	if _spawn <= 0.0:
		pieces.append({"p": Vector2(rng.randf_range(side * 0.2, side * 0.8), -8.0), "v": Vector2(rng.randf_range(-8, 8), num("speed", 36.0)), "r": rng.randf_range(3.5, 6.0), "hit": false, "done": false})
		_spawn = num("spacing", 1.0)
	var b := bobber()
	for pc in pieces:
		pc.v.y = move_toward(pc.v.y, num("speed", 36.0), 30.0 * delta)
		pc.v.x = move_toward(pc.v.x, 0.0, 20.0 * delta)
		pc.p += pc.v * delta
		if not fingers.is_empty() and pc.p.distance_to(hand) < pc.r + net_r():
			var n: Vector2 = (pc.p - hand).normalized()
			pc.p = hand + n * (pc.r + net_r())
			var push := maxf(hand_v.length() * 0.6, 50.0)
			pc.v = n * push
		if not pc.hit and pc.p.distance_to(b) < pc.r + BOBBER_R:
			pc.hit = true
			out -= num("drain", 0.1)
			judge(0.0)
			pop(b, tr("Snag!"), RED)
			sfx("miss")
		if not pc.done and (pc.p.y > side + 6.0 or pc.p.x < -6.0 or pc.p.x > side + 6.0 or pc.p.y < -30.0):
			pc.done = true
			if not pc.hit:
				out += num("fill", 0.06)
				judge(1.0)
				sfx("hit")
	pieces = pieces.filter(func(pc): return not pc.done)
	return out


func has_autoplay() -> bool:
	return true


## Puts the net between the bobber and the nearest piece heading for it.
func autoplay(delta: float) -> Dictionary:
	var spot: Variant = _guard_spot()
	var target: Vector2 = spot if spot != null else bobber() + Vector2(0, -30)
	_bot_target = _bot_target.move_toward(target, delta * 220.0)
	return {"fingers": {0: _bot_target}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# Waves sliding down past the rising line, for a sense of motion.
	var flow := num("speed", 36.0)
	for k in 7:
		var y := fposmod(time * flow + k * side / 7.0, side + 10.0) - 5.0
		var pts := PackedVector2Array()
		for i in 13:
			var x := side * i / 12.0
			pts.append(Vector2(x, y + sin(x * 0.12 + k * 1.7 + time * 2.0) * 1.5))
		canvas.draw_polyline(pts, Color(1, 1, 1, 0.08), 1.0)
	var b := bobber()
	canvas.draw_line(Vector2(b.x, side), b, Color(1, 1, 1, 0.4), 1.0)
	canvas.draw_circle(b, BOBBER_R, Color("e43b44"))
	canvas.draw_rect(Rect2(b.x - BOBBER_R, b.y - 1, BOBBER_R * 2.0, 2), WHITE)
	for pc in pieces:
		canvas.draw_circle(pc.p, pc.r, Color("c0cbdc") if int(pc.r * 10) % 2 else Color("8f563b"))
	ring(canvas, hand, net_r(), GOLD, 1.5)
	var c := net_r() * 0.6
	canvas.draw_line(hand + Vector2(-c, -c), hand + Vector2(c, c), Color(GOLD, 0.5), 1.0)
	canvas.draw_line(hand + Vector2(c, -c), hand + Vector2(-c, c), Color(GOLD, 0.5), 1.0)


## The touch standard (#333): only while a piece is heading for the bobber,
## the net belongs between them: right anywhere across its way down.
func targets() -> Array:
	var spot: Variant = _guard_spot()
	if spot == null:
		return []
	return [{"at": spot, "radius": net_r() + 4.0}]


func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var pc: Variant = _threat()
	if pc == null:
		return {}
	var b := bobber()
	var way: Vector2 = b - pc.p
	var u := clampf((at - pc.p).dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
	var blocks: bool = at.distance_to(pc.p + way * u) <= net_r() + float(pc.r) + 2.0 or at.distance_to(pc.p) <= net_r() + float(pc.r) + 4.0
	return {"ok": blocks, "to": _guard_spot()}


## The nearest piece heading for the bobber, or null.
func _threat() -> Variant:
	var b := bobber()
	var found: Variant = null
	var nearest := INF
	for pc in pieces:
		if pc.hit or pc.p.y > b.y:
			continue
		var d: float = pc.p.distance_to(b)
		if d < nearest and absf(pc.p.x - b.x) < 30.0:
			nearest = d
			found = pc
	return found


## Where the net should be: beside the nearest piece heading for the
## bobber, on the bobber's side; null when nothing is.
func _guard_spot() -> Variant:
	var pc: Variant = _threat()
	if pc == null:
		return null
	var side_dir := -1.0 if pc.p.x > bobber().x else 1.0
	return pc.p + Vector2(side_dir * (pc.r + net_r() - 2.0), 4.0)
