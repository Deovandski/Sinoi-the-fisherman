extends FightMode
## Tempt the Fish (issue #1024; the mini game review of 2026-12-22, item N1,
## approved by Deovandski): a fish in plain sight that has to want the lure.
## Bring the lure level with its eyes, twitch it up and down to catch its
## interest, then hold still: it strikes on the pause. The lure at the
## fish's eye level is Legend of the River King 2's, the wiggle in front of
## it Link's Awakening's; the pause that sets a fish off is any angler's.
##
## A strike fills a big step. Too much twitching puts it off: it turns away
## and the meter drains. So does twitching once it's ready to strike. Depth
## Lane is staying on a line and Chum Line counting taps; this is reading a
## mood.
##
## One finger, up and down anywhere in the box (a Slide game). A controller
## moves the lure with the stick, the keyboard with its arrows. Harder: it
## drifts more, its eye level is narrower, it bores sooner, and it's easier to
## put off. Generous timing widens `level` (access.json).

const FISH := Color("8fb3c9")
const FISH_DARK := Color("3d5a6c")

enum Mood { WATCH, READY, STRIKE, AWAY }

var mood := Mood.WATCH
var eye := 60.0               # the height of its eyes
var lure := 60.0              # the height of the lure
var interest := 0.0           # 0 to 1: full, it's ready to strike
var still := 0.0              # how long the lure has been still while it's ready
var left := 0.0               # seconds left of a mood that ends by itself
var twitches: Array = []      # when the last twitches were
var speed := 0.0              # the lure's, px a second, smoothed
var _drift := 1.0
var _way := 0                 # the way the lure last moved: 1 down, -1 up
var _turned_at := 60.0        # where it last turned round
var _spoiled := 0             # twitches made while it was ready
var _want := -1.0             # where the finger asks the lure to be
var _pad_y := 0.0


func max_fingers() -> int:
	return 1


func k() -> float:
	return side / 120.0


func _start() -> void:
	eye = rng.randf_range(0.35, 0.65) * side
	lure = side * 0.5
	_turned_at = lure
	_drift = 1.0 if rng.randf() < 0.5 else -1.0


func level() -> float:
	return num("level", 13.0) * k()


func is_level() -> bool:
	return absf(lure - eye) <= level()


## Room for the lure and the eyes, top and bottom.
func _clamp_y(y: float) -> float:
	return clampf(y, side * 0.16, side * 0.86)


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2(0.0, hands[0].tilt.y)}


func pad_stick_only() -> bool:
	return true


func pad_axis(stick: Vector2) -> void:
	_pad_y = stick.y if absf(stick.y) > 0.15 else 0.0


func contrast_match() -> Color:
	return GOLD


func _step(delta: float, fingers: Dictionary) -> float:
	var out := -num("drain", 0.015) * delta
	_move(delta, fingers)
	var twitched := _twitch()
	twitches = twitches.filter(func(t): return time - float(t) <= 1.0)
	match mood:
		Mood.WATCH:
			# It hangs in the current, never quite at one depth.
			eye += _drift * num("swim", 8.0) * k() * delta
			if eye < side * 0.3 or eye > side * 0.72:
				_drift = -_drift
				eye = clampf(eye, side * 0.3, side * 0.72)
			interest = maxf(interest - num("bored", 0.08) * delta, 0.0)
			if twitched:
				judge(1.0 if is_level() else 0.0, 0.2)
				if is_level():
					interest = minf(interest + num("tease", 0.15), 1.0)
					sfx("tick")
			if twitches.size() > roundi(num("wild", 7.0)):
				return out + _put_off(tr("Too much!"))
			if interest >= 1.0:
				mood = Mood.READY
				left = num("patience", 2.2)
				still = 0.0
				_spoiled = 0
				sfx("tock")
		Mood.READY:
			left -= delta
			if twitched:
				_spoiled += 1
			if _spoiled >= 3:
				return out + _put_off(tr("Too much!"))
			still = still + delta if speed < 20.0 * k() and is_level() else 0.0
			if still >= num("still", 0.5):
				mood = Mood.STRIKE
				left = 0.7
				judge(1.0)
				pop(Vector2(side * 0.5, eye), tr("It struck!"), GREEN)
				sfx("hit")
				return out + num("fill", 0.24)
			if left <= 0.0:
				# It thought better of it: some of the interest is left.
				judge(0.3, 0.5)
				interest = 0.5
				mood = Mood.WATCH
		Mood.STRIKE, Mood.AWAY:
			left -= delta
			if left <= 0.0:
				# The next look: back in at another depth.
				interest = 0.0
				eye = rng.randf_range(0.32, 0.7) * side
				twitches.clear()
				mood = Mood.WATCH
	return out


## Turns away: the interest is gone and the meter drains.
func _put_off(words: String) -> float:
	mood = Mood.AWAY
	left = 0.9
	interest = 0.0
	twitches.clear()
	judge(0.0)
	pop(Vector2(side * 0.5, eye), words, RED)
	sfx("miss")
	return -num("spook", 0.08)


## The lure follows the finger's height, as fast as a line can be jerked.
func _move(delta: float, fingers: Dictionary) -> void:
	if on_buttons:
		_want = _clamp_y((_want if _want >= 0.0 else lure) + _pad_y * num("pad_speed", 90.0) * k() * delta)
	elif not fingers.is_empty():
		_want = _clamp_y((fingers.values()[0] as Vector2).y)
	if _want < 0.0:
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta / 0.08))
		return
	var before := lure
	lure = move_toward(lure, _want, num("lure", 260.0) * k() * delta)
	speed = lerpf(speed, absf(lure - before) / maxf(delta, 0.0001), 1.0 - exp(-delta / 0.08))


## True on the frame the lure turns round after moving a few pixels: one twitch.
func _twitch() -> bool:
	var moved := lure - _turned_at
	if _way == 0:
		if absf(moved) >= num("jerk", 3.0) * k():
			_way = int(signf(moved))
			_turned_at = lure
		return false
	if signf(moved) == float(_way) or moved == 0.0:
		_turned_at = lure   # still going the same way: the turning point moves along
		return false
	if absf(moved) >= num("jerk", 3.0) * k():
		_way = -_way
		_turned_at = lure
		twitches.append(time)
		return true
	return false


func step(delta: float, fingers: Dictionary) -> float:
	var out := super.step(delta, fingers)
	match mood:
		Mood.READY:
			cue = tr("Hold still…")
		Mood.WATCH:
			cue = tr("Twitch it") if is_level() else tr("Level with its eyes")
		_:
			cue = ""
	return out


func has_autoplay() -> bool:
	return true


## Wiggles at the fish's eyes, well under what puts it off, then holds still.
func autoplay(_delta: float) -> Dictionary:
	var x := side * 0.85
	match mood:
		Mood.WATCH:
			var turns := minf(num("wild", 7.0) * 0.62, 4.0)   # twitches a second
			var y := eye + sin(time * PI * turns) * 6.0 * k()
			return {"fingers": {0: Vector2(x, y)}}
		Mood.READY:
			return {"fingers": {0: Vector2(x, eye)}}
	return {"fingers": {0: Vector2(x, _clamp_y(lure))}}


## Right while it's level with the eyes; the wiggle may go a little past.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	if mood == Mood.STRIKE or mood == Mood.AWAY:
		return {}
	return {"ok": absf(at.y - eye) <= level() + 4.0 * k(), "to": Vector2(at.x, eye)}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	# Reeds down the fish's side.
	for i in 5:
		var x := (3.0 + i * 4.5) * kk
		var sway := sin(time * 0.9 + i) * 2.0 * kk
		canvas.draw_line(Vector2(x, side), Vector2(x + sway, side * (0.12 + 0.06 * (i % 3))), Color("3e8948"), 2.0)
	var fx := side * 0.3
	var strike := 0.0
	if mood == Mood.STRIKE:
		strike = clampf(sin((1.0 - left / 0.7) * PI) * 1.4, 0.0, 1.0)
	elif mood == Mood.AWAY:
		strike = -0.8 * sin((1.0 - left / 0.9) * PI)
	var at := Vector2(fx + strike * side * 0.26, eye)
	# Its eye level, while the game is still teaching (#384's rule: guides on easy fish).
	if mood == Mood.WATCH and difficulty <= 0.5:
		var band := Rect2(side * 0.45, eye - level(), side * 0.45, level() * 2.0)
		canvas.draw_rect(band, Color(1, 1, 1, 0.08))
		for i in 6:
			canvas.draw_line(Vector2(side * 0.46 + i * 9.0 * kk, eye), Vector2(side * 0.46 + (i * 9.0 + 4.0) * kk, eye), FAINT, 1.0)
	_fish(canvas, at, mood == Mood.AWAY, kk)
	# The line and the lure: a small spinner with a hook.
	var lx := side * 0.64
	canvas.draw_line(Vector2(lx, 0), Vector2(lx, lure - 4.0 * kk), Color(1, 1, 1, 0.55), 1.0)
	if mood != Mood.STRIKE or left > 0.45:
		var l := Vector2(lx, lure)
		canvas.draw_colored_polygon(PackedVector2Array([l + Vector2(0, -5) * kk, l + Vector2(4, 0) * kk, l + Vector2(0, 5) * kk, l + Vector2(-4, 0) * kk]), GOLD if is_level() else WHITE)
		canvas.draw_arc(l + Vector2(-2, 7) * kk, 2.5 * kk, 0.0, PI, 8, WHITE, 1.0)
	# Its interest, over its head; a ring closing while it makes up its mind.
	if mood == Mood.WATCH or mood == Mood.READY:
		var bar := Rect2(at + Vector2(-13.0, -17.0) * kk, Vector2(26.0, 3.0) * kk)
		canvas.draw_rect(bar, Color(0, 0, 0, 0.5))
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * interest, bar.size.y)), GOLD if mood == Mood.READY else CYAN)
	if mood == Mood.READY:
		var l := Vector2(lx, lure)
		ring(canvas, l, 10.0 * kk, Color(GOLD, 0.4), 1.0)
		progress_arc(canvas, l, 10.0 * kk, still / maxf(num("still", 0.5), 0.01), GREEN, 2.0)


func _fish(canvas: CanvasItem, at: Vector2, away: bool, kk: float) -> void:
	var d := -1.0 if away else 1.0
	var gape := 0.0
	if mood == Mood.READY:
		gape = 0.6 + 0.4 * sin(time * 10.0)
	elif mood == Mood.STRIKE:
		gape = 1.0
	var tail := at + Vector2(-17.0 * d, 1.0) * kk
	var wag := sin(time * (9.0 if mood == Mood.READY else 4.0)) * 2.0
	canvas.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-8.0 * d, -7.0 + wag) * kk, tail + Vector2(-8.0 * d, 7.0 + wag) * kk]), FISH_DARK)
	var pts := PackedVector2Array()
	for i in 18:
		var a := i * TAU / 18.0
		pts.append(at + Vector2(cos(a) * 18.0 * d, 2.0 + sin(a) * 8.0) * kk)
	canvas.draw_colored_polygon(pts, FISH)
	# The mouth opens as it gets ready.
	var lip := at + Vector2(18.0 * d, 3.0) * kk
	if gape > 0.0:
		canvas.draw_colored_polygon(PackedVector2Array([lip + Vector2(1.0 * d, -3.5 * gape) * kk, lip + Vector2(1.0 * d, 3.5 * gape) * kk, lip + Vector2(-7.0 * d, 0) * kk]), Color("181425"))
	else:
		canvas.draw_line(lip, lip + Vector2(-5.0 * d, 0) * kk, FISH_DARK, 1.0)
	# The eye the lure has to meet.
	var e := at + Vector2(10.0 * d, 0) * kk
	canvas.draw_circle(e, 3.0 * kk, WHITE)
	canvas.draw_circle(e + Vector2(1.0 * d, clampf((lure - eye) / side * 6.0, -1.0, 1.0)) * kk, 1.5 * kk, Color("0e0a14"))
