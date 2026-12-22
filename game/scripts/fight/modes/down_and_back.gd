extends FightMode
## Down and Back (issue #1028; the mini game review of 2026-12-22, item N6,
## approved by Deovandski): the bait goes down past swaying slime to where
## the big one feeds, and comes back up. Each nibble down there is worth more
## than the last, but nothing counts until the line is back at the top, and
## the webs close in the longer it stays. Game & Watch Octopus: reach the
## prize under moving arms and decide how long to stay. The Nutaranha "spins
## sticky webs and waits"; the Bozumola has an octopus's sucker cheeks.
##
## The only game where you choose when to stop. Nibbles bank at the top; a
## web that catches the bait loses them and drains.
##
## Hold to lower the line, let go to bring it up (a Timing game: a mouse and
## a controller's A play it at a fixed spot, #600). Harder: more slime on the
## way, quicker webs, slower nibbles. Generous timing slows the webs
## (`creep`, access.json).

const SLIME := Color("b8d8a8")
const STEPS := 5              # the webs close in five steps

var depth := 0.0              # 0 at the top, 1 at the bottom
var bag := 0.0                # nibbles not banked yet, in meter
var nibbles := 0
var webs := 0                 # how far the webs have closed, 0 to STEPS
var held := false
var stuck := 0.0              # seconds left of a tangle
var arms: Array = []          # {d: depth, phase, rate}: slime swaying across
var _nibble_in := 0.0
var _web_in := 0.0
var _show := 0.0
var _shown := 0.0
var _auto_up := false


func max_fingers() -> int:
	return 1


func k() -> float:
	return side / 120.0


func _start() -> void:
	var n := int(round(num("arms", 1.0)))
	for i in n:
		arms.append({"d": lerpf(0.34, 0.66, 0.5 if n == 1 else float(i) / (n - 1)), "phase": rng.randf() * TAU, "rate": num("sway", 2.2) * rng.randf_range(0.9, 1.1) * (1.0 if i % 2 == 0 else -1.0)})
	_fresh()


func _fresh() -> void:
	bag = 0.0
	nibbles = 0
	webs = 0
	_nibble_in = num("nibble", 0.6)
	_web_in = _web_time()


func _web_time() -> float:
	return num("creep", 0.8) * rng.randf_range(0.6, 1.4)


func fixed_spot() -> Vector2:
	return Vector2(side * 0.84, side * 0.12)


## The bait's height in the box, and the webs' level.
func y_at(d: float) -> float:
	return lerpf(side * 0.12, side * 0.86, d)


## Where arm `a`'s slime is across the box, `ahead` seconds from now.
func arm_x(a: Dictionary, ahead := 0.0) -> float:
	return side * 0.5 + sin(float(a.phase) + float(a.rate) * (time + ahead)) * side * 0.4


func arm_r() -> float:
	return num("slime", 8.0) * k()


## Whether arm `a` would catch bait hanging at its depth, `ahead` seconds on.
func arm_blocks(a: Dictionary, ahead := 0.0, slack := 0.0) -> bool:
	return absf(arm_x(a, ahead) - side * 0.5) < arm_r() + 2.5 * k() + slack


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	held = pressed
	return 0.0


func contrast_match() -> Color:
	return GOLD


func _step(delta: float, fingers: Dictionary) -> float:
	held = not fingers.is_empty()
	var out := 0.0
	_show = maxf(_show - delta, 0.0)
	if stuck > 0.0:
		stuck = maxf(stuck - delta, 0.0)
		depth = maxf(depth - 2.0 * delta, 0.0)
		return 0.0
	if held:
		depth = minf(depth + num("sink", 0.85) * delta, 1.0)
	else:
		depth = maxf(depth - num("rise", 1.2) * delta, 0.0)
	# The slime on the way.
	for a in arms:
		if absf(y_at(depth) - y_at(float(a.d))) < 3.5 * k() and arm_blocks(a):
			return _tangle()
	if depth >= 0.98:
		# On the bottom: nibbles, and the webs a step closer now and then.
		_nibble_in -= delta
		if _nibble_in <= 0.0:
			_nibble_in = num("nibble", 0.6)
			nibbles += 1
			bag += num("bite", 0.05) * (1.0 + num("more", 0.4) * (nibbles - 1))
			judge(1.0, 0.3)
			sfx("tick")
	if depth > 0.8:
		_web_in -= delta
		if _web_in <= 0.0:
			_web_in = _web_time()
			webs += 1
			sfx("tock")
			if webs >= STEPS:
				return _tangle()
	if depth <= 0.02:
		out -= num("idle", 0.02) * delta   # nothing in the water, nothing gained
		judge(0.0, delta * 0.2)
		if nibbles > 0:
			out += bag
			_shown = bag
			_show = 0.8
			judge(1.0)
			pop(Vector2(side * 0.5, side * 0.2), tr("Banked!"), GREEN)
			sfx("hit")
		if nibbles > 0 or webs > 0:
			_fresh()
	return out


func _tangle() -> float:
	judge(0.0)
	pop(Vector2(side * 0.5, y_at(depth)), tr("Tangled!"), RED)
	sfx("miss")
	stuck = 0.8
	_fresh()
	return -num("drain", 0.1)


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	if stuck > 0.0:
		cue = ""
	elif webs >= 3 and held:
		cue = tr("Let go!")
	elif depth >= 0.98:
		cue = tr("One more nibble?")
	elif nibbles > 0:
		cue = tr("Bring it up")
	else:
		cue = tr("Hold to go down")
	return out


func has_autoplay() -> bool:
	return true


## True when the way from here is clear of slime, going at `rate`.
func _clear_way(rate: float) -> bool:
	for a in arms:
		var gap := (float(a.d) - depth) / rate
		if gap > -0.02:
			for t in [-0.08, 0.0, 0.08]:
				if arm_blocks(a, gap + t, 2.0 * k()):
					return false
	return true


## Goes down when the way is clear, stays for a few nibbles, leaves before
## the webs' last steps.
func autoplay(_delta: float) -> Dictionary:
	var hold := {"fingers": {0: fixed_spot()}}
	if stuck > 0.0:
		_auto_up = false
		return {"fingers": {}}
	if depth <= 0.02:
		_auto_up = false
		return hold if _clear_way(num("sink", 0.85)) else {"fingers": {}}
	if depth >= 0.98 and not _auto_up:
		var enough := webs >= STEPS - 2 or nibbles >= 4
		if webs >= STEPS - 1 or (enough and _clear_way(-num("rise", 1.2))):
			_auto_up = true
	return {"fingers": {}} if _auto_up else hold


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	var cx := side * 0.5
	# Darker the deeper.
	for i in 4:
		canvas.draw_rect(Rect2(0, side * (0.2 + 0.2 * i), side, side * 0.2), Color(0, 0, 0, 0.1 * (i + 1)))
	canvas.draw_line(Vector2(0, side * 0.08), Vector2(side, side * 0.08), Color("c0cbdc"), 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 16.0 * kk, 1.0), Vector2(cx + 16.0 * kk, 1.0), Vector2(cx + 11.0 * kk, side * 0.08), Vector2(cx - 11.0 * kk, side * 0.08)]), Color("8f563b"))
	# The big one, waiting under the webs: only its eye and its jaw show.
	var by := y_at(1.0)
	var chew := absf(sin(time * 6.0)) * 2.0 * kk if depth >= 0.98 else 0.0
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 30.0 * kk, side), Vector2(cx - 20.0 * kk, by + 7.0 * kk - chew), Vector2(cx, by + 5.0 * kk - chew), Vector2(cx + 20.0 * kk, by + 7.0 * kk - chew), Vector2(cx + 30.0 * kk, side)]), Color("3d5a6c"))
	canvas.draw_circle(Vector2(cx - 13.0 * kk, by + 11.0 * kk), 2.0 * kk, GOLD)
	canvas.draw_circle(Vector2(cx + 13.0 * kk, by + 11.0 * kk), 2.0 * kk, GOLD)
	# The webs, in from both sides a step at a time, with the steps to come faint.
	for s in range(1, STEPS + 1):
		var x := lerpf(0.0, cx - 5.0 * kk, float(s) / STEPS)
		var on := s <= webs
		var c := Color(RED if webs >= 3 else SLIME, 0.95) if on else Color(SLIME, 0.12)
		for d in [-1.0, 1.0]:
			var px: float = cx + d * (cx - x)
			canvas.draw_line(Vector2(px, side * 0.76), Vector2(px, side * 0.96), c, 2.0 if on else 1.0)
			canvas.draw_line(Vector2(px, side * 0.8), Vector2(px + d * 9.0 * kk, side * 0.84), c, 1.0)
			canvas.draw_line(Vector2(px, side * 0.9), Vector2(px + d * 9.0 * kk, side * 0.86), c, 1.0)
	# The slime swaying on its thread.
	for a in arms:
		var y := y_at(float(a.d))
		canvas.draw_line(Vector2(0, y), Vector2(side, y), Color(SLIME, 0.25), 1.0)
		var x := arm_x(a)
		canvas.draw_circle(Vector2(x, y), arm_r(), Color(SLIME, 0.9))
		canvas.draw_circle(Vector2(x - 2.0 * kk, y - 2.0 * kk), arm_r() * 0.35, Color(WHITE, 0.8))
	# The line and the bait, with a gold bead for each nibble it carries.
	var bait := Vector2(cx, y_at(depth))
	canvas.draw_line(Vector2(cx, side * 0.08), bait, RED if stuck > 0.0 else WHITE, 1.0)
	canvas.draw_circle(bait, 3.0 * kk, RED if stuck > 0.0 else GOLD)
	for i in nibbles:
		canvas.draw_circle(bait + Vector2((i % 2) * 6.0 - 3.0, -6.0 - floorf(i / 2.0) * 5.0) * kk, 1.8 * kk, GOLD)
	if _show > 0.0:
		text(canvas, Vector2(cx + 30.0 * kk, side * 0.16), "+%d%%" % roundi(_shown * 100.0), GREEN, 8)
