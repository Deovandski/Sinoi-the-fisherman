extends FightMode
## Egua Gait (issue #748; Deovandski approved it on 2026-12-13): Sinoi on
## his Egua, outrunning trouble on the road (Fauna.md › Egua: a heavy horse
## that carries the four kingdoms' trade; "They love to be petted").
##
## The threat comes from the left; the gap to it is the bar along the top.
## Four gaits: walk, trot, canter, gallop (`gaits`, as fast as each is). A
## gait faster than the threat (`chase`, which surges now and then) opens
## the gap; a slower one closes it. Faster gaits tire the Egua (`tire`), and
## more so under a heavy load (`load`, how full the backpack is, from the
## road: 0 empty, 1 full). At walk it gets its breath back (`rest`), faster
## while Sinoi pets it (`pet`). Spent, it drops to a walk until it has
## breath again. With a good gap the meter fills (`fill`); with the threat
## close it drains (`drain`); caught, it drops (`caught`) and the Egua
## breaks away again.
##
## Touch: swipe up for a faster gait, down for a slower one; hold still to
## pet (at a walk or trot). A controller or the keyboard: up and down on the
## d-pad, the stick or the arrows, and hold A or Space to pet.

var gait := 1
var stamina := 1.0
var gap := 0.5            # 0 caught .. 1 well away
var petting := false
var spent := false        # out of breath: walks until it's back
var catches := 0
var _down := {}           # finger -> {"at", "t"}
var _pad_pet := false
var _stick_y := 0.0
var _crng := RandomNumberGenerator.new()   # the threat's surges, whatever Sinoi does
var _surge := 0.0
var _next_surge := 2.0
var _stride := 0.0


func _start() -> void:
	_crng.seed = hash("chase|%d" % rng.seed)
	_next_surge = _crng.randf_range(2.0, 4.0)


func speed_of(g: int) -> float:
	var speeds: Variant = tuning.get("gaits", [0.5, 0.85, 1.15, 1.45])
	return float((speeds as Array)[clampi(g, 0, 3)])


func chase_speed() -> float:
	return num("chase", 1.0) + _surge


## How fast each gait tires the Egua, with its load: the walk rests it.
func tire_rate(g: int) -> float:
	if g == 0:
		return -num("rest", 0.08)
	return num("tire", 0.1) * [0.0, 0.4, 1.0, 1.9][g] * (1.0 + num("load", 0.0) * num("load_weight", 0.8))


func shift(up: bool) -> void:
	if up and spent:
		pop(Vector2(side * 0.6, side * 0.45), tr("Out of breath"), RED)
		return
	var was := gait
	gait = clampi(gait + (1 if up else -1), 0, 3)
	if gait != was:
		sfx("tick" if up else "tock")


func touch(index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		_down[index] = {"at": at, "t": time}
		return 0.0
	if not _down.has(index):
		return 0.0
	var dy: float = at.y - (_down[index].at as Vector2).y
	_down.erase(index)
	if absf(dy) >= num("swipe", 10.0):
		shift(dy < 0.0)
	return 0.0


var _bot_wait := 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var h: Dictionary = hands[0]
	var way: Vector2 = h.goal - h.start
	if absf(way.y) > num("swipe", 10.0):
		return {"dpad": Vector2(0.0, signf(way.y)) if h.down else Vector2.ZERO, "lit": []}
	return {"dpad": Vector2.ZERO, "lit": [JOY_BUTTON_A] if h.down else []}   # a hand on its neck


func pad_buttons() -> Array:
	return [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A:
		_pad_pet = pressed
	elif pressed:
		shift(button == JOY_BUTTON_DPAD_UP)


## The stick and the arrow keys: a push up or down is one shift.
func pad_axis(stick: Vector2) -> void:
	if absf(_stick_y) < 0.6 and absf(stick.y) >= 0.6:
		shift(stick.y < 0.0)
	_stick_y = stick.y


func _step(delta: float, fingers: Dictionary) -> float:
	# Petting: a finger held still, or A.
	petting = _pad_pet
	for i in fingers:
		if _down.has(i) and time - float(_down[i].t) > 0.25 and ((fingers[i] as Vector2) - (_down[i].at as Vector2)).length() < num("swipe", 10.0):
			petting = true
	if gait >= 2:
		petting = false   # no petting at a canter
	# The threat surges now and then.
	if time >= _next_surge:
		_surge = num("surge", 0.25)
		_next_surge = time + _crng.randf_range(2.5, 5.0)
	_surge = maxf(_surge - delta * 0.15, 0.0)
	# Breath.
	var rate := tire_rate(gait)
	if gait == 0 and petting:
		rate = -num("pet", 0.25)
	elif gait == 1 and petting:
		rate -= num("pet", 0.25) * 0.4
	stamina = clampf(stamina - rate * delta, 0.0, 1.0)
	if stamina <= 0.0 and not spent:
		spent = true
		gait = 0
		pop(Vector2(side * 0.6, side * 0.45), tr("Out of breath"), RED)
		sfx("miss")
	if spent and stamina >= num("back", 0.35):
		spent = false
	# The gap.
	gap = clampf(gap + (speed_of(gait) - chase_speed()) * num("pace", 0.25) * delta, 0.0, 1.0)
	_stride += speed_of(gait) * delta * 6.0
	if gap <= 0.0:
		catches += 1
		gap = 0.3
		pop(Vector2(side * 0.3, side * 0.5), tr("Caught up!"), RED)
		sfx("miss")
		judge(0.0)
		return -num("caught", 0.2)
	cue = gait_name(gait) + ("  ♥" if petting else "")
	if gap >= num("safe", 0.45):
		judge(1.0, delta)
		return num("fill", 0.05) * delta
	if gap < 0.2:
		judge(0.0, delta)
		return -num("drain", 0.03) * delta
	return 0.0


func gait_name(g: int) -> String:
	match g:
		0:
			return tr("Walk")
		1:
			return tr("Trot")
		2:
			return tr("Canter")
	return tr("Gallop")


func has_autoplay() -> bool:
	return true


## A rider who knows his Egua: canters while there's breath, gallops when
## the threat is close, eases to a walk and pets it once the gap is safe.
func autoplay(delta: float) -> Dictionary:
	var want := 2
	if gap < 0.3 and stamina > 0.25:
		want = 3
	elif gap > 0.7 or stamina < 0.3:
		want = 0 if gap > 0.4 else 1
	if spent:
		want = 0
	var at := Vector2(side * 0.5, side * 0.6)
	_bot_wait = maxf(_bot_wait - delta, 0.0)
	if want != gait and _bot_wait > 0.0:
		return {"fingers": {}}   # one change of gait, then a look at how it goes (#1064)
	if want != gait:
		_bot_wait = 0.5
	if want > gait:
		return {"touches": [[0, at, true], [0, at + Vector2(0, -20), false]]}
	if want < gait:
		return {"touches": [[0, at, true], [0, at + Vector2(0, 20), false]]}
	if gait <= 1 and stamina < 0.9:
		return {"fingers": {0: at}}   # a hand on its neck
	return {"fingers": {}}


func targets() -> Array:
	return []


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var calm := AccessSettings.calm
	var ground := side * 0.72
	# The road, its marks running past.
	canvas.draw_line(Vector2(0, ground), Vector2(side, ground), Color("733e39"), 2.0)
	for i in 6:
		var x := fposmod(i * side / 6.0 - _stride * 8.0, side)
		canvas.draw_line(Vector2(x, ground + 6.0), Vector2(x + 6.0, ground + 6.0), Color("b86f50"), 1.0)
	# The threat behind, closer as the gap closes.
	var tx := lerpf(side * 0.52, 4.0, gap)
	canvas.draw_rect(Rect2(tx - 6.0, ground - 16.0, 12.0, 16.0), Color("3a4466"))
	canvas.draw_rect(Rect2(tx - 4.0, ground - 22.0, 8.0, 6.0), Color("3a4466"))
	# The Egua, Sinoi on its back; its legs move with the gait.
	var ex := side * 0.66
	var bob := 0.0 if calm else sin(_stride * 3.0) * (1.0 + gait * 0.5)
	var body := Rect2(ex - 14.0, ground - 20.0 + bob, 28.0, 11.0)
	canvas.draw_rect(body, Color("8f563b"))
	canvas.draw_rect(Rect2(ex + 10.0, ground - 27.0 + bob, 10.0, 9.0), Color("8f563b"))   # the hippo-like head
	canvas.draw_rect(Rect2(ex + 16.0, ground - 24.0 + bob, 6.0, 5.0), Color("c28569"))
	for k in 4:
		var lx := ex - 11.0 + k * 7.0
		var swing := 0.0 if calm else sin(_stride * 3.0 + k * PI / 2.0) * (1.0 + gait)
		canvas.draw_line(Vector2(lx, ground - 9.0 + bob), Vector2(lx + swing, ground), Color("5d3a2a"), 2.0)
	canvas.draw_rect(Rect2(ex - 4.0, ground - 31.0 + bob, 6.0, 11.0), Color("2ce8f5"))       # Sinoi
	canvas.draw_rect(Rect2(ex - 4.0, ground - 35.0 + bob, 6.0, 4.0), Color("e4a672"))
	if petting:
		text(canvas, Vector2(ex + 2.0, ground - 42.0 + bob), "♥", Color("f6757a"), 8)
	# The gap along the top: how far ahead.
	var bar := Rect2(6.0, 6.0, side - 12.0, 4.0)
	canvas.draw_rect(bar, Color("181425"))
	canvas.draw_rect(Rect2(bar.position.x + bar.size.x * num("safe", 0.45), bar.position.y, bar.size.x * (1.0 - num("safe", 0.45)), bar.size.y), Color(GREEN, 0.35))
	canvas.draw_rect(Rect2(bar.position.x, bar.position.y, bar.size.x * gap, bar.size.y), GOLD)
	# Breath under it.
	var breath := Rect2(6.0, 13.0, side - 12.0, 3.0)
	canvas.draw_rect(breath, Color("181425"))
	canvas.draw_rect(Rect2(breath.position, Vector2(breath.size.x * stamina, breath.size.y)), RED if spent else Color("63c74d"))
	# The gait ladder down the right side: the one in use lit.
	for g in 4:
		var r := Rect2(side - 10.0, side * 0.5 - g * 9.0, 6.0, 7.0)
		canvas.draw_rect(r, GOLD if g == gait else Color("3a4466"))
