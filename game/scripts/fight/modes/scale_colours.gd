extends FightMode
## Scale Colours (issue #168, Color Switch style; chapter 11): the lure
## glows in one colour. Tap to kick it up through rings of fish scales; it
## only gets through the part of a ring in its own colour, so wait for it
## to spin round. A glowing fish between rings changes the lure's colour.
## Each ring passed fills the meter; the wrong colour knocks it back down
## and drains, and so does dropping out of the bottom.

const COLOURS := [Color("ffd166"), Color("ef476f"), Color("22d3ee"), Color("06d6a0")]
const RING_W := 4.0
const SPACING := 90.3     # 5% more room between rings than at first (#180)
const LURE_R := 2.5

var y := 0.0            # world height of the lure (up is negative)
var vy := 0.0
var colour := 0
var cam := 0.0          # world y at the top of the box
var rings: Array = []   # {y, angle, speed, passed_bottom, passed}
var switches: Array = []  # {y, colour, used}
var _hurt := 0.0


## The rings' size: bigger when easy, smaller when hard (#180). The kick
## (how bouncy the lure is) also grows with the difficulty.
func ring_r() -> float:
	return num("ring", 23.1)


func lure_x() -> float:
	return side / 2.0


func _start() -> void:
	y = side * 0.75
	cam = 0.0
	colour = rng.randi_range(0, 3)
	for k in 3:
		_add_ring(side * 0.75 - 60.0 - k * SPACING)


func _add_ring(at: float) -> void:
	var spd := num("spin", 1.2) * (1.0 if rng.randf() < 0.5 else -1.0)
	rings.append({"y": at, "angle": rng.randf() * TAU, "speed": spd, "passed_bottom": false, "passed": false})
	switches.append({"y": at - SPACING / 2.0, "colour": rng.randi_range(0, 3), "used": false})


## The colour of a ring's part at screen angle `a` (0 = right, PI/2 = down).
static func colour_at(ring_angle: float, a: float) -> int:
	return int(fposmod(a - ring_angle, TAU) / (TAU / 4.0)) % 4


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if pressed:
		vy = -num("kick", 150.0)
		sfx("tick")
	return 0.0


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	_hurt = maxf(_hurt - delta, 0.0)
	vy = minf(vy + num("gravity", 380.0) * delta, 220.0)
	var next := y + vy * delta
	for ring in rings:
		ring.angle = fposmod(ring.angle + ring.speed * delta, TAU)
		if ring.passed:
			continue
		var bottom: float = ring.y + ring_r()
		var top: float = ring.y - ring_r()
		# Crossing the bottom of the ring (going up) or its top.
		for edge in [[bottom, PI / 2.0, "passed_bottom"], [top, -PI / 2.0, ""]]:
			var e: float = edge[0]
			var crossing_up := y >= e and next < e
			var crossing_down := y <= e and next > e
			if not (crossing_up or crossing_down):
				continue
			if edge[2] == "" and not ring.passed_bottom:
				continue
			if colour_at(ring.angle, edge[1]) != colour:
				if _hurt <= 0.0:
					out -= num("drain", 0.08)
					judge(0.0)
					pop(Vector2(lure_x(), e - cam), tr("Wrong colour!"), RED)
					sfx("miss")
					_hurt = 0.4
				next = e + (3.0 if crossing_up else -3.0)
				vy = 60.0 if crossing_up else -60.0
			elif edge[2] != "" and crossing_up:
				ring.passed_bottom = true
			elif edge[2] == "" and crossing_up:
				ring.passed = true
				out += num("fill", 0.07)
				judge(1.0)
				sfx("hit")
			elif edge[2] != "" and crossing_down:
				ring.passed_bottom = false
	y = next
	for s in switches:
		if not s.used and absf(y - s.y) < 5.0:
			s.used = true
			colour = s.colour
			sfx("tock")
	# The camera follows the lure up, never down.
	cam = minf(cam, y - side * 0.6)
	if y > cam + side + 4.0:
		out -= num("drain", 0.08)
		judge(0.0)
		pop(Vector2(lure_x(), side - 10.0), tr("Dropped!"), RED)
		sfx("miss")
		y = cam + side - 10.0
		vy = -num("kick", 150.0)
	while rings[-1].y > cam - side:
		_add_ring(rings[-1].y - SPACING)
	rings = rings.filter(func(r): return r.y < cam + side + 40.0)
	switches = switches.filter(func(s): return s.y < cam + side + 40.0)
	return out


func has_autoplay() -> bool:
	return true


## Plays it the way a person learns to: hover under the next ring until
## its bottom shows the lure's colour on arrival, kick in, hover inside the
## ring until its top will show that colour, then kick out through it.
func autoplay(_delta: float) -> Dictionary:
	var ring: Dictionary = {}
	for r in rings:
		if not r.passed:
			ring = r
			break
	if ring.is_empty() or vy < 0.0:
		return {}
	var tap := {"touches": [[0, center(), true], [0, center(), false]]}
	var kick := num("kick", 150.0)
	var g := num("gravity", 380.0)
	var rise := kick * kick / (2.0 * g)
	var bottom: float = ring.y + ring_r()
	var top: float = ring.y - ring_r()
	var edge := top if ring.passed_bottom else bottom
	var facing := -PI / 2.0 if ring.passed_bottom else PI / 2.0
	# A kick from here reaches the edge: does it meet the lure's colour?
	if y - rise < edge - 3.0 and y > edge:
		var t := (kick - sqrt(maxf(kick * kick - 2.0 * g * (y - edge), 0.0))) / g
		var ok := true
		for dt in [-0.06, 0.0, 0.06]:
			if colour_at(ring.angle + float(ring.speed) * (t + dt), facing) != colour:
				ok = false
		if ok:
			return tap
	# Otherwise hover: kick just before falling so low that a kick couldn't
	# bring it back up (or out of the ring).
	var floor_y: float = (ring.y + rise - ring_r() + 3.0) if ring.passed_bottom else (bottom + rise + 4.0)
	if y >= floor_y:
		return tap
	return {}


## High contrast (#610): the lure's colour is the one that counts: the parts
## of the rings it can pass show white, the rest dark.
func contrast_match() -> Color:
	return COLOURS[colour]


## A controller's A and a mouse's click kick from the lure (#600).
func fixed_spot() -> Vector2:
	return Vector2(lure_x(), y - cam)


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	for r in rings:
		var c := Vector2(lure_x(), r.y - cam)
		if c.y < -ring_r() - 4.0 or c.y > side + ring_r() + 4.0:
			continue
		for k in 4:
			var a0: float = r.angle + k * TAU / 4.0
			canvas.draw_arc(c, ring_r(), a0 + 0.04, a0 + TAU / 4.0 - 0.04, 10, Color(COLOURS[k], 0.9), RING_W)
	for s in switches:
		if s.used:
			continue
		var p := Vector2(lure_x(), s.y - cam)
		canvas.draw_circle(p, 3.5, COLOURS[s.colour])
		canvas.draw_circle(p + Vector2(-3, 0), 2.0, COLOURS[s.colour])
	var lp := Vector2(lure_x(), y - cam)
	canvas.draw_circle(lp, LURE_R + 1.5, Color(COLOURS[colour], 0.3))
	canvas.draw_circle(lp, LURE_R, COLOURS[colour])
