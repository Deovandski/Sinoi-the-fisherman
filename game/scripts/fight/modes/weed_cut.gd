extends FightMode
## Weed Cut (issue #168, Cut the Rope style; chapter 11): the fish hangs in
## weed strands tied to snags along the top. Swipe across a strand to cut
## it: the fish swings on the others. Cut the last one at the right moment
## so it falls into the net at the bottom. In the net fills the meter;
## anywhere else drains it. Take too long and the weed drags it away.
##
## A controller has a face button on each strand (white paper chapter 16, step
## 7): X on the left one, B on the right one and Y on the one between, drawn on
## the strand, and pressing it cuts that strand at once.

const FISH_R := 5.0
const NET_W := 32.5   # 25% bigger after Deo's playtest (#180)
const NET_H := 12.5

var fish := Vector2(60, 50)
var _prev := Vector2(60, 50)
var strands: Array = []   # {anchor, length, cut}
var net_x := 60.0
var falling := false
var _wait := 0.0
var _finger := Vector2.INF
var _bot: Array = []
var _bot_plan := -1


func _start() -> void:
	_new_puzzle()


func _new_puzzle() -> void:
	strands.clear()
	var count := int(num("strands", 2.0))
	fish = Vector2(rng.randf_range(side * 0.3, side * 0.7), side * rng.randf_range(0.3, 0.45))
	_prev = fish
	for k in count:
		var anchor := Vector2(side * (k + 0.5) / count + rng.randf_range(-12, 12), rng.randf_range(4.0, 14.0))
		strands.append({"anchor": anchor, "length": anchor.distance_to(fish), "cut": false})
	_name_strands()
	net_x = rng.randf_range(side * 0.15, side * 0.85)
	falling = false
	_wait = 0.0
	_bot_plan = -1


func net_rect() -> Rect2:
	return Rect2(net_x - NET_W / 2.0, side - NET_H, NET_W, NET_H)


## One physics step (Verlet with the strands as ropes). Used by the bot too.
static func physics(p: Vector2, prev: Vector2, ropes: Array, g: float, dt: float) -> Array:
	var v := (p - prev) * 0.995
	var next := p + v + Vector2(0, g) * dt * dt
	for k in 3:
		for r in ropes:
			if r.cut:
				continue
			var d: Vector2 = next - r.anchor
			if d.length() > r.length:
				next = r.anchor + d.normalized() * r.length
	return [next, p]


func _step(delta: float, fingers: Dictionary) -> float:
	var out := 0.0
	var moved: Array = physics(fish, _prev, strands, num("gravity", 260.0), delta)
	fish = moved[0]
	_prev = moved[1]
	# A finger moving across a strand cuts it.
	if not fingers.is_empty():   # whichever finger it is: a controller's isn't number 0
		var f: Vector2 = fingers.values()[0]
		if _finger != Vector2.INF and _finger.distance_to(f) > 1.0:
			for r in strands:
				if not r.cut and Geometry2D.segment_intersects_segment(_finger, f, r.anchor, fish) != null:
					_snip(r)
		_finger = f
	else:
		_finger = Vector2.INF
	if not falling and strands.all(func(r): return r.cut):
		falling = true
	if falling and fish.y > side - NET_H * 0.6:
		if net_rect().grow(2.0).has_point(Vector2(fish.x, side - NET_H / 2.0)):
			out += num("fill", 0.15)
			judge(1.0)
			pop(Vector2(net_x, side - 18.0), tr("In the net!"), GREEN)
			sfx("hit")
		else:
			out -= num("drain", 0.1)
			judge(0.0)
			pop(Vector2(clampf(fish.x, 20, side - 20), side - 18.0), tr("Missed the net"), RED)
			sfx("miss")
		_new_puzzle()
		return out
	if fish.x < -10.0 or fish.x > side + 10.0:
		_new_puzzle()
		judge(0.0)
		return -num("drain", 0.1)
	_wait += delta
	if _wait > num("patience", 8.0):
		judge(0.0)
		pop(fish, tr("The weed dragged it off"), RED)
		sfx("miss")
		_new_puzzle()
		return -num("drain", 0.1) * 0.5
	return out


func has_autoplay() -> bool:
	return true


## Tries each order: cut all but one strand now, then wait until a cut of
## the last would drop the fish into the net (simulated), and cut it.
func autoplay(_delta: float) -> Dictionary:
	if not _bot.is_empty():
		var s: Array = _bot.pop_front()
		return {"touches": [s]} if s.size() == 3 else {"fingers": {0: s[0]}}
	if falling:
		return {}
	var left: Array = []
	for i in strands.size():
		if not strands[i].cut:
			left.append(i)
	if left.size() > 1:
		if _bot_plan < 0:
			_bot_plan = _best_strand(left)
		for i in left:
			if i != _bot_plan:
				_cut(i)
				return {}
		return {}
	if left.size() == 1 and _lands_in_net():
		_cut(left[0])
	return {}


## The strand to keep: the one whose swing passes a moment where letting
## go drops the fish into the net (simulated for a few seconds).
func _best_strand(left: Array) -> int:
	for i in left:
		var only: Array = [strands[i]]
		var p := fish
		var prev := _prev
		for k in 200:
			var m: Array = physics(p, prev, only, num("gravity", 260.0), 1.0 / 60.0)
			p = m[0]
			prev = m[1]
			if k % 4 == 0 and _lands_in_net(p, prev, only):
				return i
	return left[0]


## Whether the fish, let go now (from `p`, moving from `prev`), would fall
## into the net.
func _lands_in_net(p := fish, prev := _prev, ropes: Array = strands) -> bool:
	var dt := 1.0 / 60.0
	# The cut takes a few frames of swiping, and the fish keeps swinging.
	for k in 3:
		var m: Array = physics(p, prev, ropes, num("gravity", 260.0), dt)
		p = m[0]
		prev = m[1]
	for k in 240:
		var m: Array = physics(p, prev, [], num("gravity", 260.0), dt)
		p = m[0]
		prev = m[1]
		if p.y > side - NET_H * 0.6:
			return absf(p.x - net_x) < NET_W / 2.0 - 3.0
	return false


func _snip(r: Dictionary) -> void:
	r.cut = true
	sfx("tick")


# --- A controller (chapter 16, step 7) -------------------------------------------------------

## The buttons from left to right, by how many strands there are.
const FACES := {
	1: [JOY_BUTTON_A],
	2: [JOY_BUTTON_X, JOY_BUTTON_B],
	3: [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B],
	4: [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B],
}


## Gives each strand its button, by where its snag is along the top.
func _name_strands() -> void:
	var order := strands.duplicate()
	order.sort_custom(func(a, b): return a.anchor.x < b.anchor.x)
	var faces: Array = FACES[clampi(order.size(), 1, 4)]
	for k in order.size():
		order[k]["button"] = faces[mini(k, faces.size() - 1)]


func pad_buttons() -> Array:
	return FACES[clampi(strands.size(), 1, 4)]


func pad_button(button: int, pressed: bool) -> void:
	if not pressed:
		return
	for r in strands:
		if not r.cut and int(r.button) == button:
			_snip(r)
			return


## What the lesson's drawn controller does: the button of the strand being cut.
func pad_lesson(hands: Array) -> Dictionary:
	var out := {"stick": Vector2.ZERO, "dpad": Vector2.ZERO, "lit": []}
	for h in hands:
		if not bool(h.get("down", false)):
			continue
		var near: Dictionary = {}
		for r in strands:
			var d := _off(r, h.at)
			if near.is_empty() or d < _off(near, h.at):
				near = r
		if not near.is_empty():
			out.lit = [int(near.button)]
	return out


## How far `at` is from strand `r`.
func _off(r: Dictionary, at: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(at, r.anchor, fish).distance_to(at)


## A short swipe across strand `i`, halfway along it.
func _cut(i: int) -> void:
	var r: Dictionary = strands[i]
	var mid: Vector2 = (r.anchor as Vector2).lerp(fish, 0.5)
	var across: Vector2 = (fish - r.anchor).orthogonal().normalized() * 8.0
	_bot = [[0, mid - across, true], [mid], [mid + across], [0, mid + across, false]]


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The net.
	var n := net_rect()
	canvas.draw_rect(n, Color(WHITE, 0.15))
	for x in range(int(n.position.x), int(n.end.x), 4):
		canvas.draw_line(Vector2(x, n.position.y), Vector2(x + 4, n.end.y), Color(WHITE, 0.35), 1.0)
	canvas.draw_line(n.position, Vector2(n.end.x, n.position.y), WHITE, 1.0)
	# The strands and their snags.
	for r in strands:
		canvas.draw_circle(r.anchor, 2.5, Color("8f563b"))
		if not r.cut:
			canvas.draw_line(r.anchor, fish, Color("3e8948"), 2.0)
	# The fish.
	canvas.draw_circle(fish, FISH_R, Color("c0cbdc"))
	canvas.draw_colored_polygon(PackedVector2Array([fish + Vector2(-FISH_R, 0), fish + Vector2(-FISH_R - 4, -3), fish + Vector2(-FISH_R - 4, 3)]), Color("8b9bb4"))
	# Its button, on each strand still holding.
	if on_buttons:
		for r in strands:
			var glyph := button_glyph(int(r.button))
			if not r.cut and glyph != null:
				canvas.draw_texture(glyph, ((r.anchor as Vector2).lerp(fish, 0.4) - glyph.get_size() / 2.0).round())
	if not falling:
		progress_arc(canvas, fish, FISH_R + 3.0, 1.0 - _wait / num("patience", 8.0), FAINT, 1.0)
