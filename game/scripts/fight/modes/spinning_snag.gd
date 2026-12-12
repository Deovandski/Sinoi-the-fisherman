extends FightMode
## Spinning Snag (issue #168, Knife Hit style; chapter 11): a whirlpool
## spins a knot of kelp. Tap to throw a hook into it; it sticks where it
## lands and spins round with the knot. Never throw into a hook already
## there: a clash drains the meter. Set enough hooks and the knot is tied:
## a bonus, and a new knot (with a few old hooks already in it).
##
## Coloured wood (#618; Deovandski: "Spinning Snag will now get colored
## sections tied to chunks of the wood, and nails of different colors. A
## cartridge showing the colors and how the nails will appear to the right of
## the launcher (player)"): the knot is cut into 'chunks' coloured sections,
## and every hook has a colour; it holds only in wood of its own colour
## (within 'edge' of it). In other wood it glances off: a smaller drain than a
## clash, and the hook is spent. The cartridge beside the launcher shows the
## next hooks in the order they come.
##
## "For accessibility settings, take into account the options we are
## offering as well": each colour also has a shape (a dot, a triangle, a
## square, a diamond), on its wood, on the hook waiting and in the cartridge,
## so the colours never have to be told apart by colour alone; High contrast
## shows the waiting hook's colour white and the rest grey; Generous timing
## widens 'edge'; Left-handed layout puts the cartridge on the left.

const KNOT_Y := 0.38
const THROW_TIME := 0.12

var angle := 0.0                 # the knot's spin
var hooks: Array[float] = []     # angles on the knot (knot space)
var thrown := 0.0                # >0 while a hook flies
var _wait := 0.0
var _spin := 1.0
var _turn_at := 0.0
## The wood's sections, in knot space from angle 0: a colour index each.
var chunks: Array[int] = []
## Each hook's colour index, beside `hooks`.
var hook_colours: Array[int] = []
## The hook on the launcher (first) and the ones waiting in the cartridge.
var queue: Array[int] = []

## The colours of the wood and hooks, and the shape that goes with each.
const COLOURS := [GOLD, GREEN, CYAN, RED]
const CARTRIDGE := 4   # hooks shown waiting, besides the one on the launcher
const CUT := Color("0d1b26")   # the shapes and seams on the wood


func knot() -> Vector2:
	return Vector2(side / 2.0, side * KNOT_Y)


func radius() -> float:
	return side * 0.17


func _start() -> void:
	_new_knot()


## How many hooks are already in a new knot: none when easy, more as it
## gets harder (#180). They count towards the hooks a knot needs.
func _new_knot() -> void:
	hooks.clear()
	hook_colours.clear()
	# The wood: its sections in turn, never two of a colour side by side.
	var count := clampi(int(round(num("chunks", 2.0))), 1, COLOURS.size())
	var colours := range(COLOURS.size())
	colours.shuffle()
	var pick: Array = colours.slice(0, count) if count > 1 else [colours[0]]
	chunks.clear()
	var per := 2 if count <= 2 else 1   # two colours make four sections
	for k in per:
		for c in pick:
			chunks.append(int(c))
	# Spread evenly, then nudged, so they never start on top of each other.
	var stuck := int(num("stuck", 1.0))
	var start := rng.randf() * TAU
	for k in stuck:
		var at := fposmod(start + k * TAU / maxf(stuck, 1) + rng.randf_range(-0.3, 0.3), TAU)
		hooks.append(at)
		hook_colours.append(chunk_colour(at))
	queue.clear()
	_fill_queue()
	_spin = 1.0 if rng.randf() < 0.5 else -1.0
	_turn_at = rng.randf_range(2.0, 4.0)


## The colour index of the wood at knot angle `at`.
func chunk_colour(at: float) -> int:
	if chunks.is_empty():
		return 0
	var i := int(floor(fposmod(at, TAU) / (TAU / chunks.size())))
	return chunks[clampi(i, 0, chunks.size() - 1)]


## Whether a hook of colour `colour` holds at knot angle `at`: its own wood,
## or within 'edge' of it (Generous timing widens it).
func holds(colour: int, at: float) -> bool:
	var edge := num("edge", 0.08)
	return chunk_colour(at) == colour or chunk_colour(at - edge) == colour or chunk_colour(at + edge) == colour


## The hook on the launcher's colour index.
func current() -> int:
	if queue.is_empty():
		_fill_queue()   # only before the first knot; checked again after each landing
	return queue[0]


func _fill_queue() -> void:
	# A hook whose wood is full of hooks could never hold: it's swapped for a
	# colour with room (the cartridge shows the change).
	for i in queue.size():
		if not has_room(queue[i]):
			queue[i] = _pick_colour()
	while queue.size() < CARTRIDGE + 1:
		queue.append(_pick_colour())


func _pick_colour() -> int:
	var present: Array = []
	for c in chunks:
		if not present.has(c) and has_room(c):
			present.append(c)
	if present.is_empty():
		for c in chunks:
			if not present.has(c):
				present.append(c)
	return int(present[rng.randi() % present.size()]) if not present.is_empty() else 0


## Whether wood of colour `colour` still has a clear spot for a hook.
func has_room(colour: int) -> bool:
	var a := 0.0
	while a < TAU:
		if chunk_colour(a) == colour and chunk_colour(a - 0.15) == colour and chunk_colour(a + 0.15) == colour and not clashes(a):
			var clear := true
			for h in hooks:
				if absf(angle_difference(h, a)) < num("space", 0.35) + 0.12:
					clear = false
			if clear:
				return true
		a += 0.05
	return false


## High contrast (#610): the waiting hook's colour shows white.
func contrast_match() -> Color:
	return COLOURS[current()]


## How fast the knot turns now (it reverses now and then at higher levels).
func spin_speed() -> float:
	return num("spin", 2.0) * _spin


## The knot angle that's at the bottom (where a hook lands) at `t` seconds from now.
func landing_angle(after := 0.0) -> float:
	return fposmod(PI / 2.0 - (angle + spin_speed() * after), TAU)


func clashes(at: float) -> bool:
	for h in hooks:
		if absf(angle_difference(h, at)) < num("space", 0.35):
			return true
	return false


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if pressed and thrown <= 0.0:
		thrown = THROW_TIME
		_wait = 0.0
		sfx("tick")
	return 0.0


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	angle = fposmod(angle + spin_speed() * delta, TAU)
	_turn_at -= delta
	if _turn_at <= 0.0:
		_turn_at = rng.randf_range(1.5, 4.0)
		if rng.randf() < num("reverse", 0.0):
			_spin = -_spin
	if thrown > 0.0:
		thrown -= delta
		if thrown <= 0.0:
			var at := landing_angle()
			var colour := current()
			queue.pop_front()
			_fill_queue()
			if clashes(at):
				out -= num("drain", 0.1)
				judge(0.0)
				pop(knot() + Vector2(0, radius() + 8), tr("Clash!"), RED)
				sfx("miss")
			elif not holds(colour, at):
				# Wrong wood: the hook glances off (#618).
				out -= num("wrong_drain", 0.06)
				judge(0.0)
				pop(knot() + Vector2(0, radius() + 8), tr("Wrong wood!"), RED)
				sfx("miss")
			else:
				hooks.append(at)
				hook_colours.append(colour)
				_fill_queue()
				out += num("fill", 0.06)
				judge(1.0)
				sfx("hit")
				if hooks.size() >= int(num("needed", 6.0)):
					out += num("fill", 0.06) * 2.0
					judge(1.0, 2.0)
					pop(knot(), tr("Tied!"), GOLD)
					_new_knot()
	else:
		_wait += delta
		if _wait > num("patience", 4.0):
			_wait = 0.0
			judge(0.0)
			pop(knot(), tr("It's loosening"), RED)
			sfx("miss")
			out -= num("drain", 0.1) * 0.5
	return out


func has_autoplay() -> bool:
	return true


## Throws when the spot it would land on stays clear of every hook.
func autoplay(delta: float) -> Dictionary:
	if thrown > 0.0:
		return {}
	var at := landing_angle(THROW_TIME + delta)
	# Its own wood, clear of the edges (#618).
	if chunk_colour(at) != current() or chunk_colour(at - 0.15) != current() or chunk_colour(at + 0.15) != current():
		return {}
	for h in hooks:
		if absf(angle_difference(h, at)) < num("space", 0.35) + 0.12:
			return {}
	return {"touches": [[0, center(), true], [0, center(), false]]}


## A controller's A and a mouse's click throw from the hook waiting at the
## bottom (#600).
func fixed_spot() -> Vector2:
	return Vector2(knot().x, side - 8.0)


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := knot()
	var r := radius()
	# The whirlpool.
	for k in 3:
		canvas.draw_arc(c, r + 6.0 + k * 5.0, angle * (1.0 + k * 0.3), angle * (1.0 + k * 0.3) + PI * 1.2, 20, Color(WHITE, 0.12), 1.0)
	# The kelp knot, in its coloured sections (#618), each with its shape.
	var n := maxi(chunks.size(), 1)
	var arc := TAU / n
	for k in n:
		var col: Color = COLOURS[chunks[k]] if not chunks.is_empty() else Color("3e8948")
		var pts := PackedVector2Array([c])
		for step in 13:
			var a := angle + k * arc + arc * step / 12.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		# The exact signal colour, so every look (#576) and High contrast
		# give each wood its own ink; its shape cut out of it in dark.
		canvas.draw_colored_polygon(pts, col)
		var mid := angle + (k + 0.5) * arc
		if not chunks.is_empty():
			shape(canvas, c + Vector2(cos(mid), sin(mid)) * r * 0.62, chunks[k], 3.0, CUT)
	for k in n:
		var a := angle + k * arc
		canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * r, CUT, 1.0)
	ring(canvas, c, r, CUT, 1.0)
	# Hooks in it, each with its colour's head.
	for i in hooks.size():
		var a: float = hooks[i] + angle
		var d := Vector2(cos(a), sin(a))
		var head: Color = COLOURS[hook_colours[i]] if i < hook_colours.size() else Color("c0cbdc")
		canvas.draw_line(c + d * (r - 2.0), c + d * (r + 9.0), Color("c0cbdc"), 1.0)
		canvas.draw_circle(c + d * (r + 9.0), 1.5, head)
	# The hook in the air, and the next one waiting at the bottom, in its
	# colour, with its shape beside it.
	var base := Vector2(c.x, side - 8.0)
	var top := c + Vector2(0, r + 9.0)
	var p := base if thrown <= 0.0 else base.lerp(top, 1.0 - thrown / THROW_TIME)
	var now: Color = COLOURS[current()]
	canvas.draw_line(p, p + Vector2(0, 9), Color("c0cbdc"), 1.0)
	canvas.draw_circle(p, 2.0, now)
	if thrown <= 0.0:
		shape(canvas, base + Vector2(0, -6), current(), 2.5, now)
	_draw_cartridge(canvas, base)
	# Hooks still to set.
	var left := int(num("needed", 6.0)) - hooks.size()
	for k in left:
		canvas.draw_circle(Vector2(6.0 + k * 5.0, side - 6.0), 1.5, GOLD)


## The cartridge (#618): the hooks still to come, in order, beside the
## launcher (on the right; on the left for Left-handed layout), each its
## colour and shape. The nearest is next.
func _draw_cartridge(canvas: CanvasItem, base: Vector2) -> void:
	var step := 8.0
	var dir := -1.0 if left_handed() else 1.0
	var first := base + Vector2(dir * 10.0, -1.0)
	var w := step * CARTRIDGE + 2.0
	var box := Rect2(first.x - 4.0 if dir > 0.0 else first.x - w + 4.0, base.y - 7.0, w, 13.0)
	canvas.draw_rect(box, Color(0, 0, 0, 0.35))
	canvas.draw_rect(box, Color(WHITE, 0.35), false, 1.0)
	for k in CARTRIDGE:
		var col_i: int = queue[k + 1] if k + 1 < queue.size() else 0
		var at := first + Vector2(dir * k * step, 0)
		shape(canvas, at, col_i, 2.5, Color(COLOURS[col_i], 1.0 - k * 0.15))


## The shape that goes with colour `i` (#618), so a colour is never told by
## colour alone: a dot, a triangle, a square, a diamond.
static func shape(canvas: CanvasItem, at: Vector2, i: int, size: float, col: Color) -> void:
	match i % 4:
		0:
			canvas.draw_circle(at, size, col)
		1:
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, size * 0.8), at + Vector2(-size, size * 0.8)]), col)
		2:
			canvas.draw_rect(Rect2(at - Vector2(size, size) * 0.85, Vector2(size, size) * 1.7), col)
		3:
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size * 1.1), at + Vector2(size, 0), at + Vector2(0, size * 1.1), at + Vector2(-size, 0)]), col)

