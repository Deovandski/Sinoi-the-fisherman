extends FightMode
## Knot Tying (issue #168, Deo's PaperPlane and PerfectEgg's "exact count";
## chapter 11): before a big cast, tie the knot. First trace its path with
## a finger, start to end; slipping off it starts the trace over. Then tap
## exactly as many wraps as it asks for and wait: one too many, or a long
## pause too early, and the knot is sloppy. A neat knot fills the meter.
##
## Chapter 11 has it as a step before a legendary fish's fight that sets
## the line's strength; until that's decided it plays as a fight section.

enum Step { TRACE, WRAPS }

var stage := Step.TRACE
var path: Array[Vector2] = []
var reached := 0          # path points traced so far
var wraps := 0            # wraps asked for
var tapped := 0
var _since_tap := 0.0
var _time_left := 0.0
var _bot_i := 0
var _bot_pause := 0.0


func _start() -> void:
	_new_knot()


func _new_knot() -> void:
	path.clear()
	var turns := int(num("loops", 1.0))
	var c := center()
	var n := 24 + turns * 12
	for i in n + 1:
		var t := float(i) / n
		var a := t * TAU * (turns + 0.5) - PI / 2.0
		var rad := side * (0.12 + 0.22 * t)
		path.append(c + Vector2(cos(a) * rad, sin(a) * rad * 0.8))
	reached = 0
	stage = Step.TRACE
	wraps = rng.randi_range(int(num("wraps_min", 3.0)), int(num("wraps_max", 5.0)))
	tapped = 0
	_time_left = num("time", 10.0)


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if stage != Step.WRAPS or not pressed:
		return 0.0
	tapped += 1
	_since_tap = 0.0
	sfx("tick")
	if tapped > wraps:
		return _finish(false, tr("One wrap too many"))
	return 0.0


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


func _step(delta: float, fingers: Dictionary) -> float:
	_time_left -= delta
	if _time_left <= 0.0:
		return _finish(false, tr("Too slow"))
	match stage:
		Step.TRACE:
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
				stage = Step.WRAPS
				_since_tap = 0.0
				sfx("tock")
		Step.WRAPS:
			_since_tap += delta
			if tapped > 0 and _since_tap > num("settle", 0.9):
				if tapped == wraps:
					return _finish(true, "")
				return _finish(false, tr("Not enough wraps"))
	return 0.0


func has_autoplay() -> bool:
	return true


func autoplay(delta: float) -> Dictionary:
	match stage:
		Step.TRACE:
			_bot_i = clampi(reached, 0, path.size() - 1)
			return {"fingers": {0: path[_bot_i]}}
		Step.WRAPS:
			_bot_pause -= delta
			if tapped < wraps and _bot_pause <= 0.0:
				_bot_pause = 0.18
				return {"touches": [[0, center(), true], [0, center(), false]]}
	return {"fingers": {}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	if stage == Step.TRACE:
		for i in range(1, path.size()):
			canvas.draw_line(path[i - 1], path[i], GOLD if i <= reached else Color(WHITE, 0.35), 3.0 if i <= reached else 2.0)
		canvas.draw_circle(path[0], 3.0, GREEN)
		if reached < path.size():
			ring(canvas, path[reached], 4.0, GOLD)
		text(canvas, Vector2(side / 2.0, side - 8.0), tr("Trace the knot"), WHITE)
	else:
		# The line wrapped round the hook's shank, one coil per tap.
		var c := center()
		canvas.draw_line(c + Vector2(0, -30), c + Vector2(0, 30), Color("c0cbdc"), 2.0)
		for k in tapped:
			var y := c.y + 20.0 - k * 6.0
			canvas.draw_arc(Vector2(c.x, y), 5.0, 0.0, PI, 6, GOLD, 2.0)
		text(canvas, Vector2(side / 2.0, side - 8.0), tr("Wrap it %d times") % wraps, WHITE)
		text(canvas, Vector2(side / 2.0, 10.0), "%d / %d" % [tapped, wraps], GOLD if tapped <= wraps else RED)
	progress_arc(canvas, Vector2(side - 8.0, 8.0), 5.0, _time_left / num("time", 10.0), FAINT, 2.0)
