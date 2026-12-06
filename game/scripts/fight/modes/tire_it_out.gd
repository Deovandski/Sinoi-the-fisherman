extends FightMode
## Tire It Out (issue #168, Deo's DinoAmbush, the runner game turned round;
## chapter 11): the fish runs on its own, weaving, and makes for open water
## at the top of the box. Tap to throw a pebble: it lands where you tapped a
## moment later, and a splash close enough turns the fish back towards the
## net at the bottom and tires it (fills the meter). Every throw costs
## stamina, which comes back slowly; if the fish reaches open water, the
## meter drains.

const FLIGHT := 0.35
const NET_Y := 0.92

var fish := Vector2(60, 70)
var heading := Vector2.UP
var stamina := 1.0
var pebbles: Array = []   # {at, t}
var _turn := 0.0
var _splashes: Array = []   # [at, time left]


func _start() -> void:
	fish = Vector2(side / 2.0, side * 0.6)
	heading = Vector2(rng.randf_range(-0.5, 0.5), -1.0).normalized()


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	stamina = minf(stamina + num("regen", 0.25) * delta, 1.0)
	# Weave: drift the heading, always back towards the top.
	_turn -= delta
	if _turn <= 0.0:
		_turn = rng.randf_range(0.3, 0.9)
		var want := Vector2(rng.randf_range(-1.0, 1.0), -1.0).normalized()
		heading = heading.lerp(want, num("weave", 0.6)).normalized()
	heading = heading.lerp(Vector2.UP, 0.4 * delta).normalized()
	fish += heading * num("speed", 30.0) * delta
	if fish.x < 8.0 or fish.x > side - 8.0:
		heading.x = -heading.x
		fish.x = clampf(fish.x, 8.0, side - 8.0)
	if fish.y > side * NET_Y - 6.0:
		heading.y = -absf(heading.y)
		fish.y = side * NET_Y - 6.0
	if fish.y < 4.0:
		out -= num("drain", 0.08)
		judge(0.0)
		pop(Vector2(fish.x, 12.0), tr("It ran for open water!"), RED)
		sfx("miss")
		fish = Vector2(side / 2.0, side * 0.6)
		heading = Vector2(rng.randf_range(-0.5, 0.5), -1.0).normalized()
	for pb in pebbles:
		pb.t -= delta
		if pb.t <= 0.0:
			_splashes.append([pb.at, 0.5])
			var d: float = pb.at.distance_to(fish)
			if d <= num("scare", 18.0):
				# Turned back towards the net, away from the splash.
				heading = (Vector2(fish.x - pb.at.x, absf(fish.y - pb.at.y) + 10.0)).normalized()
				heading.y = absf(heading.y)
				out += num("fill", 0.09) * (1.0 - d / num("scare", 18.0) * 0.5)
				judge(1.0)
				pop(fish + Vector2(0, -10), tr("Turned back!"), GREEN)
				sfx("hit")
			else:
				judge(0.0)
				sfx("tock")
	pebbles = pebbles.filter(func(pb): return pb.t > 0.0)
	for s in _splashes:
		s[1] -= delta
	_splashes = _splashes.filter(func(s): return s[1] > 0.0)
	return out


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	var cost := num("cost", 0.3)
	if stamina < cost:
		pop(at, tr("Too tired"), RED)
		return 0.0
	stamina -= cost
	pebbles.append({"at": at, "t": FLIGHT})
	sfx("tick")
	return 0.0


func has_autoplay() -> bool:
	return true


## Throws where the fish will be when the pebble lands, once it's heading
## for open water and there's stamina for it.
func autoplay(_delta: float) -> Dictionary:
	if not pebbles.is_empty() or stamina < num("cost", 0.3) or heading.y > -0.2:
		return {}
	if fish.y > side * 0.55:
		return {}
	var at := fish + heading * num("speed", 30.0) * FLIGHT
	return {"touches": [[0, at, true], [0, at, false]]}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# Open water at the top, the net at the bottom.
	canvas.draw_line(Vector2(0, 2), Vector2(side, 2), Color(RED, 0.5), 1.0)
	var ny := side * NET_Y
	for x in range(0, int(side), 6):
		canvas.draw_line(Vector2(x, ny), Vector2(x + 3, side), Color(WHITE, 0.25), 1.0)
		canvas.draw_line(Vector2(x + 3, ny), Vector2(x, side), Color(WHITE, 0.25), 1.0)
	for s in _splashes:
		ring(canvas, s[0], 3.0 + (0.5 - s[1]) * 24.0, Color(WHITE, s[1] * 2.0))
	for pb in pebbles:
		var h: float = pb.t / FLIGHT
		canvas.draw_circle(pb.at, 1.0 + h * 2.0, Color("8b9bb4"))
	var a := heading.angle()
	var d := Vector2(cos(a), sin(a))
	if not draw_hero(canvas, fish - d * 3.0, d.x < 0.0):
		canvas.draw_circle(fish, 4.0, Color(0, 0, 0, 0.45))
		canvas.draw_circle(fish - d * 4.0, 3.0, Color(0, 0, 0, 0.45))
		canvas.draw_colored_polygon(PackedVector2Array([fish - d * 6.0, fish - d * 10.0 + d.orthogonal() * 3.0, fish - d * 10.0 - d.orthogonal() * 3.0]), Color(0, 0, 0, 0.45))
	# Stamina, bottom left.
	canvas.draw_rect(Rect2(4, side - 6, 30, 3), Color(0, 0, 0, 0.4))
	canvas.draw_rect(Rect2(4, side - 6, 30 * stamina, 3), GOLD if stamina >= num("cost", 0.3) else RED)


## The touch standard (#333): ahead of the fish while it heads for open water
## and there's stamina for a throw.
func targets() -> Array:
	if not pebbles.is_empty() or stamina < num("cost", 0.3) or heading.y > -0.2 or fish.y > side * 0.55:
		return []
	return [{"at": clamp_in_pad(fish + heading * num("speed", 30.0) * FLIGHT, 6.0), "radius": 10.0}]
