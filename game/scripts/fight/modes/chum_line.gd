extends FightMode
## Chum Line (issue #739; proposals doc F6, approved by Deovandski with no
## changes): a game of restraint before a big fish. Tap to drop chum: the big
## shadow comes closer. Too much chum at once and a swarm of small fish boils
## up round the bait, and the big one leaves. When the big shadow sits in the
## middle ring, hold to set the hook.
##
## Nothing else in the fight box punishes doing too much. The scraps are the
## Fried Fish Balls' (World Lore, Kingdoms.md); chumming itself is the game's.
##
## One finger, tapped or held anywhere (a Timing game: a mouse and a
## controller's A play it at the box's middle, #600). A press shorter than
## `tap_max` drops chum; one held `hook` seconds sets the hook.
##
## Harder: a smaller safe chum budget (`limit`), a shyer big fish (it drifts
## away faster), a smaller ring and a longer hold.

const SHADOW := Color(0.05, 0.07, 0.12, 0.75)
const SMALL := Color("c0cbdc")

var dist := 1.0           # the big shadow: 1 at the edge, 0 on the bait
var angle := 0.0          # where round the bait it swims
var swarm := 0.0          # how many small fish the chum has brought
var _held := -1.0         # how long the finger has been down (-1: up)
var _bits: Array = []     # chum sinking: {x, y}
var _fled := 0.0          # seconds since the big one fled (it swims back)


func max_fingers() -> int:
	return 1


func _start() -> void:
	dist = 1.0
	angle = rng.randf() * TAU


func ring_radius() -> float:
	return side * 0.4 * num("centre", 0.2)


func shadow_at() -> Vector2:
	return center() + Vector2(cos(angle), sin(angle) * 0.8) * side * 0.4 * dist


func centred() -> bool:
	return dist <= num("centre", 0.2)


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	angle += delta * (0.6 + 0.4 * (1.0 - dist))
	# Shy: it drifts away unless the chum keeps it coming.
	dist = minf(dist + num("drift", 0.05) * delta, 1.0)
	swarm = maxf(swarm - num("calm", 0.7) * delta, 0.0)
	if _fled > 0.0:
		_fled -= delta
	for b in _bits:
		b.y += 30.0 * delta
	_bits = _bits.filter(func(b): return b.y < center().y)
	cue = ""
	if not fingers.is_empty() and _held >= 0.0:
		_held += delta
		if _held > num("tap_max", 0.22):
			cue = tr("Hold…")
			if _held >= num("hook", 0.4):
				_held = -1.0   # one hook per hold
				out += _set_hook()
	return out


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if pressed:
		_held = 0.0
		return 0.0
	var out := 0.0
	if _held >= 0.0 and _held <= num("tap_max", 0.22):
		out = _chum()
	elif _held >= 0.0:
		# Held, but let go before the hook was set.
		judge(0.0, 0.25)
		pop(center() + Vector2(0, -16), tr("Hold longer!"), GOLD)
	_held = -1.0
	return out


## A handful of chum: the big one comes closer, and the small fish gather.
func _chum() -> float:
	_bits.append({"x": center().x + rng.randf_range(-6, 6), "y": 2.0})
	sfx("tick")
	if _fled > 0.0:
		return 0.0   # it's gone for now: the chum only feeds the small fry
	dist = maxf(dist - num("pull", 0.2), 0.0)
	swarm += 1.0
	if swarm > num("limit", 4.0):
		# Overdone: the swarm boils up and the big one leaves.
		swarm = num("limit", 4.0) * 0.5
		dist = 1.0
		_fled = 1.2
		judge(0.0)
		pop(center() + Vector2(0, -16), tr("Too much! It left."), RED)
		sfx("miss")
		return -num("drain", 0.1)
	return 0.0


## The hold: hooked if the big one sits in the ring, else it's spooked.
func _set_hook() -> float:
	if centred() and _fled <= 0.0:
		judge(1.0)
		pop(center() + Vector2(0, -16), tr("Hooked!"), GREEN)
		sfx("hit")
		dist = 1.0
		swarm = 0.0
		angle = rng.randf() * TAU
		return num("fill", 0.3)
	judge(0.0, 0.5)
	pop(center() + Vector2(0, -16), tr("Too soon!"), GOLD)
	sfx("miss")
	dist = minf(dist + 0.25, 1.0)
	return -num("drain", 0.1) * 0.5


func has_autoplay() -> bool:
	return true


var _auto_down := false
var _auto_wait := 0.0
var _auto_hold := 0.0


## Chums while the swarm is small, waits when it's big, and holds once the big
## one is well inside the ring.
func autoplay(delta: float) -> Dictionary:
	var at := center()
	_auto_wait -= delta
	if _auto_down:
		_auto_hold += delta
		if _auto_hold >= num("hook", 0.4) + 0.1:   # long enough to set the hook
			_auto_down = false
			return {"touches": [[0, at, false]]}
		return {"fingers": {0: at}}
	if dist <= num("centre", 0.2) * 0.8 and _fled <= 0.0:
		_auto_down = true
		_auto_hold = 0.0
		return {"touches": [[0, at, true]], "fingers": {0: at}}
	if _auto_wait <= 0.0 and swarm < num("limit", 4.0) - 1.0:
		_auto_wait = 0.3
		return {"touches": [[0, at, true], [0, at, false]]}
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := center()
	var k := side / 120.0
	# The line down to the bait, and the ring the big one must reach.
	canvas.draw_line(Vector2(c.x, 0), c, Color(1, 1, 1, 0.5), 1.0)
	ring(canvas, c, ring_radius(), GOLD if centred() else FAINT, 1.0)
	canvas.draw_circle(c, 2.0 * k, GOLD)
	# The big shadow: a long dark fish shape, nose to the bait.
	var at := shadow_at()
	var dir := (c - at).normalized() if at.distance_to(c) > 0.5 else Vector2.RIGHT
	var body := PackedVector2Array()
	for i in 12:
		var a := i * TAU / 12.0
		var p := Vector2(cos(a) * 14.0, sin(a) * 6.0) * k
		body.append(at + p.rotated(dir.angle()))
	canvas.draw_colored_polygon(body, SHADOW)
	var tail := at - dir * 15.0 * k
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail - (dir * 6.0 + dir.orthogonal() * 5.0) * k, tail - (dir * 6.0 - dir.orthogonal() * 5.0) * k]), SHADOW)
	# The small fish the chum brought, round the bait; red as they near too many.
	var danger := swarm / maxf(num("limit", 4.0), 0.1) > 0.7
	var n := int(ceil(swarm * 2.0))
	for i in n:
		var a := time * 2.5 + i * 2.4
		var r := (8.0 + float(i % 3) * 4.0) * k
		canvas.draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * r - Vector2(1.5, 1), Vector2(3, 2)), RED if danger else SMALL)
	for b in _bits:
		canvas.draw_rect(Rect2(Vector2(b.x, b.y), Vector2(2, 2)), GOLD)
	# The hold, as it fills.
	if _held > num("tap_max", 0.22):
		progress_arc(canvas, c, 10.0 * k, _held / num("hook", 0.4), GREEN, 2.0)
