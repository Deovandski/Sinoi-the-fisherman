class_name LessonHands
extends RefCounted
## Who plays a lesson (issue #1064, white paper chapter 14): the hands
## Lesson.hands() gives, drawn for what the player has in hand. Touch: a
## finger. The mouse: a pointer, and a small mouse whose button lights. A
## controller: its sticks leaning and its buttons lit, as bound and in the
## player's style, the way the game is really played on it. The keyboard: the
## same with keycaps. Shared by the intro card and How to play (ModePreview),
## the Demo and the banner between sections (FightStage).
##
##   var hands := LessonHands.set_out(mode, lesson.hands(), LessonHands.device())
##   LessonHands.draw(canvas, mode, hands, LessonHands.device(), strip, gap, time)

## The room under the picture: the game's arrows, a mouse, a controller.
const STRIP := 24.0
## More of it where a finger presses the game's own buttons there: the hand
## hangs below them.
const HANGS := 11.0
const CPU := Color("9b5de5")      # played for you: the mouse helper's purple (#520)
const GOLD := Color("ffd166")
const PLATE := Color("181425")
const RIM := Color("5a6988")
## How long a press's ring spreads (seconds).
const RING := 0.4


static func _pad() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("PadInput")


## What the player has in hand: "touch", "mouse", "pad" or "keys".
static func device() -> String:
	var pad := _pad()
	return str(pad.kind) if pad != null else "touch"


static func on_buttons(dev: String) -> bool:
	return dev in ["pad", "keys"]


## The hands as this player will use them: the second finger marked "helper"
## where the CPU plays it (a mouse, One-hand play), one hand for a mouse with
## no helper, a still finger with Hold to play ("assist" is where the game
## moves it).
static func set_out(mode: FightMode, hands: Array, dev: String) -> Array:
	var out := hands.map(func(h): return (h as Dictionary).duplicate())
	if out.is_empty():
		return out
	var one_hand := dev == "touch" and AccessSettings.one_hand
	if out.size() > 1 and (dev == "mouse" or one_hand):
		if mode.max_fingers() > 1 and not PadPlay.no_helper(mode.id):
			out[1].helper = true
		elif mode.strip_part() > 0.0:
			pass   # the mouse's wheel is its other hand
		elif mode.has_method("auto_hold"):
			out.resize(1)   # its Hold presses itself, or is the mouse's button
		elif dev == "mouse":
			# One pointer: the hand that pressed last.
			var pick := 1 if out[1].down and (not out[0].down or float(out[1].age) < float(out[0].age)) else 0
			out = [out[pick]]
	var pad := _pad()
	if pad != null and pad.hold_to_play and HoldToPlay.kind_for(mode.id) != "":
		for h in out:
			h["assist"] = h.at
			h.at = h.start
			h.tilt = Vector2.ZERO
	return out


## Draws the hands. `canvas` is moved so the picture's corner is (0, 0) and
## mode.side is its size; `strip` is the room under it, `gap` how far under
## the spot it plays a finger sits (a follow game on touch).
static func draw(canvas: CanvasItem, mode: FightMode, hands: Array, dev: String, strip: Rect2, gap: float, t: float) -> void:
	if on_buttons(dev):
		draw_controls(canvas, strip, controls(mode, hands))
		_spots(canvas, mode, hands)
		return
	var band := strip.size.y
	var in_band := draw_band(canvas, mode, hands, band)
	if dev == "mouse":
		_draw_mouse(canvas, mode, hands, strip, in_band)
		return
	if mode.uses_motion():
		_phone(canvas, Vector2(strip.position.x + 14.0, strip.get_center().y + 1.0), t)
	for i in range(hands.size() - 1, -1, -1):
		var h: Dictionary = hands[i]
		var at := place(mode, h.at, band)
		_press_marks(canvas, mode, h, at, band)
		if h.helper:
			_played_for_you(canvas, at)
			continue
		var lift := 0.0 if h.down else (3.0 if h.at.y > mode.side else (9.0 if h.lifted else 6.0))
		if gap > 0.0 and not mode.on_strip(h.at):
			var color := TouchHelper.GREEN if FightCatalog.kind(mode.id) == "follow" else TouchHelper.WHITE
			if h.down:
				canvas.draw_line(at + Vector2(0.0, 5.0), at + Vector2(0.0, gap), Color(color, 0.9), 3.0)
				FightMode.ring(canvas, at, 4.0, color, 2.0)
			TouchHelper.finger(canvas, at + Vector2(0.0, gap + lift), false, 1.0 if h.down else 0.75, AccessSettings.left_handed)
		else:
			TouchHelper.finger(canvas, at + Vector2(0.0, lift), h.down, 1.0 if h.down else 0.75, AccessSettings.left_handed)


## Where `at` is on the lesson: in the picture as it is; in the band under a
## full-size box, on the same button of the smaller band drawn here.
static func place(mode: FightMode, at: Vector2, band: float) -> Vector2:
	if at.y <= mode.side or mode.on_strip(at):
		return at
	var full := FightCatalog.box_gap()
	if mode.dpad():
		var dir := mode.dpad_at(at, full)
		return (mode.dpad_rects(band)[dir] as Rect2).get_center() if dir != Vector2.ZERO else Vector2(at.x, mode.side + band / 2.0)
	var big := mode.band_buttons(full)
	var small := mode.band_buttons(band)
	for key in big:
		if (big[key] as Rect2).grow(2.0).has_point(at) and small.has(key):
			return (small[key] as Rect2).get_center()
	return Vector2(at.x, mode.side + band / 2.0)


## The game's own arrows or buttons, the pressed one lit for as long as the
## press is shown. True if it has any.
static func draw_band(canvas: CanvasItem, mode: FightMode, hands: Array, band: float) -> bool:
	var rects := {}
	if mode.dpad():
		mode.draw_dpad(canvas, band)
		rects = mode.dpad_rects(band)
	else:
		rects = mode.band_buttons(band)
		if not rects.is_empty():
			mode.draw_band_buttons(canvas, band)
	for h in hands:
		if h.down and h.at.y > mode.side:
			var at := place(mode, h.at, band)
			for key in rects:
				if (rects[key] as Rect2).has_point(at):
					canvas.draw_rect(rects[key], Color(GOLD, 0.35))
					canvas.draw_rect(rects[key], CPU if h.helper else GOLD, false, 2.0)
	return not rects.is_empty()


## A press's ring, a swipe's trail, the way up of a finger let go, and what
## Hold to play does for a still one.
static func _press_marks(canvas: CanvasItem, mode: FightMode, h: Dictionary, at: Vector2, band: float) -> void:
	var tint := CPU if h.helper else GOLD
	if h.down and float(h.age) >= 0.0 and float(h.age) < RING:
		var k := float(h.age) / RING
		FightMode.ring(canvas, at, 4.0 + 10.0 * k, Color(tint, 1.0 - k), 1.0)
	var from := place(mode, h.start, band)
	if h.down and FightCatalog.kind(mode.id) == "swipe" and from.distance_to(at) > 3.0:
		canvas.draw_line(from, at, Color(tint, 0.7), 3.0)
		TouchHelper.arrow_head(canvas, at + (at - from).normalized() * 9.0, at - from, tint, 4.0)
	if h.lifted:
		TouchHelper.arrow_head(canvas, at + Vector2(0.0, -8.0), Vector2.UP, tint, 4.5)
	if h.has("assist"):
		FightMode.ring(canvas, h.assist, 5.0, CPU, 2.0)


static func _played_for_you(canvas: CanvasItem, at: Vector2) -> void:
	FightMode.ring(canvas, at, 7.0, CPU, 2.0)
	FightMode.text(canvas, at, "CPU", TouchHelper.WHITE, 6)


# --- The mouse ----------------------------------------------------------------------

static func _draw_mouse(canvas: CanvasItem, mode: FightMode, hands: Array, strip: Rect2, in_band: bool) -> void:
	var left := false
	var right := false
	var spots := mode.mouse_spots()
	var turn := 0.0
	for h in hands:
		var at := place(mode, h.at, strip.size.y)
		if mode.on_strip(h.at):   # the wheel turns it
			turn = _reel_way(mode)
			continue
		if mode.hovers():
			_pointer(canvas, at, false)
			continue
		_press_marks(canvas, mode, h, at, strip.size.y)
		if h.helper:
			_played_for_you(canvas, at)
			continue
		if h.down and spots.has(MOUSE_BUTTON_RIGHT) and h.at.distance_to(spots[MOUSE_BUTTON_RIGHT]) < h.at.distance_to(spots[MOUSE_BUTTON_LEFT]):
			right = true
		elif h.down:
			left = true
		if mode.has_method("auto_hold"):
			left = bool(mode.get("holding"))   # Depth Lane follows the mouse; its button holds
			at.x = minf(at.x, mode.side * 0.8)
		_pointer(canvas, at, h.down)
	# Beside the arrows, between the two buttons, or in the middle.
	var x := strip.get_center().x
	if in_band and mode.dpad():
		x = strip.position.x + 8.0
	var at := Vector2(x, strip.get_center().y)
	var pad := _pad()
	var reel: Variant = mode.get("reel") if mode.strip_part() > 0.0 else null
	if reel != null and pad != null and pad.reel_on_keys():
		# W and S under the other hand, in place of the wheel.
		at.x = roundf(x + mode.side * 0.2)
		if pad.pointer_now() == "trackpad":
			trackpad(canvas, at)
		else:
			mouse(canvas, at, left, right)
		var list := ButtonGlyph.reel(reel.ask).map(func(t): return {"kind": "button", "button": -1, "tex": t, "lit": turn != 0.0})
		var wide := mode.side * 0.5
		draw_controls(canvas, Rect2(at.x - 12.0 - wide, strip.position.y, wide, strip.size.y), list)
		return
	mouse(canvas, at, left, right, 0.7 if in_band else 1.0, turn, mode.time)


## The way the strip's reel turns now: 1 in, -1 out, 0 still.
static func _reel_way(mode: FightMode) -> float:
	var reel: LineReel = mode.get("reel")
	return 0.0 if reel == null or absf(reel.speed) < reel.num("still") else signf(reel.speed)


## A small trackpad centred on `at`.
static func trackpad(canvas: CanvasItem, at: Vector2) -> void:
	var r := Rect2((at - Vector2(10.0, 7.0)).round(), Vector2(20.0, 14.0))
	canvas.draw_rect(r.grow(1.0), PLATE)
	canvas.draw_rect(r, Color("c0cbdc"))
	canvas.draw_rect(Rect2(r.position + Vector2(1.0, 1.0), Vector2(18.0, 9.0)), TouchHelper.WHITE)
	canvas.draw_rect(Rect2(r.position + Vector2(9.5, 10.0), Vector2(1.0, 4.0)), PLATE)


## A small mouse centred on `at`, its pressed buttons lit, and its wheel rolling
## when it's turned (`turn`: 1 down, -1 up, more for faster).
static func mouse(canvas: CanvasItem, at: Vector2, left: bool, right := false, scale := 1.0, turn := 0.0, t := 0.0) -> void:
	var size := (Vector2(14.0, 18.0) * scale).round()
	var r := Rect2((at - size / 2.0).round(), size)
	var half := floorf(size.x / 2.0)
	var top := floorf(size.y * 0.42)
	canvas.draw_rect(r.grow(1.0), PLATE)
	canvas.draw_rect(r, Color("c0cbdc"))
	canvas.draw_rect(Rect2(r.position, Vector2(half, top)), GOLD if left else TouchHelper.WHITE)
	canvas.draw_rect(Rect2(r.position + Vector2(half, 0.0), Vector2(size.x - half, top)), GOLD if right else TouchHelper.WHITE)
	canvas.draw_rect(Rect2(r.position + Vector2(0.0, top), Vector2(size.x, 1.0)), PLATE)
	canvas.draw_rect(Rect2(r.position + Vector2(half - 0.5, 0.0), Vector2(1.0, top)), PLATE)
	if turn != 0.0:
		var wheel := Rect2(r.position + Vector2(half - 2.0, 0.0), Vector2(5.0, top + 3.0))
		canvas.draw_rect(wheel, PLATE)
		for y in int(wheel.size.y) - 2:
			if posmod(y - int(t * 9.0 * turn), 3) > 0:
				canvas.draw_rect(Rect2(wheel.position + Vector2(1.0, 1.0 + y), Vector2(3.0, 1.0)), GOLD)


static func _pointer(canvas: CanvasItem, at: Vector2, down: bool) -> void:
	var o := at.round() + (Vector2(0.0, 1.0) if down else Vector2.ZERO)
	var points := PackedVector2Array([o, o + Vector2(0, 13), o + Vector2(3, 10), o + Vector2(6, 16), o + Vector2(8, 15), o + Vector2(5.5, 9), o + Vector2(9, 9)])
	canvas.draw_colored_polygon(points, GOLD if down else TouchHelper.WHITE)
	points.append(points[0])
	canvas.draw_polyline(points, PLATE, 1.0)


# --- A controller and the keyboard ----------------------------------------------------

## The parts of the controller this game uses, in order, and what each is
## doing: {"kind": "stick", "n", "tilt"}, {"kind": "dpad", "way"} or
## {"kind": "button", "button" (JOY_BUTTON_*, or -1 for a bound finger),
## "tex", "lit"}.
static func controls(mode: FightMode, hands: Array) -> Array:
	var out := []
	if mode == null or hands.is_empty():
		return out
	var spec := mode.pad_lesson(hands)
	var own := mode.pad_buttons()
	if spec.has("stick"):
		out.append({"kind": "stick", "n": 1 if mode.strip_part() <= 0.0 or _pad() == null else 3 - int(_pad().reel_stick()), "tilt": spec.stick})
	if spec.has("triggers") and device() != "keys":
		for way: int in [-1, 1]:
			out.append({"kind": "button", "button": -1, "tex": ButtonGlyph.reel_trigger(way < 0), "lit": int(spec.triggers) == way})
	elif spec.has("second") or spec.has("triggers"):
		if device() == "keys":
			var ask: int = mode.get("reel").ask
			for t in ButtonGlyph.reel(ask):
				out.append({"kind": "button", "button": -1, "tex": t, "lit": _reel_way(mode) != 0.0})
		elif _pad() != null and _pad().reel_left():
			out.push_front({"kind": "stick", "n": _pad().reel_stick(), "tilt": spec.second})
		else:
			out.append({"kind": "stick", "n": 2 if _pad() == null else _pad().reel_stick(), "tilt": spec.second})
	if spec.has("dpad"):
		out.append({"kind": "dpad", "way": spec.dpad})
	if mode.face_buttons():
		own = PadInput.FACE
	if not own.is_empty():
		for b: int in own:
			if not b in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
				out.append({"kind": "button", "button": b, "tex": ButtonGlyph.for_button(b), "lit": (spec.get("lit", []) as Array).has(b)})
		return out
	if not out.is_empty() or mode.pad_stick_only():
		return out
	var first: Dictionary = hands[0]
	if mode.dpad():
		out.append({"kind": "dpad", "way": mode.dpad_at(first.at, FightCatalog.box_gap()) if first.down else Vector2.ZERO})
	elif mode.pad_direct():
		var band := FightCatalog.box_gap()
		var middle := mode.pad_spot(Vector2.ZERO, band)
		var reach := maxf(middle.distance_to(mode.pad_spot(Vector2.RIGHT, band)), 1.0)
		out.append({"kind": "stick", "n": 1, "tilt": ((first.at - middle) / reach).limit_length(1.0) if first.down else Vector2.ZERO})
	elif not mode.pad_sides().is_empty():
		var sides := mode.pad_sides()
		for n: int in [1, 2]:
			var lit := hands.any(func(h): return h.down and h.at.distance_to(sides[n]) <= h.at.distance_to(sides[3 - n]))
			out.append({"kind": "button", "button": -1, "tex": ButtonGlyph.for_side(n), "lit": lit})
	elif FightCatalog.kind(mode.id) == "timing":
		# Fixed at one spot (#600): the button alone.
		out.append({"kind": "button", "button": -1, "tex": ButtonGlyph.for_action("finger_1"), "lit": hands.any(func(h): return h.down)})
	else:
		for n in range(1, clampi(mode.max_fingers(), 1, 2) + 1):
			var h: Dictionary = hands[n - 1] if n <= hands.size() else {}
			if n == 1 or device() != "keys":   # the arrow keys move the first finger only
				out.append({"kind": "stick", "n": n, "tilt": h.get("tilt", Vector2.ZERO)})
			if not PadPlay.no_hold(mode.id):
				out.append({"kind": "button", "button": -1, "tex": ButtonGlyph.for_action("finger_%d" % n), "lit": h.get("down", false)})
	return out.filter(func(c): return c.kind != "button" or c.tex != null)


## The controls in a row in the middle of `rect`, as big as they fit.
static func draw_controls(canvas: CanvasItem, rect: Rect2, list: Array) -> void:
	var zoom := 2.0
	if rect.size.y < 22.0 or _width(list, 2.0) > rect.size.x:
		zoom = 1.0
	var x := roundf(rect.get_center().x - _width(list, zoom) / 2.0)
	var y := roundf(rect.get_center().y)
	for c in list:
		var w := _control_width(c, zoom)
		var at := Vector2(x + w / 2.0, y)
		match str(c.kind):
			"stick":
				_draw_stick(canvas, at, int(c.n), c.tilt, zoom)
			"dpad":
				_draw_dpad(canvas, at, c.way, zoom)
			_:
				_draw_button(canvas, at, c.tex, c.lit, zoom)
		x += w + zoom + 1.0


static func _width(list: Array, zoom: float) -> float:
	var out := 0.0
	for c in list:
		out += _control_width(c, zoom) + zoom + 1.0
	return maxf(out - zoom - 1.0, 0.0)


static func _control_width(c: Dictionary, zoom: float) -> float:
	if c.kind == "button":
		return (c.tex as Texture2D).get_width() * zoom + 2.0
	if device() == "keys":
		return 29.0 if zoom > 1.0 else 9.0
	return 11.0 * zoom


## A stick from above: its cap leans the way it's pushed, gold.
static func _draw_stick(canvas: CanvasItem, at: Vector2, n: int, tilt: Vector2, zoom: float) -> void:
	if device() == "keys":
		_draw_keys(canvas, at, tilt, zoom)
		return
	var r := 5.5 * zoom
	canvas.draw_circle(at, r, RIM)
	canvas.draw_circle(at, r - 1.0, PLATE)
	var cap := (at + tilt.limit_length(1.0) * r * 0.5).round()
	var pushed := tilt.length() > 0.15
	canvas.draw_circle(cap, r * 0.72 + 1.0, PLATE)
	canvas.draw_circle(cap, r * 0.72, GOLD if pushed else Color("8b9bb4"))
	canvas.draw_circle(cap, r * 0.72 - 1.0, Color("3a4466"))
	var swapped: bool = _pad() != null and bool(_pad().swap_sticks)
	FightMode.text(canvas, cap, "L" if (n == 1) != swapped else "R", GOLD if pushed else TouchHelper.WHITE, 6)


static func _draw_dpad(canvas: CanvasItem, at: Vector2, way: Vector2, zoom: float) -> void:
	if device() == "keys":
		_draw_keys(canvas, at, way, zoom)
		return
	var a := 3.5 * zoom
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		canvas.draw_rect(Rect2(at + dir * a - Vector2(a, a) / 2.0, Vector2(a, a)).grow(1.0), PLATE)
	canvas.draw_rect(Rect2(at - Vector2(a, a) / 2.0, Vector2(a, a)), RIM)
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		canvas.draw_rect(Rect2(at + dir * a - Vector2(a, a) / 2.0, Vector2(a, a)), GOLD if way.dot(dir) > 0.5 else Color("8b9bb4"))


## The arrow keys as they sit on a keyboard, the pressed ones lit.
static func _draw_keys(canvas: CanvasItem, at: Vector2, way: Vector2, zoom: float) -> void:
	if zoom <= 1.0:
		canvas.draw_texture(ButtonGlyph.tex("arrows"), (at - Vector2(4.5, 4.5)).round(), Color.WHITE if way.length() > 0.15 else Color(1, 1, 1, 0.6))
		return
	var keys := {KEY_UP: [Vector2.UP, Vector2(0, -5)], KEY_LEFT: [Vector2.LEFT, Vector2(-10, 5)], KEY_DOWN: [Vector2.DOWN, Vector2(0, 5)], KEY_RIGHT: [Vector2.RIGHT, Vector2(10, 5)]}
	for code in keys:
		var down: bool = way.length() > 0.15 and way.normalized().dot(keys[code][0]) > 0.38
		var spot: Vector2 = (at + keys[code][1] - Vector2(4.5, 4.5)).round()
		if down:
			canvas.draw_rect(Rect2(spot - Vector2.ONE, Vector2(11, 11)), GOLD)
		canvas.draw_texture(ButtonGlyph.tex(code), spot, Color.WHITE if down else Color(1, 1, 1, 0.55))


## A button's glyph on a plate; pressed, the plate turns gold and it sinks.
static func _draw_button(canvas: CanvasItem, at: Vector2, tex: Texture2D, lit: bool, zoom: float) -> void:
	var size := tex.get_size() * zoom
	var r := Rect2((at - size / 2.0).round() + (Vector2(0.0, 1.0) if lit else Vector2.ZERO), size)
	if lit:
		canvas.draw_rect(r.grow(2.0), GOLD)
		canvas.draw_rect(r.grow(1.0), PLATE)
	canvas.draw_texture_rect(tex, r, false, Color.WHITE if lit else Color(1, 1, 1, 0.55))


## On a controller nobody touches the picture: a ring marks where each press
## lands, and where Hold to play has it.
static func _spots(canvas: CanvasItem, mode: FightMode, hands: Array) -> void:
	for h in hands:
		if h.at.y > mode.side or mode.on_strip(h.at):
			continue
		_press_marks(canvas, mode, h, h.at, STRIP)
		if mode.pad_buttons().is_empty() and not mode.pad_direct() and not mode.pad_stick_only() and FightCatalog.kind(mode.id) != "timing" and not mode.face_buttons() and mode.pad_sides().is_empty():
			FightMode.ring(canvas, h.at, 4.0, Color(TouchHelper.WHITE, 1.0 if h.down else 0.6), 2.0 if h.down else 1.0)   # its cursor


## A phone, shaking.
static func _phone(canvas: CanvasItem, at: Vector2, t: float) -> void:
	var turn := sin(t * TAU * 3.0) * 0.35
	var phone := PackedVector2Array()
	for corner: Vector2 in [Vector2(-5, -8), Vector2(5, -8), Vector2(5, 8), Vector2(-5, 8)]:
		phone.append(at + corner.rotated(turn))
	canvas.draw_colored_polygon(phone, Color("3d6680"))
	phone.append(phone[0])
	canvas.draw_polyline(phone, TouchHelper.WHITE, 1.0)
	for s: float in [-1.0, 1.0]:
		canvas.draw_arc(at, 11.0, PI / 2.0 - s * PI / 2.0 - 0.5, PI / 2.0 - s * PI / 2.0 + 0.5, 6, Color(GOLD, 0.7), 1.0)


# --- Between sections -----------------------------------------------------------------

## The banner's helper (issue #333): the next game's kind of move, looping, in
## `rect`, played with what's in the player's hand.
static func banner(canvas: CanvasItem, rect: Rect2, mode: FightMode, kind: String, t: float) -> void:
	var dev := device()
	if dev == "touch" or mode == null:
		TouchHelper.draw(canvas, rect, kind, t)
		return
	var loop := fmod(t, TouchHelper.LOOP) / TouchHelper.LOOP
	var c := rect.get_center()
	var down := kind in ["follow", "slide", "shake"] or loop > 0.4 and loop < (0.9 if kind == "timing" else 0.7)
	var sway := Vector2(sin(loop * TAU), cos(loop * TAU) * 0.4) if kind in ["follow", "slide", "shake", "swipe"] else Vector2.ZERO
	if dev == "mouse":
		_pointer(canvas, c + Vector2(-4.0, -16.0) + sway * 10.0, down)
		mouse(canvas, c + Vector2(0.0, 11.0), down)
		return
	# The controls the game is played on, one after the other.
	var list := controls(mode, [{"at": mode.center(), "down": false, "tilt": Vector2.ZERO, "age": -1.0, "lifted": false, "start": mode.center(), "goal": mode.center(), "who": 0, "helper": false}])
	var turn := int(t / 0.5) % maxi(list.size(), 1)
	var rows := [[]]
	for i in list.size():
		var one: Dictionary = list[i].duplicate()
		if one.kind == "button":
			one.lit = i == turn and fmod(t, 0.5) < 0.4
		elif one.kind == "stick":
			one.tilt = sway if sway != Vector2.ZERO else Vector2(sin(loop * TAU), 0.0)
		else:
			one.way = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][int(t / 0.5) % 4]
		if _width(rows.back() + [one], 1.0) > rect.size.x:
			rows.append([])
		rows.back().append(one)
	for i in rows.size():
		draw_controls(canvas, Rect2(rect.position.x, c.y + (i - (rows.size() - 1) / 2.0) * 13.0 - 6.0, rect.size.x, 12.0), rows[i])
