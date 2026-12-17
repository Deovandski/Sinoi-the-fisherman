extends FightMode
## Wood Hammering (issue #744; Deovandski approved it on 2026-12-13): the
## World Lore's tavern game (Sports, Games and Passtime.md, its Isekai
## history Hammerschlagen). Everyone has a nail in one stump; in turns, each
## takes one swing, and the first to sink his nail wins.
##
## Sinoi's swing: hold to raise the hammer (higher, harder) while his nail's
## head sways; let go when the head lines up under the gold mark. A clean hit
## drives the nail in (the meter fills by how far); a glancing one bends it,
## and a bent nail sways wider until a clean hit straightens it. Then the
## rivals swing. A rival who sinks his nail first wins (the meter empties).
## Harder: a faster sway, harder wood (less for each hit) and better rivals.
##
## A Timing game: hold and let go anywhere on touch; A on a controller and
## Space on the keyboard, at its fixed spot (#594). The window is under
## Generous timing (access.json).

enum Turn { SINOI, RIVALS, DONE }

const RIVAL_GAP := 0.55   # seconds between the rivals' swings

var turn := Turn.SINOI
var depth := 0.0             # Sinoi's nail, 0 to 1 (sunk)
var bent := 0                # glancing hits not yet straightened
var rivals: Array = []       # each {depth, bent}
var power := 0.0             # how high the hammer is (0 to 1)
var holding := false
var _rival_next := 0.0
var _rival_index := 0
var _swing := 0.0            # the hammer coming down, for the picture


func _start() -> void:
	for i in int(roundf(num("rivals", 2.0))):
		rivals.append({"depth": 0.0, "bent": 0})


## Where the nail's head is now, left or right of the mark (-1 to 1): one
## sway there and back takes "sway" seconds.
func sway() -> float:
	return sin(time * TAU / num("sway", 1.6)) * (1.0 + bent * 0.3)


## How close to the mark the head must be for a clean hit.
func window() -> float:
	return num("window", 0.35)


func contrast_match() -> Color:
	return GOLD


func fixed_spot() -> Vector2:
	return center()


func touch(_index: int, _at: Vector2, pressed: bool) -> float:
	if turn != Turn.SINOI:
		holding = false
		return 0.0
	if pressed:
		holding = true
		return 0.0
	if holding:
		holding = false
		return _hit()
	return 0.0


## Sinoi lets go: how far his nail goes in.
func _hit() -> float:
	_swing = 0.25
	var got := 0.0
	if power < 0.15:
		power = 0.0
		return 0.0   # a tap, not a swing
	if absf(sway()) <= window():
		var sink := num("sink", 0.2) * power
		if bent > 0:
			bent -= 1   # straightened, and only half in
			sink *= 0.5
			pop(center() + Vector2(0, -20), tr("Straight!"), GREEN)
		else:
			pop(center() + Vector2(0, -20), tr("Clean!"), GREEN)
		got = minf(sink, 1.0 - depth)
		depth += got
		judge(1.0)
		sfx("hit")
	else:
		bent = mini(bent + 1, 2)
		judge(0.0)
		pop(center() + Vector2(0, -20), tr("Bent!"), RED)
		sfx("miss")
	power = 0.0
	if depth >= 1.0:
		turn = Turn.DONE
		pop(center(), tr("Sunk it!"), GOLD)
		return got + 1.0   # first in: the meter fills
	turn = Turn.RIVALS
	_rival_index = 0
	_rival_next = time + RIVAL_GAP
	return got


func _step(delta: float, fingers: Dictionary) -> float:
	_swing = maxf(_swing - delta, 0.0)
	if turn == Turn.SINOI:
		if holding and fingers.is_empty():
			return touch(0, Vector2.ZERO, false)   # the finger went without a release
		if holding:
			power = minf(power + delta / num("raise", 0.8), 1.0)
		cue = tr("Your swing!")
		return 0.0
	if turn == Turn.RIVALS:
		cue = tr("Their turn...")
		if time < _rival_next:
			return 0.0
		if _rival_index >= rivals.size():
			turn = Turn.SINOI
			return 0.0
		var r: Dictionary = rivals[_rival_index]
		if rng.randf() < num("rival_skill", 0.6):
			var sink := num("sink", 0.2) * rng.randf_range(0.6, 1.0)
			if int(r.bent) > 0:
				r.bent = int(r.bent) - 1
				sink *= 0.5
			r.depth = minf(float(r.depth) + sink, 1.0)
		else:
			r.bent = mini(int(r.bent) + 1, 2)
		sfx("tick")
		_rival_index += 1
		_rival_next = time + RIVAL_GAP
		if float(r.depth) >= 1.0:
			turn = Turn.DONE
			pop(_rival_spot(_rival_index - 1), tr("They won!"), RED)
			return -1.0   # a rival sank his first: the meter empties
	return 0.0


func has_autoplay() -> bool:
	return true


## Hold to full power, then let go as the head lines up.
func autoplay(_delta: float) -> Dictionary:
	if turn != Turn.SINOI:
		return {"touches": [[0, fixed_spot(), false]]} if holding else {}
	if not holding:
		return {"touches": [[0, fixed_spot(), true]]}
	if power >= 0.95 and absf(sway()) <= window() * 0.6:
		return {"touches": [[0, fixed_spot(), false]]}
	return {"fingers": {0: fixed_spot()}}


## Where a rival's stump is.
func _rival_spot(i: int) -> Vector2:
	var n := maxi(rivals.size(), 1)
	return Vector2(side * (i + 1) / (n + 1.0), side * 0.2)


func _draw_stump(canvas: CanvasItem, at: Vector2, w: float, nail_depth: float, nail_bent: int, head_x: float) -> void:
	canvas.draw_rect(Rect2(at.x - w / 2.0, at.y, w, w * 0.5), Color("8f563b"))
	canvas.draw_rect(Rect2(at.x - w / 2.0, at.y, w, 2), Color("c28569"))   # the cut top
	canvas.draw_rect(Rect2(at.x - w / 2.0, at.y, w, w * 0.5), Color("181425"), false, 1.0)
	var tall := w * 0.45 * (1.0 - nail_depth)
	var top := Vector2(at.x + head_x, at.y - tall)
	var mid := Vector2(at.x + head_x * 0.5 + nail_bent * 1.5, at.y - tall * 0.5)
	canvas.draw_line(Vector2(at.x, at.y), mid, Color("c0cbdc"), 1.0)
	canvas.draw_line(mid, top, Color("c0cbdc"), 1.0)
	canvas.draw_rect(Rect2(top + Vector2(-w * 0.08, -1), Vector2(w * 0.16, 2)), Color("8b9bb4"))


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var k := side / 120.0
	# The rivals' stumps up top, smaller, and how far each nail is in.
	for i in rivals.size():
		var r: Dictionary = rivals[i]
		var at := _rival_spot(i)
		_draw_stump(canvas, at, 18.0 * k, float(r.depth), int(r.bent), 0.0)
		canvas.draw_rect(Rect2(at + Vector2(-9, 11) * k, Vector2(18 * k * float(r.depth), 2)), RED)
	# Sinoi's stump, his nail swaying, and the gold mark it must line up under.
	var at := Vector2(side / 2.0, side * 0.62)
	var w := 44.0 * k
	var head := sway() * w * 0.35
	canvas.draw_line(Vector2(at.x, at.y - w * 0.62), Vector2(at.x, at.y - w * 0.52), GOLD, 2.0)
	var span := window() * w * 0.35
	canvas.draw_line(Vector2(at.x - span, at.y - w * 0.56), Vector2(at.x + span, at.y - w * 0.56), Color(GOLD, 0.5), 1.0)
	_draw_stump(canvas, at, w, depth, bent, head)
	canvas.draw_rect(Rect2(Vector2(at.x - w / 2.0, at.y + w * 0.55), Vector2(w * depth, 3)), GREEN)
	# The hammer: up as it's raised, down for a moment after a swing.
	var lift := 0.0 if _swing > 0.0 else power
	var hammer := Vector2(at.x + 10.0 * k, at.y - w * 0.5 - 6.0 - lift * 22.0 * k)
	canvas.draw_line(hammer, hammer + Vector2(14, 6) * k, Color("8f563b"), 2.0)
	canvas.draw_rect(Rect2(hammer + Vector2(-4, -3) * k, Vector2(8, 6) * k), Color("5a6988"))
	if turn == Turn.SINOI and holding:
		progress_arc(canvas, hammer, 9.0 * k, power, GOLD, 1.0)
	draw_hero(canvas, at + Vector2(w * 0.7, -4))
