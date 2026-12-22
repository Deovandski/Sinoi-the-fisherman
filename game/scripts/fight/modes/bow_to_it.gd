extends FightMode
## Bow to It (issue #1023; the mini game review of 2026-12-22, item N3,
## approved by Deovandski): a fish that leaps. Hold to keep the line tight;
## a shadow rises, and when the fish leaves the water let go, so the line
## goes slack and it can't throw the hook. Hold again as it splashes down.
## The Tarukapa's own lore: it drags you under "until you bow". Anglers bow
## to a jumping tarpon the same way.
##
## A tight line fills the meter slowly, a good bow fills a big step. Holding
## through a leap snaps progress back; so does staying slack while it swims,
## slowly. Leaping Catch (cut, #180) was tapping the top of the jump: here
## the right move is to give line.
##
## One finger, held or lifted anywhere (a Timing game: a mouse and a
## controller's A play it at a fixed spot, #600). Harder: a shorter warning, a
## shorter leap, shadows that turn back, and a second leap right after the
## first. Generous timing widens `react` and `catch` (access.json).

const WATER_LINE := 0.46      # the surface, as a share of the box
const FISH := Color("8fb3c9")
const FISH_DARK := Color("3d5a6c")

enum Phase { SWIM, RISE, LEAP, LAND }

var phase := Phase.SWIM
var left := 0.0               # seconds left of this phase
var length := 1.0             # how long this phase lasts in all
var held := false
var bowed := false            # let go in time for this leap
var fake := false             # this shadow turns back
var again := false            # this leap is the second of a pair
var fish_x := 0.6             # where it swims, a share of the box
var _way := 1.0
var _splash := 0.0


func max_fingers() -> int:
	return 1


func _start() -> void:
	_swim(1.0)


func _begin(p: Phase, seconds: float) -> void:
	phase = p
	length = maxf(seconds, 0.01)
	left = length


func _swim(share := -1.0) -> void:
	again = false
	_begin(Phase.SWIM, num("swim", 1.7) * (share if share > 0.0 else rng.randf_range(0.7, 1.3)))


func _rise(p_again := false) -> void:
	again = p_again
	fake = not again and rng.randf() < num("fake", 0.0)
	_begin(Phase.RISE, num("warn", 0.6) * (0.75 if again else 1.0))
	sfx("tick")


func fixed_spot() -> Vector2:
	return Vector2(side * 0.5, side * 0.84)


## Where the line should be now: tight while it's in the water, slack while
## it's in the air.
func wants_hold() -> bool:
	return phase != Phase.LEAP


## The line's colour when it's right is what counts in high contrast (#610).
func contrast_match() -> Color:
	return GREEN


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	held = pressed
	return 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	held = not fingers.is_empty()
	var out := 0.0
	left -= delta
	_splash = maxf(_splash - delta, 0.0)
	fish_x += _way * 0.07 * delta
	if fish_x > 0.78 or fish_x < 0.45:
		_way = -_way
		fish_x = clampf(fish_x, 0.45, 0.78)
	match phase:
		Phase.SWIM:
			out += _tight(delta)
			if left <= 0.0:
				_rise()
		Phase.RISE:
			out += _tight(delta)
			if left <= 0.0:
				if fake:
					_swim()
				else:
					bowed = false
					_begin(Phase.LEAP, num("air", 1.1))
					_splash = 0.3
					sfx("tock")
		Phase.LEAP:
			var flown := length - left
			if held and flown > num("react", 0.4):
				# Still pulling (or pulling again too soon): the hook tears loose.
				out -= num("snap", 0.12)
				judge(0.0)
				pop(leap_at(), tr("Snap!"), RED)
				sfx("miss")
				_splash = 0.3
				_swim()
			elif not held:
				bowed = true
			if phase == Phase.LEAP and left <= 0.0:
				_splash = 0.35
				_begin(Phase.LAND, num("catch", 0.5))
		Phase.LAND:
			if held:
				if bowed:
					out += num("fill", 0.2)
					judge(1.0)
					pop(leap_at(), tr("Bowed!"), GREEN)
					sfx("hit")
				if not again and rng.randf() < num("double", 0.0):
					_rise(true)
				else:
					_swim()
			elif left <= 0.0:
				# Slack too long: no harm, but the bow is wasted.
				judge(0.3)
				pop(leap_at(), tr("Too slow!"), GOLD)
				_swim()
	return out


## The line while the fish is in the water: tight fills, slack drains.
func _tight(delta: float) -> float:
	judge(1.0 if held else 0.0, delta * 0.3)
	return num("hold", 0.03) * delta if held else -num("slack", 0.05) * delta


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	match phase:
		Phase.SWIM:
			cue = "" if held else tr("Hold!")
		Phase.RISE:
			cue = tr("Here it comes…")
		Phase.LEAP:
			cue = tr("Let go!")
		Phase.LAND:
			cue = tr("Hold!")
	return out


func has_autoplay() -> bool:
	return true


func autoplay(_delta: float) -> Dictionary:
	# Lets go as it leaves the water, and holds again once it's back in.
	return {"fingers": {0: fixed_spot()} if wants_hold() else {}}


func water_y() -> float:
	return side * WATER_LINE


## Where the fish is: deep, rising, or on its arc over the water.
func leap_at() -> Vector2:
	var y := side * 0.8
	match phase:
		Phase.RISE:
			var u := 1.0 - left / length
			if fake:   # it turns back halfway
				u = 1.2 * minf(u, 1.0 - u)
			y = lerpf(side * 0.8, water_y() + 5.0, clampf(u, 0.0, 1.0))
		Phase.LEAP:
			var u := 1.0 - left / length
			y = water_y() + 5.0 - sin(u * PI) * side * 0.33
		Phase.LAND:
			y = water_y() + 7.0
	return Vector2(side * fish_x, y)


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var k := side / 120.0
	var wy := water_y()
	# The water under the surface, and the surface.
	canvas.draw_rect(Rect2(0, wy, side, side - wy), Color(0.07, 0.31, 0.54, 0.3))   # faint: a solid fill hides the fish on the LCD
	var pts := PackedVector2Array()
	for i in 31:
		var x := side * i / 30.0
		pts.append(Vector2(x, wy + sin(x * 0.12 + time * 2.0) * 1.2))
	canvas.draw_polyline(pts, Color("c0cbdc"), 1.0)
	var at := leap_at()
	# The rod from the boat's side: up and bent while tight, bowed while slack.
	var base := Vector2(4.0 * k, wy + 2.0 * k)
	var tip := Vector2(30.0, 16.0) * k if held else Vector2(38.0, 34.0) * k
	canvas.draw_polyline(PackedVector2Array([base, base.lerp(tip, 0.55) + Vector2(-3.0, -5.0) * k, tip]), Color("c8a26a"), 2.0)
	# The line: straight when tight, hanging when slack; green while it's right.
	var ok := held == wants_hold()
	var ink := GREEN if ok else RED
	if held:
		canvas.draw_line(tip, at, ink, 1.0)
	else:
		var line := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			line.append(tip.lerp(at, u) + Vector2(0, sin(u * PI) * 14.0 * k))
		canvas.draw_polyline(line, ink, 1.0)
	# The fish: a shadow that grows as it rises, itself in the air.
	if phase == Phase.LEAP:
		var u := 1.0 - left / length
		_fish(canvas, at, -0.9 + 1.8 * u, k)
	else:
		var near := clampf(1.0 - (at.y - wy) / (side * 0.8 - wy), 0.0, 1.0)
		var body := PackedVector2Array()
		for i in 14:
			var a := i * TAU / 14.0
			body.append(at + Vector2(cos(a) * lerpf(8.0, 13.0, near), sin(a) * lerpf(2.5, 5.0, near)) * k)
		canvas.draw_colored_polygon(body, Color(FISH, lerpf(0.5, 0.95, near)))
		if phase == Phase.RISE:
			ring(canvas, Vector2(at.x, wy), (4.0 + 10.0 * (1.0 - left / length)) * k, Color(GOLD, 0.8), 1.0)
	if _splash > 0.0:
		for i in 6:
			var dx := (i - 2.5) * 5.0 * k
			var up := sin(_splash / 0.35 * PI) * (10.0 - absf(i - 2.5) * 2.0) * k
			canvas.draw_rect(Rect2(Vector2(side * fish_x + dx, wy - up).round(), Vector2(2, 3)), WHITE)


func _fish(canvas: CanvasItem, at: Vector2, tilt: float, k: float) -> void:
	if fish_art != null:
		var s := fish_art.get_size() * 1.5 * k
		canvas.draw_set_transform(at, tilt)
		canvas.draw_texture_rect(fish_art, Rect2(-s / 2.0, s), false)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var pts := PackedVector2Array()
	for i in 14:
		var a := i * TAU / 14.0
		pts.append(at + (Vector2(cos(a) * 12.0, sin(a) * 5.0) * k).rotated(tilt))
	var back := at + Vector2(-12.0 * k, 0).rotated(tilt)
	canvas.draw_colored_polygon(PackedVector2Array([back, back + (Vector2(-7, -5) * k).rotated(tilt), back + (Vector2(-7, 5) * k).rotated(tilt)]), FISH_DARK)
	canvas.draw_colored_polygon(pts, FISH)
	canvas.draw_circle(at + (Vector2(7, -1.5) * k).rotated(tilt), 1.0 * k, Color("0e0a14"))
