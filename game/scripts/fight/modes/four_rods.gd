extends FightMode
## Four Rods (issue #1027; the mini game review of 2026-12-22, item N5,
## approved by Deovandski): four rods on the rail and four floats to watch at
## once. Each float dips a step at a time; tap it on the third dip. Game &
## Watch Egg's four places, each moving towards trouble one step at a time.
## Schooling fish come at it: the Hotasol's little lights at dusk, the
## Piraspa ("one smells blood and the whole school knows it").
##
## A hook on the third dip fills. Too soon scares the fish, too late and the
## bait's gone: both drain. Harder: quicker dips, more floats going at once,
## and nibbles that stop at the second dip and come back up. Watch the Float
## (#674) is the wait before a fight, one float: here the skill is splitting
## your eyes.
##
## One finger, a tap (a Tap game, like Shadow Taps). A controller has a
## button per rod: X, Y, A and B, left to right. Generous timing widens the
## third dip (`window`, access.json).

const RODS := 4
const ROD_BUTTONS := [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B]
const ROD_WOOD := Color("c8a26a")

## One per rod: {"dip": 0 to 3, "left": seconds left of this step, "fake":
## stops at the second dip, "up": coming back up from a nibble,
## "flash": seconds left of a mark, "good": what kind}.
var floats: Array = []
var _next := 0.0
var _last := -1
var _pad_meter := 0.0


func max_fingers() -> int:
	return 1


func _start() -> void:
	for i in RODS:
		floats.append({"dip": 0, "left": 0.0, "fake": false, "up": false, "flash": 0.0, "good": false})
	_next = 0.5


func lane_w() -> float:
	return side / RODS


## Where rod `i`'s float sits at step `dip`.
func float_at(i: int, dip: int) -> Vector2:
	return Vector2((i + 0.5) * lane_w(), side * 0.46 + dip * 13.0 * side / 120.0)


func busy() -> int:
	return floats.filter(func(f): return int(f.dip) > 0).size()


func contrast_match() -> Color:
	return GOLD


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := _pad_meter
	_pad_meter = 0.0
	_next -= delta
	if _next <= 0.0:
		if busy() < int(round(num("most", 2.0))):
			_dip_one()
			_next = num("every", 1.2) * rng.randf_range(0.8, 1.2)
		else:
			_next = 0.1
	for i in RODS:
		var f: Dictionary = floats[i]
		f.flash = maxf(float(f.flash) - delta, 0.0)
		if int(f.dip) == 0:
			continue
		f.left -= delta
		if f.left > 0.0:
			continue
		if int(f.dip) == 3:
			# The bait's gone.
			out -= num("drain", 0.07)
			judge(0.0)
			pop(float_at(i, 3), tr("Bait gone!"), RED)
			sfx("miss")
			_clear(f, false)
		elif bool(f.up):
			_clear(f, true, 0.0)
		elif bool(f.fake) and int(f.dip) == 2:
			f.dip = 1
			f.up = true
			f.left = num("dip", 0.55) * 0.7
		else:
			f.dip += 1
			f.left = num("window", 0.8) if int(f.dip) == 3 else num("dip", 0.55)
			sfx("tock" if int(f.dip) == 3 else "tick")
	return out


## One idle rod gets a fish, never the same rod twice in a row.
func _dip_one() -> void:
	var idle: Array = range(RODS).filter(func(i): return int(floats[i].dip) == 0 and i != _last)
	if idle.is_empty():
		return
	_last = idle[rng.randi() % idle.size()]
	var f: Dictionary = floats[_last]
	f.dip = 1
	f.up = false
	f.fake = rng.randf() < num("nibble", 0.0)
	f.left = num("dip", 0.55)
	sfx("tick")


func _clear(f: Dictionary, good: bool, flash := 0.35) -> void:
	f.dip = 0
	f.up = false
	f.fake = false
	f.left = 0.0
	f.flash = flash
	f.good = good


## Rod `i` is pulled: hooked on the third dip, else too soon.
func _pull(i: int) -> float:
	var f: Dictionary = floats[i]
	if int(f.dip) == 3:
		judge(1.0)
		pop(float_at(i, 3), tr("Hooked!"), GREEN)
		sfx("hit")
		_clear(f, true)
		return num("fill", 0.09)
	if int(f.dip) == 0:
		if float(f.flash) > 0.0:
			return 0.0   # just hooked or lost: a late tap isn't a mistake
		judge(0.0, 0.3)
		return -num("drain", 0.07) * 0.3
	judge(0.0)
	pop(float_at(i, int(f.dip)), tr("Too soon!"), GOLD)
	sfx("miss")
	_clear(f, false)
	return -num("drain", 0.07) * 0.7


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed or at.x < 0.0 or at.x > side:
		return 0.0
	return _pull(clampi(int(at.x / lane_w()), 0, RODS - 1))


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"lit": [ROD_BUTTONS[clampi(int(hands[0].at.x / lane_w()), 0, RODS - 1)]] if hands[0].down else []}


func pad_buttons() -> Array:
	return ROD_BUTTONS


func pad_button(button: int, pressed: bool) -> void:
	var i := ROD_BUTTONS.find(button)
	if pressed and i >= 0:
		_pad_meter += _pull(i)


func has_autoplay() -> bool:
	return true


## Taps each float a beat after its third dip.
func autoplay(_delta: float) -> Dictionary:
	for i in RODS:
		var f: Dictionary = floats[i]
		if int(f.dip) == 3 and float(f.left) < num("window", 0.8) - 0.06:
			var at := float_at(i, 3)
			return {"touches": [[0, at, true], [0, at, false]]}
	return {}


## The touch standard (#333): the floats on their third dip, the most urgent first.
func targets() -> Array:
	var due: Array = range(RODS).filter(func(i): return int(floats[i].dip) == 3)
	due.sort_custom(func(a, b): return float(floats[a].left) < float(floats[b].left))
	return due.map(func(i): return {"at": float_at(i, 3), "radius": 10.0 * side / 120.0})


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := side / 120.0
	var wy := side * 0.46
	canvas.draw_rect(Rect2(0, wy, side, side - wy), Color(0.07, 0.31, 0.54, 0.3))
	canvas.draw_line(Vector2(0, wy), Vector2(side, wy), Color("c0cbdc"), 1.0)
	# The rail with its four rods, each bent by what's on it.
	canvas.draw_rect(Rect2(0, 7.0 * kk, side, 4.0 * kk), Color("8f563b"))
	for i in RODS:
		var f: Dictionary = floats[i]
		var dip := int(f.dip)
		var x := (i + 0.5) * lane_w()
		var tip := Vector2(x, (22.0 + dip * 3.0) * kk)
		canvas.draw_polyline(PackedVector2Array([Vector2(x - 9.0 * kk, 3.0 * kk), Vector2(x - 5.0 * kk, 13.0 * kk), tip]), ROD_WOOD, 2.0)
		canvas.draw_rect(Rect2(Vector2(x - 11.0 * kk, 5.0 * kk), Vector2(4.0, 8.0) * kk), Color("5b3a29"))
		var at := float_at(i, dip)
		canvas.draw_line(tip, at + Vector2(0, -5.0 * kk), Color(1, 1, 1, 0.6), 1.0)
		# Every step's faint ghost, as on an old LCD handheld.
		for s in 4:
			if s != dip:
				_float(canvas, float_at(i, s), 0.13, false, kk)
		_float(canvas, at, 1.0, dip == 3, kk)
		if dip > 0:
			for r in dip:
				canvas.draw_arc(Vector2(x, at.y + 5.0 * kk), (7.0 + r * 3.0) * kk, 0.15 * PI, 0.85 * PI, 10, Color(1, 1, 1, 0.35), 1.0)
		if dip == 3:
			progress_arc(canvas, at, 10.0 * kk, float(f.left) / maxf(num("window", 0.8), 0.01), GOLD, 2.0)
		if float(f.flash) > 0.0:
			ring(canvas, float_at(i, 3), (8.0 + (0.35 - float(f.flash)) * 20.0) * kk, GREEN if bool(f.good) else RED, 2.0)
		if on_buttons:
			var g := button_glyph(ROD_BUTTONS[i])
			if g != null:
				canvas.draw_texture(g, (Vector2(x, side - 8.0 * kk) - g.get_size() / 2.0).round(), Color(1, 1, 1, 0.8))


func _float(canvas: CanvasItem, at: Vector2, alpha: float, hot: bool, kk: float) -> void:
	canvas.draw_line(at + Vector2(0, -6.0) * kk, at + Vector2(0, -3.0) * kk, Color(WHITE, alpha), 1.0)
	canvas.draw_circle(at, 4.0 * kk, Color(WHITE, alpha))
	canvas.draw_rect(Rect2(at + Vector2(-4.0, -1.0) * kk, Vector2(8.0, 3.0) * kk), Color(GOLD if hot else RED, alpha))
