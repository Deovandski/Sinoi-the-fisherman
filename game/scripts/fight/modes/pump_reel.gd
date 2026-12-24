extends FightMode
## Pump and Reel (issue #1026; the mini game review of 2026-12-22, item N2,
## approved by Deovandski): how a heavy fish really comes in. Lift the rod
## slowly to draw it closer, then lower it while winding in the slack, and
## again. The drag and the tension meter are Radica's handhelds'.
##
## Lifting loads the rod, lowering winds that line in and fills the meter.
## Lift too fast, or while the fish runs, and the tension climbs until the
## line snaps progress back. Lower too fast and the slack is lost: that lift
## was for nothing. Reel Spin is one steady circle; this is a rhythm of two.
##
## One finger, up and down anywhere in the box (a Slide game). A controller
## moves the rod with the stick, the keyboard with its arrows. The track at
## the side scrolls at the fastest safe pace, up to lift and down to wind;
## left_handed() moves it across. Harder: a slower safe pace, more runs and
## less warning. Generous timing widens the safe paces (access.json).

const ROD_WOOD := Color("c8a26a")
const FISH := Color("8fb3c9")
const FISH_DARK := Color("3d5a6c")

var rod := 0.0                # 0 lowered, 1 lifted
var loaded := 0.0             # line drawn in by the lift, still to wind
var tension := 0.0            # 0 to 1: at 1 the line snaps progress back
var run := 0.0                # seconds left of the fish's run
var warn := 0.0               # seconds left of the warning before one
var speed := 0.0              # the rod's, lifts a second, smoothed (up is +)
var wound := 0.0              # wound since the last full pump
var _run_in := 0.0
var _want := -1.0             # where the finger asks the rod to be (0 to 1)
var _pad_y := 0.0
var _lost := false            # slack was lost on this way down
var _reeled := 0.0            # all the line in so far: the fish comes closer
var _spool := 0.0
var _auto := 0.0
var _auto_up := true


func max_fingers() -> int:
	return 1


func k() -> float:
	return side / 120.0


func _start() -> void:
	_run_in = num("every", 5.0) * rng.randf_range(0.7, 1.1)


## The rod height a finger at `y` asks for, and back.
func rod_at(y: float) -> float:
	return clampf((side * 0.86 - y) / (side * 0.72), 0.0, 1.0)


func y_of(r: float) -> float:
	return side * 0.86 - r * side * 0.72


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2(0.0, hands[0].tilt.y)}


func pad_stick_only() -> bool:
	return true


func pad_axis(stick: Vector2) -> void:
	_pad_y = stick.y if absf(stick.y) > 0.15 else 0.0


## True while the next move is up (nothing left to wind).
func lifting_next() -> bool:
	return loaded <= 0.02 or (_way_up and loaded < 0.98 and rod < 0.98)


var _way_up := true


func _step(delta: float, fingers: Dictionary) -> float:
	var out := -num("drain", 0.012) * delta
	# The rod follows the finger (or the stick), no faster than an arm.
	if on_buttons:
		_want = clampf(rod - _pad_y * num("pad_speed", 0.9) * delta, 0.0, 1.0)
	elif not fingers.is_empty():
		_want = rod_at((fingers.values()[0] as Vector2).y)
	else:
		_want = rod   # nobody moves it
	var before := rod
	rod = move_toward(rod, _want, 5.0 * delta)
	var moved := rod - before
	speed = lerpf(speed, moved / maxf(delta, 0.0001), 1.0 - exp(-delta / 0.12))
	# The fish: it warns, runs, and tires for a while.
	if run > 0.0:
		run = maxf(run - delta, 0.0)
	elif warn > 0.0:
		warn = maxf(warn - delta, 0.0)
		if warn <= 0.0:
			run = num("run", 1.2)
			sfx("tock")
	else:
		_run_in -= delta
		if _run_in <= 0.0:
			_run_in = num("every", 5.0) * rng.randf_range(0.8, 1.2)
			warn = num("warn", 0.7)
			sfx("tick")
	var lift := num("lift", 1.0)
	var wind := num("wind", 1.7)
	if moved > 0.0:
		_way_up = true
		_lost = false
		if run > 0.0:
			# Pulling against a run (a wobble of a resting finger isn't pulling).
			if speed > 0.18:
				tension += (0.6 + speed) * num("strain", 1.0) * delta
				judge(0.0, delta)
		elif speed > lift * 1.12:
			tension += (speed / lift - 1.0) * num("strain", 1.0) * delta
			judge(0.0, delta)
		else:
			loaded = minf(loaded + moved, 1.0)
			judge(1.0, delta)
	elif moved < 0.0:
		_way_up = false
		if -speed > wind * 1.15:
			# The rod drops faster than he can wind: slack, and that line's gone again.
			loaded = maxf(loaded + moved, 0.0)
			judge(0.0, delta)
			if not _lost and loaded > 0.05:
				_lost = true
				pop(Vector2(side * 0.5, side * 0.4), tr("Slack!"), GOLD)
				sfx("miss")
		elif run <= 0.0:
			var in_now := minf(loaded, -moved)
			loaded -= in_now
			wound += in_now
			_reeled += in_now
			_spool += in_now * TAU * 2.0
			out += in_now * num("fill", 0.1)
			judge(1.0, delta)
			if wound >= 0.9:
				wound = 0.0
				pop(Vector2(side * 0.5, side * 0.4), tr("Good pump!"), GREEN)
				sfx("hit")
	else:
		judge(0.5, delta * 0.2)
	tension = maxf(tension - num("ease", 0.35) * delta, 0.0)
	if tension >= 1.0:
		tension = 0.35
		loaded = 0.0
		out -= num("snap", 0.12)
		judge(0.0)
		pop(Vector2(side * 0.5, side * 0.4), tr("Snap!"), RED)
		sfx("miss")
	return out


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	if run > 0.0:
		cue = tr("It's running! Wait")
	elif speed > num("lift", 1.0) * 1.12:
		cue = tr("Gently!")
	elif lifting_next():
		cue = tr("Lift slowly")
	else:
		cue = tr("Lower and wind")
	return out


func has_autoplay() -> bool:
	return true


## Lifts and winds at four fifths of the safe pace; waits out the runs.
func autoplay(delta: float) -> Dictionary:
	if run <= 0.0 and warn <= 0.12:
		if _auto_up:
			_auto = minf(_auto + num("lift", 1.0) * 0.8 * delta, 1.0)
			if _auto >= 1.0:
				_auto_up = false
		else:
			_auto = maxf(_auto - num("wind", 1.7) * 0.8 * delta, 0.0)
			if _auto <= 0.0:
				_auto_up = true
	return {"fingers": {0: Vector2(side * 0.75, y_of(_auto))}}


## Off while the finger moves too fast, or lifts against a run.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var fast := speed > num("lift", 1.0) * 1.12 or -speed > num("wind", 1.7) * 1.15
	var against := run > 0.0 and speed > 0.1
	return {"ok": not fast and not against, "to": at + Vector2(0, 18.0 if speed > 0.0 else -18.0)}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	var wy := side * 0.42
	canvas.draw_rect(Rect2(0, wy, side, side - wy), Color(0.07, 0.31, 0.54, 0.3))
	for i in 3:
		var y := wy + (i * 24.0 + 8.0) * kk
		canvas.draw_line(Vector2(0, y), Vector2(side, y + 2.0), Color(1, 1, 1, 0.06), 1.0)
	canvas.draw_line(Vector2(0, wy), Vector2(side, wy), Color("c0cbdc"), 1.0)
	# The rod from the boat at the bottom right, bent by what it carries.
	var flip := left_handed()
	var base := Vector2(side - 22.0 * kk, side * 0.62)
	var ang := lerpf(-PI + 0.12, -PI * 0.62, rod)
	var bend := clampf(loaded * 0.35 + tension * 0.5 + (0.3 if run > 0.0 else 0.0), 0.0, 0.8)
	var mid := base + Vector2.from_angle(ang) * 32.0 * kk
	var tip := mid + Vector2.from_angle(ang - bend) * 26.0 * kk
	# The fish, closer with every pump; dragged back out by its runs.
	var closer := fmod(_reeled, 6.0) / 6.0
	var fish := Vector2(lerpf(32.0, 54.0, closer) * kk + rod * 8.0 * kk - (10.0 * kk if run > 0.0 else 0.0), side * 0.8 - rod * 6.0 * kk)
	var ink := RED if tension > 0.6 or run > 0.0 else (GREEN if absf(speed) > 0.05 else WHITE)
	canvas.draw_line(tip, fish, ink, 1.0)
	canvas.draw_polyline(PackedVector2Array([base, mid, tip]), ROD_WOOD, 2.0)
	# The reel's handle turns with the line that comes in.
	canvas.draw_circle(base, 4.0 * kk, Color("5b3a29"))
	canvas.draw_line(base, base + Vector2.from_angle(_spool) * 6.0 * kk, WHITE, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(side, side * 0.62), Vector2(side, side * 0.78), Vector2(side - 26.0 * kk, side * 0.78), Vector2(side - 34.0 * kk, side * 0.66)]), Color("8f563b"))
	_fish(canvas, fish, kk)
	# The pace track: chevrons at the fastest safe speed, the way to go next.
	var tx := side - 7.0 * kk if flip else 7.0 * kk
	var top := y_of(1.0)
	var bottom := y_of(0.0)
	canvas.draw_rect(Rect2(tx - 5.0 * kk, top - 3.0, 10.0 * kk, bottom - top + 6.0), Color(0, 0, 0, 0.3))
	if run > 0.0 or warn > 0.0:
		var c := RED if run > 0.0 or fmod(time, 0.2) < 0.1 else GOLD
		for y in [lerpf(top, bottom, 0.35), lerpf(top, bottom, 0.65)]:
			canvas.draw_line(Vector2(tx - 3.0 * kk, y - 3.0 * kk), Vector2(tx + 3.0 * kk, y + 3.0 * kk), c, 1.0)
			canvas.draw_line(Vector2(tx - 3.0 * kk, y + 3.0 * kk), Vector2(tx + 3.0 * kk, y - 3.0 * kk), c, 1.0)
	else:
		var up := lifting_next()
		var pace := num("lift", 1.0) if up else -num("wind", 1.7)
		var span := bottom - top
		var gap := span / 4.0
		for i in 4:
			var y := top + fposmod(i * gap - time * pace * span, span)
			var d := -1.0 if up else 1.0
			canvas.draw_line(Vector2(tx - 3.0 * kk, y - d * 2.0 * kk), Vector2(tx, y + d * 1.0 * kk), CYAN, 1.0)
			canvas.draw_line(Vector2(tx + 3.0 * kk, y - d * 2.0 * kk), Vector2(tx, y + d * 1.0 * kk), CYAN, 1.0)
	canvas.draw_rect(Rect2(tx - 5.0 * kk, y_of(rod) - 2.0 * kk, 10.0 * kk, 4.0 * kk), GOLD)
	# The tension, along the top.
	var bar := Rect2(Vector2(side * 0.3, 5.0 * kk), Vector2(side * 0.4, 4.0 * kk))
	canvas.draw_rect(bar, Color(0, 0, 0, 0.5))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * tension, bar.size.y)), RED if tension > 0.6 else GOLD)
	canvas.draw_rect(bar, Color(WHITE, 0.5), false, 1.0)


func _fish(canvas: CanvasItem, at: Vector2, kk: float) -> void:
	# It faces the pull, and turns away to run.
	var d := -1.0 if run > 0.0 else 1.0
	if warn > 0.0 and fmod(warn, 0.2) < 0.1:
		d = -d
	var tail := at + Vector2(-13.0 * d, 0) * kk
	var wag := sin(time * (22.0 if run > 0.0 else 6.0)) * 2.0
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-7.0 * d, -6.0 + wag) * kk, tail + Vector2(-7.0 * d, 6.0 + wag) * kk]), FISH_DARK)
	var pts := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16.0
		pts.append(at + Vector2(cos(a) * 14.0 * d, sin(a) * 6.0) * kk)
	canvas.draw_colored_polygon(pts, FISH)
	canvas.draw_circle(at + Vector2(8.0 * d, -1.5) * kk, 1.2 * kk, Color("0e0a14"))
