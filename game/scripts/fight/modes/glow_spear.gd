extends FightMode
## Glow Spear (issue #738; proposals doc F5, approved by Deovandski with no
## changes): spearfishing where the fish shows where the light bends it, not
## where it is. Each fish glows as it swims across; its real body is a little
## ahead of and below the glowing image, the more the deeper it swims. Tap
## there to spear it.
##
## World Lore: Fost stones glow with water and salt, and Kasabodi has a Shine
## Sense (Fauna.md, Natural and Crafted Resources.md); Fost Run's shiny fish
## are #360.
##
## A hit fills the meter and shows the real fish (green); a miss shows where
## it really was (red) and drains a little; a fish that swims off drains a
## little too. Easy: a faint mark where to aim, so it's learned in a try or
## two. Harder: deeper fish (a bigger bend), faster fish, and a ripple that
## shifts the bend as it goes.
##
## One finger, a tap (a Tap game). A controller moves the finger with the
## stick and throws with A, as every Tap game; Generous timing widens `reach`.

const GLOW := Color("22d3ee")
const BODY := Color(0.05, 0.07, 0.12, 0.85)

var fish := {}             # {x, y (the real body), dir, depth 0..1, t}
var shown := {}            # the last throw: {at, real, hit, t}


func max_fingers() -> int:
	return 1


func surface() -> float:
	return side * 0.18


func _start() -> void:
	_next_fish()


func _next_fish() -> void:
	var dir := 1.0 if rng.randf() < 0.5 else -1.0
	var depth := rng.randf_range(num("depth_min", 0.3), num("depth_max", 0.7))
	var y := surface() + (side - surface() - 10.0) * depth
	fish = {"x": -10.0 if dir > 0.0 else side + 10.0, "y": y, "dir": dir, "depth": depth, "t": 0.0}


## How far the light bends the image off the real fish, in pad pixels.
func bend() -> Vector2:
	var d := float(fish.get("depth", 0.5))
	var ripple := sin(time * 2.6) * num("ripple", 0.0)
	return Vector2(float(fish.dir) * (num("ahead", 6.0) * d + ripple), num("lift", 10.0) * d + ripple * 0.5)


## Where the fish really is, and where its glowing image shows.
func real_at() -> Vector2:
	return Vector2(float(fish.x), float(fish.y))


func image_at() -> Vector2:
	var b := bend()
	return real_at() - b


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	fish.t = float(fish.t) + delta
	fish.x = float(fish.x) + float(fish.dir) * num("speed", 20.0) * delta
	if (float(fish.dir) > 0.0 and float(fish.x) > side + 12.0) or (float(fish.dir) < 0.0 and float(fish.x) < -12.0):
		# It swam off.
		out -= num("drain", 0.06) * 0.5
		judge(0.0, 0.5)
		pop(Vector2(side * 0.5, surface() + 8.0), tr("It got away!"), RED)
		_next_fish()
	if not shown.is_empty():
		shown.t = float(shown.t) - delta
		if float(shown.t) <= 0.0:
			shown = {}
	return out


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed or at.y < surface():
		return 0.0
	var real := real_at()
	var hit := at.distance_to(real) <= num("reach", 9.0)
	shown = {"at": at, "real": real, "hit": hit, "t": 0.6}
	if hit:
		judge(1.0)
		pop(real + Vector2(0, -12), tr("Speared!"), GREEN)
		sfx("hit")
		_next_fish()
		return num("fill", 0.14)
	judge(0.0)
	pop(at + Vector2(0, -12), tr("Missed: the light bends!"), RED)
	sfx("miss")
	return -num("drain", 0.06)


func has_autoplay() -> bool:
	return true


## Throws at the real fish once it has been in view a moment (a person
## sizes it up first), when it's well inside the box.
func autoplay(_delta: float) -> Dictionary:
	var real := real_at()
	if float(fish.t) > 0.6 and real.x > 8.0 and real.x < side - 8.0:
		return {"touches": [[0, real, true], [0, real, false]]}
	return {}


## The touch standard (#333): where to throw, only while the hint is on
## (the easy end). Higher up the corner arrows would give the bend away, and
## working it out is the game.
func targets() -> Array:
	var real := real_at()
	if num("hint", 0.0) <= 0.5 or real.x < 0.0 or real.x > side:
		return []
	return [{"at": real, "radius": num("reach", 9.0) - 1.0}]


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var k := side / 120.0
	# The surface and the light coming down through it.
	canvas.draw_line(Vector2(0, surface()), Vector2(side, surface()), Color(1, 1, 1, 0.6), 1.0)
	for i in 4:
		var x := side * (0.15 + 0.23 * i) + sin(time * 0.7 + i) * 4.0
		canvas.draw_line(Vector2(x, surface()), Vector2(x + 14.0, side), Color(GLOW.r, GLOW.g, GLOW.b, 0.08), 6.0)
	# The glowing image the light makes: a shimmering outline.
	var img := image_at()
	var dir := float(fish.dir)
	var shimmer := 0.6 + 0.4 * sin(time * 9.0)
	_fish_shape(canvas, img, dir, k, Color(GLOW.r, GLOW.g, GLOW.b, shimmer), false)
	# Easy: a faint mark where the fish really is (learned in a try or two).
	if num("hint", 0.0) > 0.5:
		ring(canvas, real_at(), 3.0 * k, Color(1, 1, 1, 0.35), 1.0)
		canvas.draw_line(img, real_at(), Color(1, 1, 1, 0.2), 1.0)
	# The last throw: the spear's point, and where the fish really was.
	if not shown.is_empty():
		var at: Vector2 = shown.at
		canvas.draw_line(Vector2(at.x - 6.0 * dir, surface()), at, WHITE, 1.0)
		if bool(shown.hit):
			_fish_shape(canvas, shown.real, dir, k, GREEN, true)
		else:
			_fish_shape(canvas, shown.real, dir, k, RED, false)


func _fish_shape(canvas: CanvasItem, at: Vector2, dir: float, k: float, color: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := i * TAU / 12.0
		pts.append(at + Vector2(cos(a) * 9.0 * dir, sin(a) * 4.0) * k)
	pts.append(pts[0])
	if filled:
		canvas.draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.6))
	canvas.draw_polyline(pts, color, 1.0)
	var tail := at - Vector2(9.0 * dir, 0) * k
	canvas.draw_polyline(PackedVector2Array([tail, tail + Vector2(-5.0 * dir, -4.0) * k, tail + Vector2(-5.0 * dir, 4.0) * k, tail]), color, 1.0)
