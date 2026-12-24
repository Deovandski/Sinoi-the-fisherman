extends FightMode
## Roundie Trade (issue #756; Deovandski approved it on 2026-12-13): White
## Roundies can't speak Vraki but understand actions (Beasts.md › White
## Roundies, data/roundies.json), so Sinoi talks to one in gestures.
##
## The Roundie shows a gesture: a few flipper waves, up, down, left or right,
## one after another (`show` seconds each). Then Sinoi repeats it with
## swipes. All of it right fills the meter (`fill`) and the next gesture is
## one wave longer; a wrong wave drains it (`wrong`), the Roundie shakes its
## head and shows the same one again. Taking too long to answer (`patience`)
## drains it too. The first gesture is `length` waves long.
##
## Touch: swipe in the box. A controller or the keyboard: the stick, the
## d-pad or the arrows.

const DIRS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]

var gesture: Array = []     # indexes into DIRS
var shown := 0              # waves shown so far this showing
var answered := 0           # waves Sinoi got right so far
var showing := true
var rounds := 0
var _show_t := 0.0
var _wait := 0.0
var _shake := 0.0
var _down := {}
var _stick := Vector2.ZERO
var _grng := RandomNumberGenerator.new()   # the gestures, whatever Sinoi does
var _bot_t := 0.0


func _start() -> void:
	_grng.seed = hash("roundie|%d" % rng.seed)
	_new_gesture(int(round(num("length", 2.0))))


func _new_gesture(n: int) -> void:
	gesture.clear()
	for i in n:
		gesture.append(_grng.randi() % 4)
	_replay()


func _replay() -> void:
	showing = true
	shown = 0
	answered = 0
	_show_t = 0.0


## A wave from Sinoi: direction index 0 up, 1 right, 2 down, 3 left.
func wave(dir: int) -> float:
	if showing:
		return 0.0
	_wait = 0.0
	if dir == int(gesture[answered]):
		answered += 1
		sfx("tick")
		if answered >= gesture.size():
			rounds += 1
			pop(Vector2(side / 2.0, side * 0.3), tr("It understood!"), GREEN)
			sfx("hit")
			judge(1.0)
			_new_gesture(mini(gesture.size() + 1, int(num("most", 6.0))))
			return num("fill", 0.24)
		return 0.0
	pop(Vector2(side / 2.0, side * 0.3), tr("It tilts its head"), RED)
	sfx("miss")
	judge(0.0)
	_shake = 0.6
	_replay()
	return -num("wrong", 0.08)


static func dir_of(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 1 if v.x > 0.0 else 3
	return 2 if v.y > 0.0 else 0


func touch(index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		_down[index] = at
		return 0.0
	if not _down.has(index):
		return 0.0
	var d: Vector2 = at - (_down[index] as Vector2)
	_down.erase(index)
	if d.length() < num("swipe", 10.0):
		return 0.0
	return wave(dir_of(d))


var _pad_out := 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var way: Vector2 = hands[0].goal - hands[0].start
	return {"dpad": (Vector2(signf(way.x), 0.0) if absf(way.x) > absf(way.y) else Vector2(0.0, signf(way.y))) if hands[0].down else Vector2.ZERO}


func pad_buttons() -> Array:
	return [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]


func pad_button(button: int, pressed: bool) -> void:
	if not pressed:
		return
	var i := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT].find(button)
	if i >= 0:
		_pad_out += wave(i)


## The stick and the arrow keys: each push one way is one wave.
func pad_axis(stick: Vector2) -> void:
	if _stick.length() < 0.6 and stick.length() >= 0.6:
		_pad_out += wave(dir_of(stick))
	_stick = stick


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := _pad_out
	_pad_out = 0.0
	_shake = maxf(_shake - delta, 0.0)
	if showing:
		_show_t += delta
		shown = mini(int(_show_t / num("show", 0.6)), gesture.size())
		if _show_t >= num("show", 0.6) * (gesture.size() + 0.5):
			showing = false
			_wait = 0.0
		cue = tr("Watch the Roundie")
		return out
	cue = tr("Your turn: %d of %d") % [answered, gesture.size()]
	_wait += delta
	if _wait >= num("patience", 4.0):
		_wait = 0.0
		pop(Vector2(side / 2.0, side * 0.3), tr("It got bored"), RED)
		_replay()
		return out - num("wrong", 0.08)
	return out


func has_autoplay() -> bool:
	return true


## Someone watching closely: repeats the gesture a wave at a time.
func autoplay(delta: float) -> Dictionary:
	if showing:
		_bot_t = 0.0
		return {}
	_bot_t += delta
	if _bot_t < num("bot_pace", 0.45):
		return {}
	_bot_t = 0.0
	var dir: Vector2 = DIRS[int(gesture[answered])]
	var from := center() - dir * 15.0
	return {"touches": [[0, from, true], [0, from + dir * 30.0, false]]}


func targets() -> Array:
	return []


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var calm := AccessSettings.calm
	var c := Vector2(side / 2.0, side * 0.42)
	# The sea behind and the Roundie: a round white body, a dark snout.
	canvas.draw_rect(Rect2(0, side * 0.62, side, side * 0.38), Color("124e89"))
	var tilt := 0.0 if calm or _shake <= 0.0 else sin(_shake * 30.0) * 3.0
	canvas.draw_circle(c + Vector2(tilt, 0), 18.0, Color("eef6fa"))
	canvas.draw_circle(c + Vector2(tilt, -12), 10.0, Color("eef6fa"))
	canvas.draw_circle(c + Vector2(tilt - 4, -14), 1.5, Color("181425"))
	canvas.draw_circle(c + Vector2(tilt + 4, -14), 1.5, Color("181425"))
	canvas.draw_circle(c + Vector2(tilt, -9), 2.0, Color("3a4466"))
	# Its flipper waving the shown direction.
	if showing and shown < gesture.size() and _show_t < num("show", 0.6) * gesture.size():
		var dir: Vector2 = DIRS[int(gesture[shown])]
		var phase := fmod(_show_t, num("show", 0.6)) / num("show", 0.6)
		var tip := c + dir * lerpf(22.0, 32.0, 1.0 if calm else sin(phase * PI))
		canvas.draw_line(c + dir * 16.0, tip, Color("c0cbdc"), 3.0)
		_arrow(canvas, c + dir * 40.0, dir, GOLD)
	# The gesture as a row of marks: shown so far, then answered.
	var n := gesture.size()
	for i in n:
		var at := Vector2(side / 2.0 + (i - (n - 1) / 2.0) * 14.0, side * 0.12)
		var known := (showing and i < shown) or (not showing and i < answered)
		ring(canvas, at, 5.0, Color("5a6988"), 1.0)
		if known:
			_arrow(canvas, at, DIRS[int(gesture[i])], GREEN if not showing else WHITE, 0.6)


func _arrow(canvas: CanvasItem, at: Vector2, dir: Vector2, col: Color, scale := 1.0) -> void:
	var s := 7.0 * scale
	var side_dir := dir.orthogonal()
	canvas.draw_colored_polygon(PackedVector2Array([at + dir * s, at - dir * s * 0.4 + side_dir * s * 0.7, at - dir * s * 0.4 - side_dir * s * 0.7]), col)
