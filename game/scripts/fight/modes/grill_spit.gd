extends FightMode
## Grill Spit: Grill the Fish's own game (#602; it turned the spit on Reel
## Spin's code since #430). Deovandski: "Tweak the minigame to be about
## keeping a 'perfect' rhytm. Also add Sound FX of steam/cooking as the user
## gets into the rhytm."
##
## The coals glow to a beat. A ring closes on the spit's handle with each
## beat: tap as it meets the handle and the spit turns a quarter, the side
## that was over the coals comes up browned. On the beat ("Perfect", within
## 'perfect' seconds) it fills the most; near it ("Good", within 'good') a
## little; a beat let go by scorches that side, and a tap between beats is
## off the beat. Both drain and break the rhythm.
##
## The rhythm: every Perfect in a row takes it up a step (0 to 3, shown by
## the pips under the handle). The sizzle grows with it (sizzle1..3), steam
## puffs rise from the second step, a hiss of steam at the third, and the
## meter fills more the higher it is ('streak_bonus' a step).
##
## Harder fish: a quicker beat ('beat', seconds), and the beat drifts slowly
## faster and slower ('drift'), so the ear has to follow it, not count it.
## Kind "timing": on a mouse or a controller it's played at the handle
## (FightStage's fixed spot), with a flashing A beside it.

const MAX_LEVEL := 3

var level := 0          # the rhythm, 0..MAX_LEVEL
var streak := 0         # Perfects in a row
var turns := 0          # quarter turns made
var _next_beat := 0.0   # the time of the beat to tap
var _tapped := false    # this beat has been tapped
var _flash := 0.0       # > 0: the handle glows from a tap
var _scorch := 0.0      # > 0: smoke from a scorched side
var _puffs: Array = []  # steam puffs: {at, age}
var _bot_tap := false


func max_fingers() -> int:
	return 1


func _start() -> void:
	_next_beat = 1.0


## Seconds between beats now: drifting round its tuning (harder drifts more).
func beat() -> float:
	var b := num("beat", 0.7)
	return b * (1.0 + sin(time * 0.35) * num("drift", 0.0))


func handle() -> Vector2:
	return center() + Vector2(0.0, side * 0.08)


## On a mouse or a controller it's played at the handle (#600).
func fixed_spot() -> Vector2:
	return handle()


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	# The beat to tap stays the next one until its window has closed.
	if _tapped:
		return _off_beat()
	_tapped = true
	return _judge_tap(time - late() - _next_beat)   # judged his Timing offset earlier (#941)


func _judge_tap(off: float) -> float:
	var err := absf(off)
	if err <= num("perfect", 0.06):
		streak += 1
		level = mini(MAX_LEVEL, streak / 2 + (1 if streak >= 1 else 0))
		_turn()
		judge(1.0)
		pop(handle() + Vector2(0, -16), tr("Perfect!"), GREEN)
		sfx("sizzle%d" % maxi(level, 1))
		if level >= MAX_LEVEL:
			sfx("steam")
		return num("fill", 0.04) * (1.0 + num("streak_bonus", 0.25) * level)
	if err <= num("good", 0.14):
		streak = 0
		level = maxi(level - 1, 0)
		_turn()
		judge(0.6)
		pop(handle() + Vector2(0, -16), tr("Good"), GOLD)
		sfx("sizzle1")
		return num("fill", 0.04) * num("good_fill", 0.6)
	return _off_beat(tr("Early") if off < 0.0 else tr("Late"))


func _off_beat(why := "") -> float:
	_break(why if why != "" else tr("Off the beat"))
	return -num("drain", 0.05) * 0.5


func _turn() -> void:
	turns += 1
	_flash = 0.15


func _break(why: String) -> void:
	streak = 0
	level = 0
	judge(0.0)
	pop(handle() + Vector2(0, -16), why, RED)
	sfx("miss")


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := 0.0
	_flash = maxf(_flash - delta, 0.0)
	_scorch = maxf(_scorch - delta, 0.0)
	# The beat goes by: an untapped one scorches the side on the coals.
	if time - late() > _next_beat + num("good", 0.14):   # the player's Timing offset (#941)
		if not _tapped:
			_break(tr("Scorched!"))
			_scorch = 0.6
			out -= num("drain", 0.05)
		_tapped = false
		_next_beat += beat()
		if level > 0:
			sfx("sizzle%d" % level)
	# Steam from the second step up.
	if level >= 2 and rng.randf() < delta * 2.0 * level:
		_puffs.append({"at": handle() + Vector2(rng.randf_range(-side * 0.3, side * 0.3), -side * 0.18), "age": 0.0})
	for p in _puffs:
		p.age += delta
	_puffs = _puffs.filter(func(p): return p.age < 1.2)
	cue = tr("Tap with the beat") if turns == 0 else ""
	return out


func has_autoplay() -> bool:
	return true


## Taps right on each beat.
func autoplay(_delta: float) -> Dictionary:
	if _bot_tap:
		_bot_tap = false
		return {"touches": [[0, handle(), false]]}
	if not _tapped and absf(time - _next_beat) < 0.012:
		_bot_tap = true
		return {"touches": [[0, handle(), true]]}
	return {}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var h := handle()
	# The coals, glowing on the beat.
	var to_beat := clampf((_next_beat - time) / beat(), 0.0, 1.0)
	var glow := 1.0 - to_beat
	var bed := Rect2(side * 0.12, side * 0.78, side * 0.76, side * 0.1)
	canvas.draw_rect(bed, Color(0.15, 0.08, 0.06))
	for k in 9:
		var x := bed.position.x + (k + 0.5) * bed.size.x / 9.0
		var flick := 0.5 + 0.5 * sin(time * 9.0 + k * 1.7)
		canvas.draw_circle(Vector2(x, bed.get_center().y), 3.0 + flick, Color(RED, 0.35 + 0.4 * glow))
		canvas.draw_circle(Vector2(x, bed.get_center().y - 1.0), 1.5 + flick * 0.5, Color(GOLD, 0.3 + 0.6 * glow))
	# The spit across, the handle on it, turned by a quarter each tap.
	canvas.draw_line(Vector2(side * 0.1, h.y), Vector2(side * 0.9, h.y), Color(WHITE, 0.6), 2.0)
	var a := turns * PI / 2.0 - PI / 2.0
	var arm := Vector2.from_angle(a) * 9.0
	canvas.draw_line(h, h + arm, Color(WHITE, 0.9), 2.0)
	canvas.draw_circle(h + arm, 2.5, GOLD)
	canvas.draw_circle(h, 3.0, Color(GOLD, 1.0 if _flash > 0.0 else 0.7))
	# The beat: a ring closing on the handle, gold on its last stretch.
	var r := 6.0 + to_beat * side * 0.3
	ring(canvas, h, r, Color(GOLD if to_beat < 0.25 else WHITE, 0.4 + 0.5 * glow), 2.0)
	ring(canvas, h, 6.0, Color(WHITE, 0.25), 1.0)
	# The rhythm's steps.
	for k in MAX_LEVEL:
		var p := h + Vector2((k - 1) * 8.0, 18.0)
		if k < level:
			canvas.draw_circle(p, 2.5, GREEN)
		else:
			ring(canvas, p, 2.5, Color(WHITE, 0.35), 1.0)
	# Steam, and smoke from a scorched side.
	for p in _puffs:
		var u: float = p.age / 1.2
		canvas.draw_circle(p.at + Vector2(sin(u * 6.0) * 3.0, -u * side * 0.3), 2.0 + u * 4.0, Color(WHITE, 0.35 * (1.0 - u)))
	if _scorch > 0.0:
		for k in 3:
			canvas.draw_circle(h + Vector2(k * 6.0 - 6.0, -10.0 - (0.6 - _scorch) * 30.0), 3.0 + k, Color(0.1, 0.1, 0.1, _scorch))
