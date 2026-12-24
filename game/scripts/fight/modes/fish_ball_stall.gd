extends FightMode
## Fish Ball Stall (issue #763; Deovandski approved it on 2026-12-13):
## Fried Fish Balls, Sanbi's street food (Kingdoms.md › Sanbi: Sanbi fish
## dried and ground, mixed with Domar flour and fried, ten on a wooden
## stick, 5 pearls a stick). Sinoi works the stall, one stick at a time,
## in a chain of four short steps:
##
## 1. **Grind:** circle a finger round the mortar (`grind` turns).
## 2. **Roll:** tap to roll the balls, two a tap (`roll` taps for ten).
## 3. **Fry:** hold to lower the basket, let go when they're golden: the
##    colour moves from pale through golden to burnt (`fry` seconds to
##    golden, within `golden` either side).
## 4. **Skewer:** the stick slides back and forth over the balls; tap when
##    it's lined up (within `line` of the middle).
##
## Each stick's quality is the fry and the skewer (0..1); a good one (at
## least `good`) sells for `price` pearls, a poor one for `poor_price`. A
## sold stick fills the meter by its quality (`fill`) as the queue of
## customers cheers up; a slow phase drains it (`impatience` a second past
## `slow` seconds on one phase). Busier times bring a faster queue.
##
## A controller or the keyboard: the stick circles the mortar, A rolls,
## holds the basket down and skewers.

enum Step { GRIND, ROLL, FRY, SKEWER }

var phase := Step.GRIND
var sticks: Array = []        # each sold stick's quality
var _angle := 0.0             # turns ground so far
var _last_angle := INF
var _rolled := 0
var _frying := false
var _fry_t := 0.0
var _fry_q := 0.0
var _skew_x := 0.0
var _skew_dir := 1.0
var _step_t := 0.0
var _pad_a := false
var _pad_stick := Vector2.ZERO
var _bot_t := 0.0


func _start() -> void:
	_new_stick()


func _new_stick() -> void:
	phase = Step.GRIND
	_angle = 0.0
	_last_angle = INF
	_rolled = 0
	_frying = false
	_fry_t = 0.0
	_fry_q = 0.0
	_skew_x = 0.0
	_step_t = 0.0


func mortar() -> Vector2:
	return Vector2(side / 2.0, side * 0.55)


func good_sticks() -> int:
	return sticks.filter(func(q): return float(q) >= num("good", 0.5)).size()


## Pearls for everything sold so far.
func takings() -> int:
	var good := good_sticks()
	return good * int(num("price", 5.0)) + (sticks.size() - good) * int(num("poor_price", 3.0))


## How done the balls in the oil are: 0 raw, 1 golden, 2 burnt.
func doneness() -> float:
	return _fry_t / num("fry", 1.6)


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	match phase:
		Step.ROLL:
			if pressed:
				_roll()
		Step.FRY:
			if pressed:
				_frying = true
			elif _frying:
				return _take_out()
		Step.SKEWER:
			if pressed:
				return _skewer()
		Step.GRIND:
			if pressed:
				_last_angle = (at - mortar()).angle()
	return 0.0


func _roll() -> void:
	_rolled += 1
	sfx("tick")
	if _rolled >= int(num("roll", 5.0)):
		phase = Step.FRY
		_step_t = 0.0


func _take_out() -> float:
	_frying = false
	var off := absf(doneness() - 1.0)
	_fry_q = clampf(1.0 - off / maxf(num("golden", 0.25) * 2.0, 0.01), 0.0, 1.0)
	if off <= num("golden", 0.25):
		pop(mortar() + Vector2(0, -20), tr("Golden!"), GREEN)
		sfx("steam")
	else:
		pop(mortar() + Vector2(0, -20), tr("Too pale") if doneness() < 1.0 else tr("Burnt"), RED)
		sfx("miss")
	phase = Step.SKEWER
	_step_t = 0.0
	return 0.0


func _skewer() -> float:
	var off := absf(_skew_x)
	var skew_q := clampf(1.0 - off / maxf(num("line", 10.0) * 2.0, 0.01), 0.0, 1.0)
	var q := (_fry_q + skew_q) / 2.0
	sticks.append(q)
	judge(q)
	if q >= num("good", 0.5):
		pop(mortar() + Vector2(0, -26), tr("Sold! %d pearls") % int(num("price", 5.0)), GREEN)
		sfx("hit")
	else:
		pop(mortar() + Vector2(0, -26), tr("Sold cheap: %d pearls") % int(num("poor_price", 3.0)), WHITE)
		sfx("tock")
	_new_stick()
	return num("fill", 0.16) * q


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var h: Dictionary = hands[0]
	if phase == Step.GRIND:
		return {"stick": ((h.at - mortar()) as Vector2).limit_length(16.0) / 16.0 if h.down else Vector2.ZERO, "lit": []}
	return {"stick": Vector2.ZERO, "lit": [JOY_BUTTON_A] if h.down else []}


func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button != JOY_BUTTON_A:
		return
	_pad_a = pressed
	_pad_out += touch(0, mortar(), pressed)


var _pad_out := 0.0


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick


func _step(delta: float, fingers: Dictionary) -> float:
	var out := _pad_out
	_pad_out = 0.0
	_step_t += delta
	match phase:
		Step.GRIND:
			var at := Vector2.INF
			for f in fingers.values():
				at = f
				break
			if _pad_stick.length() > 0.5:
				at = mortar() + _pad_stick * 20.0
			if at != Vector2.INF:
				var a := (at - mortar()).angle()
				if _last_angle != INF:
					_angle += absf(angle_difference(_last_angle, a)) / TAU
				_last_angle = a
			else:
				_last_angle = INF
			if _angle >= num("grind", 1.5):
				phase = Step.ROLL
				_step_t = 0.0
				sfx("tock")
			cue = tr("Grind: circle the mortar")
		Step.ROLL:
			cue = tr("Roll: tap for each pair of balls")
		Step.FRY:
			if _frying:
				_fry_t += delta
				if doneness() >= 2.2:
					out += _take_out()   # left far too long: out they come, burnt
			cue = tr("Fry: hold, let go when golden")
		Step.SKEWER:
			_skew_x += _skew_dir * num("slide", 50.0) * delta
			if absf(_skew_x) > side * 0.3:
				_skew_x = clampf(_skew_x, -side * 0.3, side * 0.3)
				_skew_dir *= -1.0
			cue = tr("Skewer: tap when it lines up")
	if _step_t > num("slow", 3.0):
		out -= num("impatience", 0.03) * delta
	return out


func has_autoplay() -> bool:
	return true


## A cook who knows the stall: circles steadily, taps the rolls, lifts the
## basket at golden and skewers when the stick lines up.
func autoplay(delta: float) -> Dictionary:
	_bot_t += delta
	var c := mortar()
	match phase:
		Step.GRIND:
			var a := _bot_t * TAU * 1.2
			return {"fingers": {0: c + Vector2.from_angle(a) * 16.0}}
		Step.ROLL:
			if _bot_t >= 0.2:
				_bot_t = 0.0
				var at := c + Vector2((_rolled % 5 - 2) * 9.0, 0.0)   # each pair where it's rolled
				return {"touches": [[0, at, true], [0, at, false]]}
		Step.FRY:
			if not _frying:
				return {"touches": [[0, c, true]]}
			if doneness() >= 0.98:
				return {"touches": [[0, c, false]]}
			return {"fingers": {0: c}}
		Step.SKEWER:
			if absf(_skew_x + _skew_dir * num("slide", 50.0) * 0.1) <= 2.0:
				return {"touches": [[0, c, true], [0, c, false]]}
	return {}


func targets() -> Array:
	return []


func contrast_match() -> Color:
	return GOLD


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := mortar()
	# The stall's counter and the sticks sold so far.
	canvas.draw_rect(Rect2(0, side * 0.82, side, side * 0.18), Color("733e39"))
	for i in mini(sticks.size(), 12):
		var x := 6.0 + i * 9.0
		canvas.draw_line(Vector2(x, side * 0.97), Vector2(x, side * 0.84), Color("e4a672"), 1.0)
		canvas.draw_circle(Vector2(x, side * 0.86), 2.0, Color("feae34") if float(sticks[i]) >= num("good", 0.5) else Color("8f563b"))
	# The four steps across the top, the current one lit.
	var names := [tr("Grind"), tr("Roll"), tr("Fry"), tr("Skewer")]
	for i in 4:
		var r := Rect2(4.0 + i * (side - 8.0) / 4.0, 3.0, (side - 8.0) / 4.0 - 2.0, 10.0)
		canvas.draw_rect(r, Color("2a4d63") if i == phase else Color("16303f"))
		text(canvas, r.get_center(), names[i], GOLD if i == phase else Color("8b9bb4"), 6)
	match phase:
		Step.GRIND:
			canvas.draw_circle(c, 22.0, Color("8b9bb4"))
			canvas.draw_circle(c, 17.0, Color("5a6988"))
			canvas.draw_arc(c, 19.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(_angle / num("grind", 1.5), 0.0, 1.0), 24, GOLD, 2.0)
			canvas.draw_circle(c, 9.0 * clampf(_angle / num("grind", 1.5), 0.2, 1.0), Color("dcd7c3"))
		Step.ROLL:
			var need := int(num("roll", 5.0)) * 2
			for i in need:
				var at := c + Vector2((i % 5 - 2) * 9.0, (i / 5) * 9.0 - 4.0)
				if i < _rolled * 2:
					canvas.draw_circle(at, 3.5, Color("dcd7c3"))
				else:
					ring(canvas, at, 3.5, Color("5a6988"), 1.0)
		Step.FRY:
			canvas.draw_rect(Rect2(c.x - 26.0, c.y - 6.0, 52.0, 24.0), Color("181425"))
			canvas.draw_rect(Rect2(c.x - 24.0, c.y - 2.0, 48.0, 18.0), Color("feae34", 0.35))
			var d := doneness()
			var ball := Color("dcd7c3").lerp(Color("feae34"), clampf(d, 0.0, 1.0)).lerp(Color("5d3a2a"), clampf(d - 1.0, 0.0, 1.0))
			var dip := 8.0 if _frying else -8.0
			for i in 5:
				canvas.draw_circle(c + Vector2((i - 2) * 9.0, dip), 3.5, ball)
			# The doneness gauge: golden in green.
			var bar := Rect2(c.x - 30.0, c.y + 24.0, 60.0, 4.0)
			canvas.draw_rect(bar, Color("181425"))
			var g := num("golden", 0.25)
			canvas.draw_rect(Rect2(bar.position.x + bar.size.x * (1.0 - g) / 2.0, bar.position.y, bar.size.x * g, bar.size.y), Color(GREEN, 0.55))
			canvas.draw_rect(Rect2(bar.position.x + bar.size.x * clampf(d / 2.0, 0.0, 1.0) - 1.0, bar.position.y - 1.0, 2.0, 6.0), GOLD)
		Step.SKEWER:
			for i in 10:
				canvas.draw_circle(c + Vector2((i - 4.5) * 6.0, 0.0), 2.8, Color("feae34").lerp(Color("5d3a2a"), 0.0 if _fry_q > 0.5 else 0.5))
			var sx := c.x + _skew_x
			canvas.draw_line(Vector2(sx - 34.0, c.y), Vector2(sx + 34.0, c.y), Color("e4a672"), 1.0)
			canvas.draw_line(Vector2(c.x, c.y - 8.0), Vector2(c.x, c.y - 5.0), Color(GREEN), 1.0)
	text(canvas, Vector2(side / 2.0, side * 0.78), tr("Takings: %d pearls") % takings(), WHITE, 7)
