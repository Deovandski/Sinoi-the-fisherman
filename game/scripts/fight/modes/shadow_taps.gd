extends FightMode
## Shadow Taps (issue #168, Piano Tiles style; chapter 11): four lanes of
## water scroll down. Tap the dark fish shadows as they come, never the
## empty ripples. A shadow tapped fills the meter; tapping a ripple or open
## water, or letting a shadow slip past the bottom, drains it. Up to two
## fingers.
##
## Issue #382 (Deovandski, play testing): 30% faster, and as the difficulty
## rises some fish come in other colours ('colours': the chance a fish isn't
## the plain dark shadow; under 0 means never). They're still fish to tap:
## the eye has to go by the shape, not the colour.
##
## Issue #600 (Deovandski): "On controller, have each line tied to a button.
## Also add a piece of trash that acts against the player in terms of taking
## away points." On a controller the lanes are X, Y, A and B, left to right
## (the glyphs sit at the bottom of each lane): a button hits the lowest thing
## in its lane once it's in the bottom half. Trash (a can, an old boot) floats
## down now and then ('trash': its chance with each fish); tapping it costs
## more than a ripple ('trash_drain'), and it's fine to let it go by.
##
## #614 (Deovandski): "Shadow taps is too easy. Increase spawn of thrash by
## 30% and speed by 10%": 'trash' 0.12-0.3 became 0.156-0.39 and 'speed'
## 81.3-154.4 became 89.4-169.8.

## The other fish colours, in turn: blue, green, rust, purple.
const FISH_COLOURS := [Color(0.1, 0.25, 0.55), Color(0.1, 0.45, 0.25), Color(0.55, 0.25, 0.1), Color(0.4, 0.15, 0.5)]

const LANES := 4
## A controller's button for each lane, left to right (#600).
const LANE_BUTTONS := [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B]

var shadows: Array = []   # {lane, y, kind: "fish"/"ripple"/"trash", done}
var _next := 0.0
var _last_lane := -1


func max_fingers() -> int:
	return 2


func lane_w() -> float:
	return side / LANES


func tile_h() -> float:
	return num("length", 22.0)


func _step(delta: float, _fingers: Dictionary) -> float:
	var out := _pad_meter
	_pad_meter = 0.0
	_next -= delta
	if _next <= 0.0:
		_next = num("spacing", 0.55)
		var lane := rng.randi_range(0, LANES - 1)
		if lane == _last_lane:
			lane = (lane + 1 + rng.randi_range(0, LANES - 2)) % LANES
		_last_lane = lane
		var tint := rng.randi_range(0, FISH_COLOURS.size() - 1) if rng.randf() < num("colours", 0.0) else -1
		shadows.append({"lane": lane, "y": -tile_h(), "kind": "fish", "done": false, "tint": tint})
		if rng.randf() < num("ripples", 0.3):
			var other := (lane + 1 + rng.randi_range(0, LANES - 2)) % LANES
			shadows.append({"lane": other, "y": -tile_h(), "kind": "ripple", "done": false})
		elif rng.randf() < num("trash", 0.0):
			var other := (lane + 1 + rng.randi_range(0, LANES - 2)) % LANES
			shadows.append({"lane": other, "y": -tile_h(), "kind": "trash", "done": false, "boot": rng.randf() < 0.5})
	var back := _back()
	for s in shadows:
		s.y += num("speed", 60.0) * delta
		if not s.done and s.kind == "fish" and s.y - back > side:
			s.done = true
			out -= num("drain", 0.08)
			judge(0.0)
			pop(Vector2((s.lane + 0.5) * lane_w(), side - 8.0), tr("Missed"), RED)
			sfx("miss")
	shadows = shadows.filter(func(s): return s.y - back < side + 4.0)
	return out


## How far the shadows have moved during the player's Timing offset (#941):
## a tap is judged against where they were that long ago.
func _back() -> float:
	return num("speed", 60.0) * late()


func touch(_index: int, at: Vector2, pressed: bool) -> float:
	if not pressed:
		return 0.0
	var lane := clampi(int(at.x / lane_w()), 0, LANES - 1)
	var back := _back()
	for s in shadows:
		if s.done or s.lane != lane or at.y < s.y - back - 4.0 or at.y > s.y - back + tile_h() + 4.0:
			continue
		return _hit(s)
	judge(0.0)
	sfx("miss")
	return -num("drain", 0.08) * 0.5


## Something in a lane is tapped: a fish fills, a ripple or trash drains.
func _hit(s: Dictionary) -> float:
	s.done = true
	var at := Vector2((s.lane + 0.5) * lane_w(), s.y)
	match str(s.kind):
		"fish":
			judge(1.0)
			pop(at, tr("Got it"), GREEN)
			sfx("hit")
			return num("fill", 0.05)
		"trash":
			judge(0.0)
			pop(at, tr("Trash!"), RED)
			sfx("miss")
			return -num("trash_drain", 0.12)
	judge(0.0)
	pop(at, tr("Just a ripple"), RED)
	sfx("miss")
	return -num("drain", 0.08)


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	var lit := []
	for h in hands:
		if h.down:
			lit.append(LANE_BUTTONS[clampi(int(h.at.x / side * LANE_BUTTONS.size()), 0, LANE_BUTTONS.size() - 1)])
	return {"lit": lit}


## A controller (#600): a button per lane.
func pad_buttons() -> Array:
	return LANE_BUTTONS


## A lane's button hits the lowest thing in that lane in the bottom half.
func pad_button(button: int, pressed: bool) -> void:
	if not pressed:
		return
	var lane := LANE_BUTTONS.find(button)
	if lane < 0:
		return
	var best: Dictionary = {}
	for s in shadows:
		if s.done or s.lane != lane or s.y - _back() + tile_h() < side * 0.5 or s.y - _back() > side:
			continue
		if best.is_empty() or s.y > best.y:
			best = s
	if best.is_empty():
		judge(0.0)
		sfx("miss")
		_pad_meter -= num("drain", 0.08) * 0.5
		return
	_pad_meter += _hit(best)


var _pad_meter := 0.0   # what a controller's presses did since the last step


func has_autoplay() -> bool:
	return true


## Taps the lowest shadow once it's in the bottom half.
func autoplay(_delta: float) -> Dictionary:
	var best: Dictionary = {}
	for s in shadows:
		if s.done or s.kind != "fish" or s.y < side * 0.45:
			continue
		if best.is_empty() or s.y > best.y:
			best = s
	if best.is_empty():
		return {}
	var at := Vector2((best.lane + 0.5) * lane_w(), best.y + tile_h() / 2.0 + num("speed", 60.0) / 60.0)
	return {"touches": [[0, at, true], [0, at, false]]}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	for k in range(1, LANES):
		canvas.draw_line(Vector2(k * lane_w(), 0), Vector2(k * lane_w(), side), Color(1, 1, 1, 0.08), 1.0)
	for s in shadows:
		var x: float = s.lane * lane_w()
		var rect := Rect2(x + 3.0, s.y, lane_w() - 6.0, tile_h())
		if s.kind == "fish":
			if s.done:
				continue
			var mid := rect.get_center()
			var body := Color(0, 0, 0, 0.55)
			if int(s.get("tint", -1)) >= 0:
				body = Color(FISH_COLOURS[int(s.tint)], 0.85)
			canvas.draw_circle(mid, minf(rect.size.x, rect.size.y) * 0.32, body)
			canvas.draw_circle(mid + Vector2(0, -rect.size.y * 0.25), minf(rect.size.x, rect.size.y) * 0.22, body)
			canvas.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, rect.size.y * 0.25), mid + Vector2(-4, rect.size.y * 0.48), mid + Vector2(4, rect.size.y * 0.48)]), body)
		elif s.kind == "trash":
			if s.done:
				continue
			_draw_trash(canvas, rect.get_center(), bool(s.get("boot", false)))
		else:
			ring(canvas, rect.get_center(), 5.0, Color(WHITE, 0.35 if not s.done else 0.1))
			ring(canvas, rect.get_center(), 9.0, Color(WHITE, 0.2 if not s.done else 0.05))
	canvas.draw_line(Vector2(0, side - 1), Vector2(side, side - 1), Color(RED, 0.4), 1.0)
	if on_buttons:
		# Each lane's button at its foot (#600), over the bottom half's line.
		canvas.draw_line(Vector2(0, side * 0.5), Vector2(side, side * 0.5), Color(WHITE, 0.08), 1.0)
		for lane in LANES:
			var g := button_glyph(LANE_BUTTONS[lane])
			canvas.draw_texture(g, (Vector2((lane + 0.5) * lane_w(), side - 8.0) - g.get_size() / 2.0).round(), Color(1, 1, 1, 0.8))


## Trash (#600): a rusty can or an old boot.
func _draw_trash(canvas: CanvasItem, at: Vector2, boot: bool) -> void:
	var rust := Color("8f563b")
	if boot:
		canvas.draw_rect(Rect2(at + Vector2(-3, -6), Vector2(5, 9)), rust)
		canvas.draw_rect(Rect2(at + Vector2(-3, 1), Vector2(9, 3)), rust)
		canvas.draw_rect(Rect2(at + Vector2(-3, -6), Vector2(5, 1)), Color("663931"))
	else:
		canvas.draw_rect(Rect2(at + Vector2(-4, -5), Vector2(8, 10)), Color("c0cbdc"))
		canvas.draw_rect(Rect2(at + Vector2(-4, -2), Vector2(8, 4)), RED)
		canvas.draw_rect(Rect2(at + Vector2(-4, -5), Vector2(8, 1)), rust)


## The touch standard (#333): the fish shadows in reach, lowest first.
func targets() -> Array:
	var fish := shadows.filter(func(s): return not s.done and s.kind == "fish" and s.y > side * 0.25 and s.y + tile_h() / 2.0 < side - 2.0)
	fish.sort_custom(func(a, b): return a.y > b.y)
	return fish.slice(0, 2).map(func(s): return {"at": Vector2((s.lane + 0.5) * lane_w(), s.y + tile_h() / 2.0), "radius": lane_w() / 2.0 - 3.0})
