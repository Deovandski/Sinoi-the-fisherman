extends FightMode
## Run the Line (issue #737; proposals doc F7, approved by Deovandski with
## no changes): pull up a line (or pots) set at a spot on an earlier trip.
## Pull it hand over hand, the left thumb then the right; every few pulls a
## hook surfaces with what's on it. Swipe a keeper up into the basket; flick a
## small fish or junk back down into the water.
##
## Each sorted hook moves the meter on; keeping junk or a small fish, or
## throwing a keeper back, drains it. Once the last hook is up, the line's in
## (the meter fills). Harder: more junk, and pulling the same side twice
## tangles the line (it drains). The trip hands it the hooks (`hooks`: each
## {"keep": bool, "art": Texture2D}); kept keepers are `kept` (their indices).
##
## Touch: tap the left and right halves of the box in turn (one thumb tapping
## both works too); swipe up or down on a hook. A controller (#592) pulls with
## L1 and R1 in turn and sorts with the stick up or down; the keyboard's Q and
## E (or the left and right arrows) and up and down do the same.

const BASKET := Color("c8a26a")

var hooks: Array = []          # {"keep": bool, "art": Texture2D or null}
var kept: Array = []           # indices of the hooks kept as keepers
var next := 0                  # the next hook to come up
var up := -1                   # the hook on the surface waiting to be sorted (-1: none)
var pulls := 0                 # pulls since the last hook
var last_side := 0             # -1 left, 1 right, 0 none yet
var done := false
var _press := {}               # index -> where it went down
var _flash := 0.0
var _flash_up := true
var _pad_x := 0.0
var _pad_y := 0.0
var _auto_t := 0.0
var _auto_side := -1


func max_fingers() -> int:
	return 1


func k() -> float:
	return side / 120.0


func _start() -> void:
	if hooks.is_empty():
		# No hooks handed in (a test, the CPU stress table): a line of its own.
		for i in int(num("hooks", 5.0)):
			hooks.append({"keep": rng.randf() >= num("junk", 0.3), "art": null})


## Pulls to bring the next hook up.
func pulls_per_hook() -> int:
	return int(num("pulls", 3.0))


func touch(index: int, at: Vector2, pressed: bool) -> float:
	if pressed:
		_press[index] = at
		return 0.0
	if not _press.has(index):
		return 0.0
	var from: Vector2 = _press[index]
	_press.erase(index)
	var dy := at.y - from.y
	if up >= 0 and absf(dy) >= num("swipe", 10.0) * k():
		return _sort(dy < 0.0)
	if absf(dy) < num("swipe", 10.0) * k():
		return _pull(-1 if from.x < side / 2.0 else 1)
	return 0.0


## One pull with the `way` thumb (-1 left, 1 right).
func _pull(way: int) -> float:
	if done or up >= 0:
		return 0.0
	if way == last_side and num("tangle", 0.0) > 0.5:
		judge(0.0)
		pop(Vector2(side / 2.0, side * 0.3), tr("Tangle!"), RED)
		sfx("miss")
		last_side = 0
		pulls = 0
		return -num("tangle_drain", 0.05)
	if way == last_side:
		return 0.0   # the same thumb again: no pull (easy: no harm done)
	last_side = way
	pulls += 1
	sfx("tick")
	if pulls >= pulls_per_hook():
		pulls = 0
		if next < hooks.size():
			up = next
			next += 1
	return 0.0


## Sorts the hook on the surface: `keep` up into the basket, else back.
func _sort(keep: bool) -> float:
	var h: Dictionary = hooks[up]
	var right := keep == bool(h.keep)
	var out := 0.0
	if right:
		judge(1.0)
		if keep:
			kept.append(up)
			pop(Vector2(side / 2.0, side * 0.2), tr("Kept!"), GREEN)
		else:
			pop(Vector2(side / 2.0, side * 0.7), tr("Back it goes"), GREEN)
		sfx("hit")
		out += num("fill", 0.75) / maxf(hooks.size(), 1.0)
	else:
		judge(0.0)
		pop(Vector2(side / 2.0, side * 0.5), tr("Wrong!"), RED)
		sfx("miss")
		out -= num("wrong", 0.08)
	_flash = 0.3
	_flash_up = keep
	up = -1
	if next >= hooks.size():
		done = true
		out += 1.0   # the last hook's in: the line's in
	return out


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var h: Dictionary = hands[0]
	var way: Vector2 = h.goal - h.start
	if absf(way.y) > side * 0.1:   # sorting: up keeps it, down throws it back
		return {"stick": Vector2(0.0, signf(way.y)) if h.down else Vector2.ZERO, "lit": []}
	return {"stick": Vector2.ZERO, "lit": [JOY_BUTTON_LEFT_SHOULDER if h.at.x < side / 2.0 else JOY_BUTTON_RIGHT_SHOULDER] if h.down else []}


## A controller (#592): L1 and R1 pull in turn, the stick sorts.
func pad_buttons() -> Array:
	return [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]


func pad_button(button: int, pressed: bool) -> void:
	if not pressed:
		return
	_pad_out += _pull(-1 if button == JOY_BUTTON_LEFT_SHOULDER else 1)


var _pad_out := 0.0


func pad_axis(stick: Vector2) -> void:
	# The arrows (or the stick) pushed past half way, once per push.
	if absf(stick.x) > 0.6 and absf(_pad_x) <= 0.6:
		_pad_out += _pull(-1 if stick.x < 0.0 else 1)
	if up >= 0 and absf(stick.y) > 0.6 and absf(_pad_y) <= 0.6:
		_pad_out += _sort(stick.y < 0.0)
	_pad_x = stick.x
	_pad_y = stick.y


## A keeper is GREEN: the colour that counts (#610).
func contrast_match() -> Color:
	return GREEN


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := _pad_out
	_pad_out = 0.0
	_flash = maxf(_flash - delta, 0.0)
	if up >= 0:
		cue = tr("Keeper up, the rest back down")
	elif done:
		cue = ""
	else:
		cue = tr("Pull: left, right, left…")
	return out


func has_autoplay() -> bool:
	return true


## Pull left and right in turn; sort each hook right after a look.
func autoplay(delta: float) -> Dictionary:
	_auto_t += delta
	if up >= 0:
		if _auto_t < 0.3:
			return {}
		_auto_t = 0.0
		var at := Vector2(side / 2.0, side * 0.5)
		var to := at + Vector2(0.0, -side * 0.25 if bool(hooks[up].keep) else side * 0.25)
		return {"touches": [[0, at, true], [0, to, false]]}
	if _auto_t < num("pace", 0.25):
		return {}
	_auto_t = 0.0
	var spot := Vector2(side * (0.25 if _auto_side < 0 else 0.75), side * 0.8)
	_auto_side = -_auto_side
	return {"touches": [[0, spot, true], [0, spot, false]]}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var kk := k()
	var water_y := side * 0.45
	# The basket up top, the water below, the line coming up the middle.
	canvas.draw_rect(Rect2(side * 0.35, 4.0 * kk, side * 0.3, 10.0 * kk), Color(BASKET, 0.8))
	for i in 4:
		canvas.draw_line(Vector2(side * 0.35 + i * side * 0.1, 4.0 * kk), Vector2(side * 0.35 + i * side * 0.1, 14.0 * kk), Color("5b3a29"), 1.0)
	canvas.draw_line(Vector2(0, water_y), Vector2(side, water_y), Color(1, 1, 1, 0.4), 1.0)
	# What's in the basket: a gold dot for each keeper kept.
	for j in kept.size():
		var dot := Vector2(side * 0.35 + (j % 6 + 0.5) * side * 0.05, 7.0 * kk + floorf(j / 6.0) * 4.0 * kk)
		canvas.draw_circle(dot, 1.5 * kk, GOLD)
	var sway := sin(time * 2.0) * 2.0 * kk
	canvas.draw_line(Vector2(side / 2.0 + sway, side), Vector2(side / 2.0, water_y - 4.0 * kk), WHITE, 1.0)
	# The thumbs' halves, the one to pull next lit.
	var want := 1 if last_side < 0 else (-1 if last_side > 0 else 0)
	for way in [-1, 1]:
		var rect := Rect2(0.0 if way < 0 else side / 2.0, side * 0.75, side / 2.0, side * 0.25)
		var lit: bool = up < 0 and not done and (want == 0 or want == way)
		canvas.draw_rect(rect.grow(-2.0), Color(GOLD, 0.25 if lit else 0.08))
		if on_buttons:
			var g := button_glyph(JOY_BUTTON_LEFT_SHOULDER if way < 0 else JOY_BUTTON_RIGHT_SHOULDER)
			if g != null:
				canvas.draw_texture(g, (rect.get_center() - g.get_size() / 2.0).round())
	# How many hooks are left, as dots under the water.
	for i in hooks.size():
		var at := Vector2(side / 2.0 + 6.0 * kk, water_y + 6.0 * kk + i * 5.0 * kk)
		if i >= next:
			canvas.draw_circle(at, 1.5 * kk, Color(WHITE, 0.4))
	# The hook on the surface: a keeper, a small fish or junk.
	if up >= 0:
		var h: Dictionary = hooks[up]
		var at := Vector2(side / 2.0, water_y - 8.0 * kk)
		var art: Texture2D = h.get("art")
		if art != null:
			var s := art.get_size()
			canvas.draw_texture_rect(art, Rect2((at - s / 2.0).round(), s), false)
		else:
			canvas.draw_circle(at, 5.0 * kk, GOLD if bool(h.keep) else Color("8a8a8a"))
		ring(canvas, at, 10.0 * kk, Color(WHITE, 0.5), 1.0)
		# Up into the basket, or back down: arrows.
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -16) * kk, at + Vector2(-3, -12) * kk, at + Vector2(3, -12) * kk]), GREEN)
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, 16) * kk, at + Vector2(-3, 12) * kk, at + Vector2(3, 12) * kk]), RED)
	if _flash > 0.0:
		var y := 9.0 * kk if _flash_up else water_y + 8.0 * kk
		ring(canvas, Vector2(side / 2.0, y), (1.0 - _flash / 0.3) * 12.0 * kk, Color(WHITE, _flash / 0.3), 1.0)
