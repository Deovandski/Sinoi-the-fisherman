extends FightMode
## Fake Lips (issue #735; proposals doc F2, approved by Deovandski with no
## changes): lips flicker in the water round the hook, and most of them are
## the Sanbi's decoys. Only the real one gives a bite: a quick snap, mouth
## shut and down. Tap it while it bites. Tapping a decoy drains the meter,
## and a bite let go by drains a little too. Then the real lip moves to
## another spot.
##
## World Lore, Fauna › Sanbi: Sanbi grow fake lips and tails as decoys, and
## the Dock Sanbi spits fake lips.
##
## Harder: more decoys, shorter bites, and decoys that twitch too. A decoy's
## twitch is a sideways shimmy with its mouth open, never the real one's snap
## shut and down: told apart by motion, not colour, so every look and High
## contrast read it (CLAUDE.md, Accessibility).
##
## One finger. On a controller each spot has a button, placed as the spots
## are round the hook, as in Crab Thieves (#600): Y the top, R1 upper right,
## B lower right, A the bottom, X lower left, L1 upper left.

const SLOTS := 6
const SLOT_BUTTONS := [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B, JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER]
const LIP := Color("c0cbdc")
const MOUTH := Color("181425")

var lips: Array = []        # {slot, real, phase, twitch (seconds left), fake (decoy twitch left)}
var _wait := 1.0            # until the real lip bites
var _bite_t := 0.0          # how long the real lip has been biting
var _pad_meter := 0.0       # what a controller's presses did since the last step


func max_fingers() -> int:
	return 1


func slot(i: int) -> Vector2:
	var a := -PI / 2.0 + i * TAU / SLOTS
	return center() + Vector2(cos(a) * side * 0.34, sin(a) * side * 0.32)


func _start() -> void:
	_deal()
	_wait = num("gap", 1.4) * rng.randf_range(0.8, 1.2)


## The real lip and the decoys, on spots picked afresh (after every bite).
func _deal() -> void:
	var count := clampi(roundi(num("decoys", 2.0)) + 1, 2, SLOTS)
	var spots := range(SLOTS)
	for i in range(spots.size() - 1, 0, -1):   # the mode's own rng: a fight replays the same way from its seed
		var j := rng.randi_range(0, i)
		var t: int = spots[i]
		spots[i] = spots[j]
		spots[j] = t
	lips.clear()
	for k in count:
		lips.append({"slot": spots[k], "real": k == 0, "phase": rng.randf() * TAU, "twitch": 0.0, "fake": 0.0})


func real() -> Dictionary:
	for l in lips:
		if l.real:
			return l
	return {}


func biting() -> bool:
	return float(real().get("twitch", 0.0)) > 0.0


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := _pad_meter
	_pad_meter = 0.0
	var r := real()
	if float(r.twitch) > 0.0:
		_bite_t += delta
		r.twitch = float(r.twitch) - delta
		if float(r.twitch) <= 0.0:
			# It bit and nobody struck: the bait's gone, the lips move.
			out -= num("drain", 0.08) * 0.75
			judge(0.0, 0.5)
			pop(slot(int(r.slot)) + Vector2(0, -12), tr("Too late!"), RED)
			sfx("miss")
			_next_bite()
	else:
		_wait -= delta
		if _wait <= 0.0:
			r.twitch = num("bite", 0.6)
			_bite_t = 0.0
			sfx("tick")
	# Decoys that twitch too (harder fish): a sideways shimmy, now and then.
	for l in lips:
		if l.real:
			continue
		if float(l.fake) > 0.0:
			l.fake = float(l.fake) - delta
		elif rng.randf() < num("fake_twitch", 0.0) * delta:
			l.fake = num("bite", 0.6)
	return out


func _next_bite() -> void:
	_deal()
	_wait = num("gap", 1.4) * rng.randf_range(0.8, 1.2)
	_bite_t = 0.0


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	var reach := num("reach", 12.0)
	for l in lips:
		if at.distance_to(slot(int(l.slot))) > reach:
			continue
		if l.real and biting():
			judge(1.0)
			pop(slot(int(l.slot)) + Vector2(0, -12), tr("Hooked!"), GREEN)
			sfx("hit")
			_next_bite()
			return num("fill", 0.12)
		if l.real:
			# The real one, but it isn't biting yet: too soon.
			judge(0.0, 0.5)
			pop(slot(int(l.slot)) + Vector2(0, -12), tr("Too soon!"), GOLD)
			sfx("miss")
			return -num("drain", 0.08) * 0.5
		judge(0.0)
		pop(slot(int(l.slot)) + Vector2(0, -12), tr("A decoy!"), RED)
		sfx("miss")
		return -num("drain", 0.08)
	return 0.0


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var spots := range(SLOT_BUTTONS.size()).map(func(i): return slot(i))
	return {"lit": nearest_button(hands[0].at, spots, SLOT_BUTTONS) if hands[0].down else []}


## A controller (#600 style): a button per spot taps that spot.
func pad_buttons() -> Array:
	return SLOT_BUTTONS


func pad_button(button: int, pressed: bool) -> void:
	var i := SLOT_BUTTONS.find(button)
	if pressed and i >= 0:
		_pad_meter += touch(0, slot(i), true)


func has_autoplay() -> bool:
	return true


## Strikes the real lip a moment into its bite (a person sees the snap first).
func autoplay(_delta: float) -> Dictionary:
	if biting() and _bite_t > 0.1:
		var at := slot(int(real().slot))
		return {"touches": [[0, at, true], [0, at, false]]}
	return {}


## The touch standard (#333): the real lip while it bites.
func targets() -> Array:
	if not biting():
		return []
	return [{"at": slot(int(real().slot)), "radius": num("reach", 12.0) - 2.0}]


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var c := center()
	var k := side / 120.0
	# The line and the hook in the middle, the bait on it.
	canvas.draw_line(Vector2(c.x, 0), c, Color(1, 1, 1, 0.5), 1.0)
	canvas.draw_arc(c + Vector2(-2, 3) * k, 2.5 * k, 0.0, PI, 8, LIP, 1.0)
	canvas.draw_circle(c + Vector2(0, 6) * k, 2.0 * k, GOLD)
	if on_buttons:
		for i in SLOTS:
			var g := button_glyph(SLOT_BUTTONS[i])
			var out_dir := (slot(i) - c).normalized()
			canvas.draw_texture(g, (slot(i) + out_dir * 14.0 - g.get_size() / 2.0).round(), Color(1, 1, 1, 0.8))
	for l in lips:
		_draw_lip(canvas, l, k)


## A pair of lips: two arcs and the mouth between, bobbing gently. The real
## one's bite snaps it shut and down; a decoy's twitch shimmies it sideways.
func _draw_lip(canvas: CanvasItem, l: Dictionary, k: float) -> void:
	var at := slot(int(l.slot))
	var bob := sin(time * 2.2 + float(l.phase)) * 1.0
	var open := 2.0 + sin(time * 3.0 + float(l.phase)) * 0.6
	at.y += bob
	if l.real and float(l.twitch) > 0.0:
		var snap := clampf(_bite_t / 0.08, 0.0, 1.0)
		at.y += 3.0 * k * snap
		open = lerpf(open, 0.3, snap)
	elif float(l.fake) > 0.0:
		at.x += sin(time * 40.0) * 2.5 * k
	var w := 7.0 * k
	canvas.draw_rect(Rect2(at + Vector2(-w * 0.7, -open * 0.5), Vector2(w * 1.4, open)), MOUTH)
	canvas.draw_arc(at + Vector2(0, -open * 0.5 + 3.0 * k), w, PI + 0.5, TAU - 0.5, 10, LIP, 2.5 * k)
	canvas.draw_arc(at + Vector2(0, open * 0.5 - 3.0 * k), w, 0.5, PI - 0.5, 10, LIP, 2.5 * k)
