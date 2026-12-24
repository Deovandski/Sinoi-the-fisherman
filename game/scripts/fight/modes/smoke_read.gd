extends FightMode
## Read the Smoke (issue #766; Deovandski approved it on 2026-12-13): coloured
## smoke rises ahead. A Nari signal bomb's smoke (the World Lore's Science -
## Nari Bombs.md: red help, cyan done, green safe, yellow retreat, colours
## Forway law made official) or bandits faking one to lure travellers in?
##
## A real signal puffs in a steady rhythm, in round puffs, in exactly its
## colour. A fake stutters, its puffs come out lumpy, and its colour is a
## little off. Watch, then press ✓ (real) or ✗ (fake) at the bottom of the
## box. Right fills the meter (a quick read a little more), wrong drains it,
## and not deciding in time drains a little. Then the next smoke. Harder: better fakes (steadier,
## rounder, truer colours).
##
## A controller's L1 is ✓ and R1 is ✗ (`pad_buttons`, like River Run's
## lanes). High contrast (#610) greys the colours, so there the fakes'
## rhythm and shape give them away more.

const SIGNALS := [Color("e43b44"), Color("2ce8f5"), Color("63c74d"), Color("fee761")]   # red, cyan, green, yellow (the lore's)

var fake := false
var colour := Color.WHITE
var puffs: Array = []       # {at, r, age, lumpy}
var answered := false
var _next_puff := 0.0
var _round_end := 0.0
var _pause := 0.0
var _seen := 0.0
var _puff_times: Array = []   # when each puff of this smoke came, for the CPU's eyes
var _round := 0
var _rrng := RandomNumberGenerator.new()   # this smoke's own rolls: the same smoke whenever it comes


func _start() -> void:
	_new_round()


func _new_round() -> void:
	# Each smoke rolls from its own number, so the fifth smoke is the same
	# however quickly the first four were read (a quicker reader meets the same
	# smokes, sooner).
	_round += 1
	_rrng.seed = hash("%d|%d" % [rng.seed, _round])
	fake = _rrng.randf() < 0.5
	colour = SIGNALS[_rrng.randi() % SIGNALS.size()]
	if fake:
		colour = colour.lerp(Color("8b9bb4") if _rrng.randf() < 0.5 else Color("b86f50"), _tell("hue", 0.3))
	puffs.clear()
	_puff_times.clear()
	answered = false
	_seen = 0.0
	_next_puff = time + 0.2
	_round_end = time + num("look", 5.0)


## How strong a fake's tell is: its tuning, stronger in high contrast where
## colour is gone.
func _tell(key: String, fallback: float) -> float:
	return num(key, fallback) * (1.6 if AccessSettings.high_contrast else 1.0)


## Where the smoke comes from.
func source() -> Vector2:
	return Vector2(side / 2.0, side * 0.68)


## The two answers' spots at the bottom: ✓ left, ✗ right.
func answer_rect(real: bool) -> Rect2:
	var w := side / 2.0 - 6.0
	return Rect2(Vector2(4.0 if real else side / 2.0 + 2.0, side - 24.0), Vector2(w, 20.0))


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"lit": [JOY_BUTTON_LEFT_SHOULDER if hands[0].at.x < side / 2.0 else JOY_BUTTON_RIGHT_SHOULDER] if hands[0].down else []}


func pad_buttons() -> Array:
	return [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]


func pad_button(button: int, pressed: bool) -> void:
	if pressed:
		_pending = 1 if button == JOY_BUTTON_LEFT_SHOULDER else 2


var _pending := 0   # a controller's answer, taken on the next step: 1 real, 2 fake


func contrast_match() -> Color:
	return GOLD


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	if answer_rect(true).has_point(at):
		return _answer(true)
	if answer_rect(false).has_point(at):
		return _answer(false)
	return 0.0


func _answer(real: bool) -> float:
	if answered or _pause > 0.0:
		return 0.0
	answered = true
	_pause = 0.9
	if real != fake:
		judge(1.0)
		pop(source() + Vector2(0, -50), tr("A real signal") if not fake else tr("Bandits' fake"), GREEN)
		sfx("hit")
		# A quick read is worth a little more than a slow one.
		return num("fill", 0.2) * lerpf(1.2, 0.8, clampf((_seen - 1.0) / 4.0, 0.0, 1.0))
	judge(0.0)
	pop(source() + Vector2(0, -50), tr("A real signal") if not fake else tr("Bandits' fake"), RED)
	sfx("miss")
	return -num("wrong", 0.2)


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	if _pending != 0:
		out += _answer(_pending == 1)
		_pending = 0
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_new_round()
		_drift(delta)
		return out
	_seen += delta
	cue = tr("Real or fake?")
	if time >= _next_puff:
		var lumpy := fake and _rrng.randf() < _tell("lumpy", 0.6)
		puffs.append({"at": source(), "r": 3.0, "age": 0.0, "lumpy": lumpy, "squash": _rrng.randf_range(0.5, 1.5) if lumpy else 1.0})
		_puff_times.append(time)
		var beat := num("beat", 0.7)
		_next_puff = time + (beat * _rrng.randf_range(1.0 - _tell("stutter", 0.4), 1.0 + _tell("stutter", 0.4)) if fake else beat)
	_drift(delta)
	if time >= _round_end and not answered:
		answered = true
		_pause = 0.6
		pop(source() + Vector2(0, -50), tr("Too slow"), RED)
		out -= num("late", 0.05)
	return out


func _drift(delta: float) -> void:
	for p in puffs:
		p.age += delta
		p.at += Vector2(sin(p.age * 1.7) * 4.0, -16.0) * delta
		p.r += delta * 5.0
	puffs = puffs.filter(func(p): return p.age < 3.5)


func has_autoplay() -> bool:
	return true


## Watch a moment, then answer by what can be seen, as a person would: a
## lumpy puff or an uneven beat says fake (so a good fake can fool it too).
func autoplay(_delta: float) -> Dictionary:
	if answered or _pause > 0.0 or _seen < num("bot_look", 2.2):
		return {}
	var looks_fake := puffs.any(func(p): return p.lumpy)
	var beat := num("beat", 0.7)
	for i in range(1, _puff_times.size()):
		looks_fake = looks_fake or absf(float(_puff_times[i]) - float(_puff_times[i - 1]) - beat) > beat * 0.15
	var spot := answer_rect(not looks_fake).get_center()
	return {"touches": [[0, spot, true], [0, spot, false]]}


func targets() -> Array:
	return [{"at": answer_rect(true).get_center(), "radius": 10.0}, {"at": answer_rect(false).get_center(), "radius": 10.0}]


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The treeline the smoke rises from.
	var y := source().y + 4.0
	for i in 9:
		var x := side * i / 8.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y + 12), Vector2(x, y - 6 - (i % 3) * 3), Vector2(x + 9, y + 12)]), Color("0e1a14"))
	canvas.draw_rect(Rect2(0, y + 12, side, side - y - 12), Color("0e1a14"))
	for p in puffs:
		var fade := clampf(1.0 - p.age / 3.5, 0.0, 1.0)
		var c := Color(colour, 0.85 * fade)
		if p.lumpy:
			canvas.draw_circle(p.at + Vector2(-p.r * 0.4, 0), p.r * 0.7, c)
			canvas.draw_circle(p.at + Vector2(p.r * 0.5, -p.r * 0.2 * p.squash), p.r * 0.6, c)
			canvas.draw_circle(p.at + Vector2(0, p.r * 0.3), p.r * 0.5 * p.squash, c)
		else:
			canvas.draw_circle(p.at, p.r, c)
	# The answers: ✓ real, ✗ fake.
	for real in [true, false]:
		var r := answer_rect(real)
		canvas.draw_rect(r, Color("181425"))
		canvas.draw_rect(r, GREEN if real else RED, false, 1.0)
		var c := r.get_center()
		if real:
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1, 4), c + Vector2(6, -5)]), GREEN, 2.0)
		else:
			canvas.draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), RED, 2.0)
			canvas.draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), RED, 2.0)
