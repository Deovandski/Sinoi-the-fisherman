extends FightMode
## Lean and Drag (issue #734; proposals doc F1, approved by Deovandski with
## no changes): read which way the fish runs and lean the rod against it.
## The World Lore's Fisherman profession (Professions.md), and Sinoi's
## Wozefaries blood that senses fish (Characters.md).
##
## The fish runs left or right. Lean the rod the other way: leaning against
## the run fills the meter, leaning with it drains it. It turns now and then,
## its head flicking first; harder, it turns more often and some flicks are
## fakes. From difficulty 6 the drag comes in: the line's tension spikes, and
## a second finger must hold to loosen the drag through the spike. Not held,
## or let go before the spike is over, and the line snaps progress back.
## Holding it with no spike lets the fish take line (a slow drain).
##
## Touch: one finger leans (where it is across the box), a second holds to
## loosen. A controller (#592) leans with the stick and loosens with R1 or A;
## the keyboard's arrows and E or Space do the same. The only game that
## pushes against the fish instead of following a target. Generous timing
## gives longer warning before a spike (`spike_warn`, access.json).

const ROD := Color("c8a26a")

var run := 1.0                 # which way the fish runs: 1 right, -1 left
var lean := 0.0                # the rod, -1 (left) to 1 (right)
var fish_x := 0.0
var tell := 0.0                # seconds left of the head's flick before a turn
var loosened := false          # the drag held loose (second finger, R1 or A)
var spike := 0.0               # seconds left of a tension spike (0: none)
var warn := 0.0                # seconds left of the warning before one
var _turn_in := 0.0
var _fake := false
var _spike_in := 0.0
var _lean_index := -1
var _lean_at := Vector2.INF
var _order: Array = []         # fingers in the order they went down
var _pad_x := 0.0
var _pad_held := {}
var _auto_loose := false


func max_fingers() -> int:
	return 2


## Whether the drag (the second finger) is in play: from difficulty 6.
func drag_on() -> bool:
	return difficulty >= num("drag_from", 0.6) - 0.0001


func _start() -> void:
	run = 1.0 if rng.randf() < 0.5 else -1.0
	fish_x = side / 2.0
	_next_turn()
	_spike_in = num("spike_every", 5.0) * rng.randf_range(0.8, 1.2)


func _next_turn() -> void:
	_turn_in = num("turn", 2.0) * rng.randf_range(0.7, 1.3)
	_fake = rng.randf() < num("fake", 0.0)
	tell = 0.0


## The rod's lean a finger at `x` asks for.
func lean_at(x: float) -> float:
	return clampf((x - side / 2.0) / (side * 0.35), -1.0, 1.0)


## How hard it leans against the run: 1 fully against, -1 fully with it.
func against() -> float:
	return -lean * run


func touch(index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		if not _order.has(index):
			_order.append(index)
	else:
		_order.erase(index)
	return 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var loose: bool = hands.size() > 1 and hands[1].down
	return {"stick": Vector2(clampf((hands[0].at.x - side / 2.0) / (side * 0.35), -1.0, 1.0), 0.0), "lit": [JOY_BUTTON_RIGHT_SHOULDER] if loose else []}


## A controller (#592): the stick leans, R1 or A loosens the drag.
func pad_buttons() -> Array:
	return [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	_pad_held[button] = pressed


func pad_axis(stick: Vector2) -> void:
	_pad_x = stick.x if absf(stick.x) > 0.15 else 0.0


## The line when you lean against the run: GREEN, what counts in high contrast (#610).
func contrast_match() -> Color:
	return GREEN


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	# The fingers: the first one down leans, a second one loosens.
	_order = _order.filter(func(i): return fingers.has(i))
	for i in fingers:
		if not _order.has(i):
			_order.append(i)
	var want := lean
	var loose := false
	if on_buttons:
		want = _pad_x
		loose = _pad_held.get(JOY_BUTTON_RIGHT_SHOULDER, false) or _pad_held.get(JOY_BUTTON_A, false)
		_lean_at = Vector2.INF
	else:
		_lean_index = int(_order[0]) if not _order.is_empty() else -1
		if _lean_index >= 0:
			_lean_at = fingers[_lean_index]
			want = lean_at(_lean_at.x)
		else:
			_lean_at = Vector2.INF
			want = 0.0
		loose = _order.size() >= 2
	lean = move_toward(lean, want, 8.0 * delta)
	loosened = loose and drag_on()
	# The fish: runs its way, flicks its head before a turn (or a fake).
	_turn_in -= delta
	if _turn_in <= num("tell", 0.4) and tell <= 0.0 and _turn_in > 0.0:
		tell = _turn_in
	if tell > 0.0:
		tell = maxf(tell - delta, 0.0)
	if _turn_in <= 0.0:
		if not _fake:
			run = -run
			sfx("tick")
		_next_turn()
	var m := 16.0 * side / 120.0
	fish_x = clampf(fish_x + run * num("swim", 30.0) * side / 120.0 * delta, m, side - m)
	# The rod against the run.
	var a := against()
	if loosened and spike <= 0.0 and warn <= 0.0:
		out -= num("take_line", 0.04) * delta    # loose with no spike: it takes line
	elif a > 0.15:
		out += a * num("fill", 0.09) * delta
		judge(1.0, delta)
	elif a < -0.15:
		out += a * num("drain", 0.07) * delta
		judge(0.0, delta)
	else:
		out -= num("idle", 0.01) * delta
		judge(0.5, delta)
	# The drag: tension spikes, from difficulty 6.
	if drag_on():
		out += _drag(delta)
	return out


func _drag(delta: float) -> float:
	var out := 0.0
	if spike > 0.0:
		spike = maxf(spike - delta, 0.0)
		if not loosened:
			# Not held through the spike (or let go too early): it snaps back.
			spike = 0.0
			out -= num("snap", 0.12)
			judge(0.0)
			pop(Vector2(side / 2.0, side * 0.6), tr("Snap!"), RED)
			sfx("miss")
		elif spike <= 0.0:
			judge(1.0)
			pop(Vector2(side / 2.0, side * 0.6), tr("Eased!"), GREEN)
			sfx("hit")
		return out
	if warn > 0.0:
		warn = maxf(warn - delta, 0.0)
		if warn <= 0.0:
			spike = num("spike_time", 1.2)
		return out
	_spike_in -= delta
	if _spike_in <= 0.0:
		_spike_in = num("spike_every", 5.0) * rng.randf_range(0.8, 1.2)
		warn = num("spike_warn", 0.6)
	return out


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	if spike > 0.0:
		cue = tr("Hold!")
	elif warn > 0.0:
		cue = tr("Loosen!")
	elif loosened:
		cue = tr("Let go!")
	else:
		cue = tr("Lean against it!")
	return out


func has_autoplay() -> bool:
	return true


## Lean fully against the run; loosen through each spike.
func autoplay(_delta: float) -> Dictionary:
	var lean_finger := Vector2(side / 2.0 - run * side * 0.35, side * 0.8)
	if warn > 0.0 and warn < num("spike_warn", 0.6) - 0.1:
		_auto_loose = true
	elif spike <= 0.0 and warn <= 0.0:
		_auto_loose = false
	var out := {0: lean_finger}
	if _auto_loose:
		out[1] = Vector2(side * 0.5, side * 0.3)
	return {"fingers": out}


## The lean finger belongs on the side against the run.
func finger_aim(at: Vector2, _order_i := 0, _count := 1) -> Dictionary:
	if _lean_at == Vector2.INF or at.distance_to(_lean_at) > 1.0:
		return {}
	var to := Vector2(side / 2.0 - run * side * 0.35, at.y)
	return {"ok": -lean_at(at.x) * run > 0.4, "to": to}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := side / 120.0
	var fy := side * 0.3
	# The water's current behind the fish, the way it runs.
	for i in 5:
		var y := fy - 10.0 * kk + i * 5.0 * kk
		var x := fmod(time * 40.0 * kk * run + i * 23.0, side)
		if x < 0.0:
			x += side
		canvas.draw_line(Vector2(x, y), Vector2(x - run * 8.0 * kk, y), Color(1, 1, 1, 0.12), 1.0)
	# The fish, head first the way it runs; its head flicks before a turn.
	var face := run
	if tell > 0.0 and fmod(tell, 0.16) < 0.08:
		face = -run
	_fish(canvas, Vector2(fish_x, fy), face, kk)
	# The rod from the boat, and the line to the fish.
	var base := Vector2(side / 2.0, side - 3.0 * kk)
	var tip := base + Vector2(lean * side * 0.3, -side * 0.42)
	var a := against()
	var line := GREEN if a > 0.15 else (RED if a < -0.15 else WHITE)
	if loosened:
		line = CYAN
	var sag := 0.0 if not loosened else 6.0 * kk
	var mid := (tip + Vector2(fish_x, fy)) / 2.0 + Vector2(0, sag)
	canvas.draw_polyline(PackedVector2Array([tip, mid, Vector2(fish_x, fy)]), line, 1.0)
	canvas.draw_line(base, tip, ROD, 2.0 * kk)
	canvas.draw_circle(base, 3.0 * kk, Color("5b3a29"))
	# Which way to lean: arrows by the rod, against the run.
	var arrow_at := base + Vector2(-run * side * 0.32, -8.0 * kk)
	_arrow(canvas, arrow_at, -run, kk, Color(line if a > 0.15 else WHITE, 0.7))
	# The drag's tension, from difficulty 6.
	if drag_on():
		var bar := Rect2(Vector2(6.0, side - 10.0) * kk, Vector2(28.0, 3.0) * kk)
		var t := 0.3
		var c := WHITE
		if warn > 0.0:
			t = 0.3 + 0.7 * (1.0 - warn / maxf(num("spike_warn", 0.6), 0.01))
			c = RED if fmod(time, 0.2) < 0.1 else GOLD
		elif spike > 0.0:
			t = 1.0
			c = CYAN if loosened else RED
		canvas.draw_rect(bar, Color(0, 0, 0, 0.5))
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * t, bar.size.y)), c)
		if spike > 0.0:
			progress_arc(canvas, tip, 5.0 * kk, spike / maxf(num("spike_time", 1.2), 0.01), CYAN if loosened else RED, 1.5)
		if on_buttons and (warn > 0.0 or spike > 0.0):
			var g := button_glyph(JOY_BUTTON_RIGHT_SHOULDER)
			if g != null:
				canvas.draw_texture(g, (bar.end + Vector2(3.0 * kk, -bar.size.y - g.get_height() / 2.0)).round())


func _arrow(canvas: CanvasItem, at: Vector2, dir: float, kk: float, color: Color) -> void:
	var tip := at + Vector2(4.0 * dir, 0) * kk
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4.0 * dir, -3.0) * kk, tip + Vector2(-4.0 * dir, 3.0) * kk]), color)


func _fish(canvas: CanvasItem, at: Vector2, dir: float, kk: float) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		var ang := i * TAU / 14.0
		pts.append(at + Vector2(cos(ang) * 10.0 * dir, sin(ang) * 4.0) * kk)
	var tail := at - Vector2(10.0 * dir, 0) * kk
	var wag := sin(time * 16.0) * 1.5
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-6.0 * dir, -4.0 + wag) * kk, tail + Vector2(-6.0 * dir, 4.0 + wag) * kk]), Color("3d5a6c"))
	canvas.draw_colored_polygon(pts, Color("8fb3c9"))
	canvas.draw_circle(at + Vector2(6.0 * dir, -1.0) * kk, 1.0 * kk, Color("0e0a14"))
