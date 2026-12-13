extends FightMode
## Line Guard (issue #168, Rise Up style; chapter 11): the line rises to the
## surface on its own. Drag Sinoi's net to push driftwood and ice away from
## the bobber; shove too hard and the pieces go spinning. Each piece that
## goes by without touching the bobber fills the meter, a touch drains it.
##
## Issue #385 (Deovandski, play testing: "too easy"): every piece has its own
## speed ('speed_spread' around 'speed'), comes in at its own angle (up to
## 'angle' radians off straight down, from the top or a top corner) and
## some are heavy ('heavy': the chance; 'mass' times as hard to shove, bigger,
## and a snag drains that much more). The spread grows with the difficulty.
##
## Issue #684 (Deovandski: "have the line in the center and objcets flying in
## from all directions"): the bobber sits in the middle of the box, its line
## running up out of it, and the pieces come from every side and the corners,
## aimed near it ('aim'), crossing the box and leaving on the far side.

const BOBBER_Y := 0.5
const BOBBER_R := 4.0

var hand := Vector2(60, 100)
var pieces: Array = []    # {p, v, r, hit, done, dir, speed, mass}
var _hand_prev := Vector2.INF
var _spawn := 0.0
var _bot_target := Vector2(60, 100)


## The net's size: it grows with the difficulty, as the pieces come
## faster and thicker (Deo's playtest, #177).
func net_r() -> float:
	return num("net", 9.0)


func bobber() -> Vector2:
	return Vector2(side / 2.0 + sin(time * 0.8) * 4.0, side * BOBBER_Y + cos(time * 0.6) * 2.0)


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
		pieces.append(_new_piece())
		_spawn = num("spacing", 1.0)
	var b := bobber()
	for pc in pieces:
		# Each drifts back to its own way and speed; a heavy one turns slower.
		var mass: float = pc.get("mass", 1.0)
		pc.v = pc.v.move_toward(pc.get("dir", Vector2.DOWN) * float(pc.get("speed", num("speed", 36.0))), 32.0 * delta / mass)
		pc.p += pc.v * delta
		if not fingers.is_empty() and pc.p.distance_to(hand) < pc.r + net_r():
			var n: Vector2 = (pc.p - hand).normalized()
			pc.p = hand + n * (pc.r + net_r())
			var push := maxf(hand_v.length() * 0.6, 50.0) / mass
			pc.v = n * push
		if not pc.hit and pc.p.distance_to(b) < pc.r + BOBBER_R:
			pc.hit = true
			out -= num("drain", 0.1) * minf(mass, 2.0)
			judge(0.0)
			pop(b, tr("Snag!"), RED)
			sfx("miss")
		var inside: bool = pc.p.x >= -8.0 and pc.p.x <= side + 8.0 and pc.p.y >= -8.0 and pc.p.y <= side + 8.0
		if inside:
			pc["in"] = true
		if not pc.done and bool(pc.get("in", false)) and not inside:
			pc.done = true
			if not pc.hit:
				out += num("fill", 0.06)
				judge(1.0)
				sfx("hit")
	pieces = pieces.filter(func(pc): return not pc.done)
	return out


## A new piece: its own speed, angle and weight (issue #385). Since #684 it
## comes from any side or corner (a random bearing round the bobber), aimed
## near the bobber ('aim'), a little off true by up to 'angle', and starts
## just outside the box on its way in.
func _new_piece() -> Dictionary:
	var heavy := rng.randf() < num("heavy", 0.0)
	var mass := num("mass", 2.5) if heavy else 1.0
	var spread := num("speed_spread", 0.0)
	var speed := num("speed", 36.0) * rng.randf_range(1.0 - spread, 1.0 + spread) / (1.3 if heavy else 1.0)
	var bearing := rng.randf_range(0.0, TAU)
	var from := Vector2.RIGHT.rotated(bearing)
	var b := bobber()
	var across := from.orthogonal() * rng.randf_range(-1.0, 1.0) * num("aim", 0.3) * side * 0.5
	var aim := b + across
	var dir := (-from).rotated(rng.randf_range(-1.0, 1.0) * num("angle", 0.0) * 0.5)
	# Back along its way to just outside the box.
	var t := 0.0
	var start := aim
	while start.x >= -7.0 and start.x <= side + 7.0 and start.y >= -7.0 and start.y <= side + 7.0 and t < side * 3.0:
		t += 2.0
		start = aim - dir * t
	var r := rng.randf_range(3.5, 6.0) * (1.4 if heavy else 1.0)
	return {"p": start, "v": dir * speed, "dir": dir, "speed": speed, "mass": mass, "r": r, "hit": false, "done": false, "in": false}


func has_autoplay() -> bool:
	return true


## Puts the net between the bobber and the nearest piece heading for it.
func autoplay(delta: float) -> Dictionary:
	var spot: Variant = _guard_spot()
	var target: Vector2 = spot if spot != null else bobber() + Vector2(0, -30)
	_bot_target = _bot_target.move_toward(target, delta * 220.0)
	return {"fingers": {0: _bot_target}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# Ripples spreading from the bobber, for a sense of the water (#684).
	var b := bobber()
	for k in 4:
		var rr := fposmod(time * 14.0 + k * side * 0.18, side * 0.72) + 8.0
		ring(canvas, b, rr, Color(1, 1, 1, 0.08 * (1.0 - rr / (side * 0.8))), 1.0)
	# The line runs up out of the box, to Sinoi's rod.
	canvas.draw_line(Vector2(b.x, 0.0), b, Color(1, 1, 1, 0.4), 1.0)
	canvas.draw_circle(b, BOBBER_R, Color("e43b44"))
	canvas.draw_rect(Rect2(b.x - BOBBER_R, b.y - 1, BOBBER_R * 2.0, 2), WHITE)
	for pc in pieces:
		var heavy: bool = float(pc.get("mass", 1.0)) > 1.0
		var tint := Color("c0cbdc") if int(pc.r * 10) % 2 else Color("8f563b")
		if heavy:   # a heavy log or a thick block of ice: darker, with a rim
			tint = tint.darkened(0.35)
		canvas.draw_circle(pc.p, pc.r, tint)
		if heavy:
			ring(canvas, pc.p, pc.r, Color(0, 0, 0, 0.6), 1.5)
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


## The nearest piece heading for the bobber, or null: still coming closer,
## and on a way that passes near it (from any side since #684).
func _threat() -> Variant:
	var b := bobber()
	var found: Variant = null
	var nearest := INF
	for pc in pieces:
		if pc.hit:
			continue
		var v: Vector2 = pc.v
		var to_b: Vector2 = b - pc.p
		if v.length_squared() < 1.0 or to_b.dot(v) <= 0.0:
			continue   # going away
		var u: float = to_b.dot(v) / v.length_squared()
		var miss: float = (pc.p + v * u).distance_to(b)
		var d: float = to_b.length()
		if d < nearest and miss < 30.0:
			nearest = d
			found = pc
	return found


## Where the net should be: just in front of the nearest piece heading for
## the bobber, between them; null when nothing is.
func _guard_spot() -> Variant:
	var pc: Variant = _threat()
	if pc == null:
		return null
	var toward: Vector2 = (bobber() - pc.p).normalized()
	return pc.p + toward * (pc.r + net_r() - 2.0)
