extends FightMode
## Crab Thieves (issue #168, Deo's WhackAMole; chapter 11): crabs pop out
## of the holes around the fish on the hook. Tap each one before it takes a
## bite of it. A crab tapped fills the meter; one that gets a bite drains
## it, and so does tapping an empty hole. Up to two fingers, touched right
## under the finger.
##
## On a controller each hole has a button, placed as the holes are round the
## fish (#600; Deovandski: "On controller, map a hole to a button"): Y the top,
## R1 upper right, B lower right, A the bottom, X lower left, L1 upper left;
## the glyphs sit by the holes. A mouse plays alone: no CPU on a second
## finger ("we don't need two inputs or the CPU assistance on mouse").

const HOLES := 6
## A controller's button for each hole, clockwise from the top (#600).
const HOLE_BUTTONS := [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER]

var crabs: Array = []   # {hole, up (seconds left), done}
var _next := 0.5


func max_fingers() -> int:
	return 2


func hole(i: int) -> Vector2:
	var a := -PI / 2.0 + i * TAU / HOLES
	return center() + Vector2(cos(a) * side * 0.36, sin(a) * side * 0.34)


func _busy(i: int) -> bool:
	for c in crabs:
		if c.hole == i and not c.done:
			return true
	return false


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := _pad_meter
	_pad_meter = 0.0
	_next -= delta
	if _next <= 0.0:
		_next = num("spacing", 0.9) * rng.randf_range(0.7, 1.3)
		var i := rng.randi_range(0, HOLES - 1)
		if not _busy(i):
			crabs.append({"hole": i, "up": num("up", 1.2), "done": false, "t": 0.0})
	for c in crabs:
		c.t += delta
		if c.done:
			continue
		c.up -= delta
		if c.up <= 0.0:
			c.done = true
			out -= num("drain", 0.08)
			judge(0.0)
			pop(hole(c.hole), tr("A bite out of your fish!"), RED)
			sfx("miss")
	crabs = crabs.filter(func(c): return not c.done)
	return out


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	for c in crabs:
		if not c.done and at.distance_to(hole(c.hole)) <= num("reach", 12.0):
			c.done = true
			c.up = 0.0
			judge(1.0)
			pop(hole(c.hole) + Vector2(0, -10), tr("Bonk!"), GREEN)
			sfx("hit")
			return num("fill", 0.07)
	judge(0.0)
	sfx("miss")
	return -num("drain", 0.08) * 0.4


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var spots := range(HOLE_BUTTONS.size()).map(func(i): return hole(i))
	return {"lit": nearest_button(hands[0].at, spots, HOLE_BUTTONS) if hands[0].down else []}


## A controller (#600): a button per hole taps that hole.
func pad_buttons() -> Array:
	return HOLE_BUTTONS


func pad_button(button: int, pressed: bool) -> void:
	var i := HOLE_BUTTONS.find(button)
	if pressed and i >= 0:
		_pad_meter += touch(0, hole(i), true)


var _pad_meter := 0.0   # what a controller's presses did since the last step


func has_autoplay() -> bool:
	return true


## Taps a crab once it has been up a moment (a person's reaction).
func autoplay(_delta: float) -> Dictionary:
	for c in crabs:
		if not c.done and c.t > 0.25:
			var at := hole(c.hole)
			return {"touches": [[0, at, true], [0, at, false]]}
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := center()
	var k := side / 120.0 * 1.5      # big enough to read, on any box size
	if prize != null:
		# A land game's prize instead of the fish (Shoo the Soreno's sack, #752).
		var s := prize.get_size() * roundf(k)
		canvas.draw_texture_rect(prize, Rect2((c - s / 2.0).round(), s), false)
		_draw_holes(canvas)
		return
	# The hooked fish in the middle, hanging from the line (#180), wriggling.
	var sway := sin(time * 5.0) * 0.25
	var hook := c + Vector2(0, -12.0 * k)
	canvas.draw_line(Vector2(c.x, 0), hook, Color(1, 1, 1, 0.5), 1.0)
	canvas.draw_arc(hook + Vector2(-2, 3) * k, 2.5 * k, 0.0, PI, 8, Color("c0cbdc"), 1.0)
	var d := Vector2(sin(sway), cos(sway))           # head up at the hook, tail down
	var fish_body := hook + d * 8.0 * k
	canvas.draw_circle(fish_body, 4.5 * k, Color("c0cbdc"))
	canvas.draw_circle(hook + d * 3.5 * k, 3.0 * k, Color("c0cbdc"))
	var tail := hook + d * 12.5 * k
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail + (d * 4.0 + d.orthogonal() * 4.0) * k, tail + (d * 4.0 - d.orthogonal() * 4.0) * k]), Color("8b9bb4"))
	canvas.draw_circle(hook + (d * 3.0 + d.orthogonal() * 1.5) * k, 0.8 * k, Color("181425"))
	_draw_holes(canvas)


## The holes, their buttons and whatever is up out of them.
func _draw_holes(canvas: CanvasItem) -> void:
	for i in HOLES:
		var h := hole(i)
		canvas.draw_circle(h, 7.0, Color(0, 0, 0, 0.4))
	if on_buttons:
		# Each hole's button, just outside it (#600).
		for i in HOLES:
			var g := button_glyph(HOLE_BUTTONS[i])
			var out_dir := (hole(i) - center()).normalized()
			canvas.draw_texture(g, (hole(i) + out_dir * 13.0 - g.get_size() / 2.0).round(), Color(1, 1, 1, 0.8))
	for crab in crabs:
		if crab.done:
			continue
		var h := hole(crab.hole)
		var rise := clampf(crab.t / 0.15, 0.0, 1.0)
		var body := h + Vector2(0, -2.0 * rise)
		# A land game (Shoo the Soreno, #752; Scare Them Off until #754) draws its marker instead,
		# on a pale patch so the dark beast reads against the dark hole.
		if hero != null:
			canvas.draw_circle(body, 7.0, Color(0.9, 0.85, 0.7, 0.45))
		if draw_hero(canvas, body):
			progress_arc(canvas, h, 9.0, crab.up / num("up", 1.2), FAINT, 1.0)
			continue
		canvas.draw_circle(body, 4.0 + rise, Color("e43b44"))
		for s in [-1.0, 1.0]:
			canvas.draw_circle(body + Vector2(6.0 * s, -2.0), 2.0, Color("e43b44"))
			canvas.draw_line(body + Vector2(3.0 * s, -3.0), body + Vector2(2.0 * s, -6.0), WHITE, 1.0)
		# How long until it takes a bite.
		progress_arc(canvas, h, 9.0, crab.up / num("up", 1.2), FAINT, 1.0)


## The touch standard (#333): every crab that's out, the one about to bite first.
func targets() -> Array:
	var out := crabs.filter(func(c): return not c.done)
	out.sort_custom(func(a, b): return a.up < b.up)
	return out.map(func(c): return {"at": hole(c.hole), "radius": num("reach", 12.0) - 2.0})
