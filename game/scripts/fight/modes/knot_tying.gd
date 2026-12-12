extends FightMode
## Knot Tying (issue #168, Deo's PaperPlane; chapter 11): before a big cast,
## tie the knot by tracing its path with a finger, from the green dot to
## the end. Slipping off starts the trace over. A neat knot, in time, fills
## the meter.
##
## The paths spin and squiggle (Deo's playtest, #180: "more spin and
## squiggles"), and each knot is one of three shapes: a spiral, a figure of
## eight and a row of loops. The step that counted wraps on the hook's
## shank was dropped then. Higher levels: more turns, a tighter path, less
## time.
##
## Chapter 11 has it as a step before a legendary fish's fight that sets
## the line's strength; until that's decided it plays as a fight section.
##
## No timer of its own since #600 (Deovandski: "take away the minigame timer
## that causes the 'too slow' as we already have the recent change on the
## overall energy/time timer"): the time it takes is paid on the Time Keeper
## like any fight. The CPU traces at half the pace it used to ("The demo
## player is playing too fast. slow down by 50%"): its finger glides along
## the path at BOT_SPEED instead of jumping point to point.

const SHAPES := ["spiral", "eight", "loops"]

var path: Array[Vector2] = []
var shape := "spiral"
var reached := 0          # path points traced so far
var _bot := Vector2.INF
const BOT_SPEED := 300.0   # px/s; it traced at about 600 (#600)


func _start() -> void:
	_new_knot()


func _new_knot() -> void:
	path.clear()
	shape = SHAPES[rng.randi_range(0, SHAPES.size() - 1)]
	var turns := num("turns", 2.0)
	var wiggle := num("squiggle", 2.5)
	var c := center()
	var n := int(60 + turns * 30)
	for i in n + 1:
		var t := float(i) / n
		var p := Vector2.ZERO
		match shape:
			"spiral":
				var a := t * TAU * turns - PI / 2.0
				var rad := side * (0.08 + 0.3 * t)
				p = c + Vector2(cos(a) * rad, sin(a) * rad * 0.85)
			"eight":
				var a := t * TAU * maxf(turns * 0.75, 1.0)
				p = c + Vector2(sin(a) * side * 0.36, sin(a * 2.0) * side * 0.2 + (t - 0.5) * side * 0.3)
			_:
				# A row of loops, like joined-up "l"s, left to right.
				var a := t * TAU * (turns + 1.0)
				p = Vector2(side * (0.12 + 0.76 * t) - sin(a) * side * 0.09, c.y + cos(a) * side * 0.22)
		# The squiggle: a small wobble along the way.
		p += Vector2(sin(t * 61.0), cos(t * 47.0)) * wiggle
		path.append(p)
	reached = 0


func _finish(neat: bool, why: String) -> float:
	_new_knot()
	if neat:
		judge(1.0)
		pop(center(), tr("A neat knot!"), GREEN)
		sfx("hit")
		return num("fill", 0.2)
	judge(0.0)
	pop(center(), why, RED)
	sfx("miss")
	return -num("drain", 0.1)


func _step(_delta: float, fingers: Dictionary) -> float:
	if fingers.is_empty():
		return 0.0
	var f: Vector2 = fingers.values()[0]
	var tol := num("tolerance", 8.0)
	# Keep up with the path: the next few points may be reached at once.
	while reached < path.size() and f.distance_to(path[reached]) <= tol:
		reached += 1
	if reached > 0 and reached < path.size() and f.distance_to(path[reached - 1]) > tol * 2.0 and f.distance_to(path[reached]) > tol * 2.0:
		reached = 0
		judge(0.0)
		pop(f, tr("Slipped"), RED)
		sfx("miss")
		return -num("drain", 0.1) * 0.3
	if reached >= path.size():
		return _finish(true, "")
	return 0.0


func has_autoplay() -> bool:
	return true


func autoplay(delta: float) -> Dictionary:
	var want: Vector2 = path[clampi(reached, 0, path.size() - 1)]
	if _bot == Vector2.INF or reached == 0 and _bot.distance_to(want) > num("tolerance", 8.0) * 2.0:
		_bot = want
	_bot = _bot.move_toward(want, BOT_SPEED * delta)
	return {"fingers": {0: _bot}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	for i in range(1, path.size()):
		var done := i <= reached
		canvas.draw_line(path[i - 1], path[i], GOLD if done else Color(WHITE, 0.35), 3.0 if done else 2.0)
	canvas.draw_circle(path[0], 3.0, GREEN)
	canvas.draw_circle(path[-1], 2.0, Color(WHITE, 0.6))
	if reached < path.size():
		ring(canvas, path[reached], 4.0, GOLD)
	text(canvas, Vector2(side / 2.0, side - 6.0), tr("Trace the knot"), WHITE)


## The touch standard (#333): on the knot near the next point to trace.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	if path.is_empty() or reached >= path.size():
		return {}
	var tol := num("tolerance", 8.0) * 2.0
	var ok := at.distance_to(path[reached]) <= tol or (reached > 0 and at.distance_to(path[reached - 1]) <= tol)
	return {"ok": ok, "to": path[reached]}
