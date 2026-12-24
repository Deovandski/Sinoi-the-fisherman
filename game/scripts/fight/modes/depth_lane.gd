extends FightMode
## Depth Lane (issue #168, the pitch lane of Deo's StageKaraoke; chapter
## 11): the fish's depth scrolls in from the right as a lane. Drag up and
## down to keep the lure on it. Time on the lane fills the meter; time off
## it drains it slowly.
##
## The slider (Deovandski, play testing, issue #388: "a vynil slider on the
## left for the user to slide their finger"): a grooved strip down the left
## side of the pad, like Reel Spin's record. Only a finger on it steers (as
## Deep Drop's slider, #177), and the lure follows its height.
##
## Gaps and jumps (#600; Deovandski: "When the lane dissapears, the user has
## to stop holding A, when the lane appears again they need to go into it and
## press A again. This adds spice to the game. Harder means there's more
## 'jumping' around"): every `gap_every` world pixels the lane breaks for
## `gap_len`, and comes back up or down by up to `jump` of the box. In a gap,
## let go: holding there drains, and the hold doesn't count again until it's
## let go and pressed again. On touch, holding is a finger on the slider; on a
## controller the left stick moves the lure up and down and A is the hold.
##
## #614 (Deovandski): "the 'end of the lanes' are flickering. Can you add X
## and > on the ends to give a better intuitive design to let go and reenter
## on the new lane?": each stretch is drawn from its exact start to its exact
## end (it used to snap to 60 sample points, so the ends jittered as it
## scrolled), with a red X past each end (let go) and a green > before each
## new start (come back in). The first stretch now ends in a gap like the
## rest; it used to jump straight into the second.
##
## The Hold button (#614; Deovandski: "On mouse, have the slider follow the
## mouse so that user can view where they be when they press. Add a button
## below the minigame for 'Hold'. In touch the user will press and hold on
## that with the other finger while the first uses the slider. acessibility
## wise the button below will auto press so the user will only handle the
## slider if the respective option is active"): on touch one finger steers on
## the slider and the other holds Hold, in the band under the box; with
## One-hand play on (Settings › Accessibility) Hold presses itself, and lets
## go by itself in the gaps. A mouse steers by moving (the slider follows it)
## and holds with the left button. A controller is as before: the stick
## steers, A holds.

const LURE_X := 0.28
const SLIDER_W := 0.15   # the slider's width, of the pad's

var lure_y := 60.0
var _on := false
var _bot_y := 60.0
var holding := false
var _must_repress := false   # held through a gap: doesn't count until let go
var _pad_hold := false
var _pad_stick := 0.0


## The lane's middle at world position `wx` (scrolls left over time): a
## wiggle, moved up or down after each gap (#600).
func lane_y(wx: float) -> float:
	var w := num("wiggle", 0.6)
	var a := side * 0.3
	var y := side / 2.0 + sin(wx * 0.021 * w) * a * 0.7 + sin(wx * 0.047 * w + 1.3) * a * 0.3
	y += _jump(_segment(wx))
	var m := width() / 2.0 + 2.0
	return clampf(y, m, side - m)


## How long a stretch of lane is, gap included, in world pixels.
func period() -> float:
	return maxf(num("gap_every", 220.0), 60.0)


func _segment(wx: float) -> int:
	return floori(wx / period())


## Whether the lane is broken at world position `wx` (#600).
func in_gap(wx: float) -> bool:
	return fposmod(wx, period()) > period() - num("gap_len", 45.0)


## How far stretch `k` is moved up or down: the same every time for a fight.
func _jump(k: int) -> float:
	if k <= 0:
		return 0.0
	var h := ((k * 374761393 + _seed * 668265263) & 0x7fffffff) / float(0x7fffffff)
	return (h * 2.0 - 1.0) * num("jump", 0.2) * side


var _seed := 0


func _start() -> void:
	_seed = rng.randi() & 0xffff


func width() -> float:
	return num("width", 18.0)


## World x of a point on the screen.
func world_x(sx: float) -> float:
	return sx + time * num("speed", 40.0)


## The slider strip down the left side (issue #388).
func slider() -> Rect2:
	# On the right for a left hand (#610).
	var x := side - side * SLIDER_W - 1.0 if left_handed() else 1.0
	return Rect2(x, 1.0, side * SLIDER_W, side - 2.0)


## Whether a finger counts: on the slider, or just off its edge.
func on_slider(at: Vector2) -> bool:
	return slider().grow(6.0).has_point(at)


## The lesson on a controller (#1064).
func pad_lesson(hands: Array) -> Dictionary:
	return {"stick": Vector2(0.0, hands[0].tilt.y), "lit": [JOY_BUTTON_A] if holding else []}


## A controller (#600): A is the hold, the stick moves the lure.
func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A:
		_pad_hold = pressed


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick.y if absf(stick.y) > 0.2 else 0.0


## Two fingers on touch (#614): one steers, the other holds Hold.
func max_fingers() -> int:
	return 2


## Whether Hold presses itself: One-hand play on touch (#614).
func auto_hold() -> bool:
	return AccessSettings.one_hand and not on_mouse and not on_buttons


## The Hold button, in the band under the box (#614): only on touch, where it
## takes the second finger. A mouse holds with its button, a controller with A.
func band_buttons(band: float) -> Dictionary:
	if on_mouse or on_buttons:
		return {}
	var w := floorf(side * 0.42)
	return {"Hold": Rect2(floorf((side - w) / 2.0), side + 3.0, w, floorf(band - 6.0))}


func band_label(_name: String) -> String:
	return tr("Hold")


func band_lit(_name: String) -> bool:
	return holding


func on_hold(at: Vector2) -> bool:
	var rects := band_buttons(FightCatalog.box_gap())
	return rects.has("Hold") and (rects["Hold"] as Rect2).grow(2.0).has_point(at)


func _step(delta: float, fingers: Dictionary) -> float:
	var steering := false
	var pressed := false
	for f in fingers.values():
		if on_hold(f):
			pressed = true
		elif on_slider(f) and not steering:
			steering = true
			lure_y = move_toward(lure_y, clampf(f.y, 2.0, side - 2.0), num("follow", 200.0) * delta)
		elif on_mouse:
			pressed = true
	if on_mouse and not fingers.is_empty():
		pressed = true   # the left button, anywhere
	if on_mouse and not steering and hover_at.x >= 0.0 and hover_at.y >= 0.0 and hover_at.y <= side:
		# The slider follows the mouse, pressed or not (#614).
		lure_y = move_toward(lure_y, clampf(hover_at.y, 2.0, side - 2.0), num("follow", 200.0) * delta)
	if _pad_stick != 0.0:
		lure_y = clampf(lure_y + _pad_stick * num("follow", 200.0) * delta, 2.0, side - 2.0)
	holding = pressed or _pad_hold
	if auto_hold():
		holding = not in_gap(world_x(side * LURE_X))
	if not holding:
		_must_repress = false
	var wx := world_x(side * LURE_X)
	var target := lane_y(wx)
	if in_gap(wx):
		_on = false
		if holding:
			# Holding where there's no lane: let go, then press again.
			_must_repress = true
			judge(0.0, delta)
			cue = tr("Let go: no lane")
			return -num("drain", 0.04) * delta
		cue = tr("Wait for the lane")
		return 0.0
	_on = holding and not _must_repress and absf(lure_y - target) <= width() / 2.0
	judge(1.0 if _on else 0.0, delta)
	if _on:
		cue = ""
		# The gaps fill nothing, so the lane fills that much faster: over a
		# stretch the meter fills as it did before they came (#600).
		var lane_share := 1.0 - num("gap_len", 45.0) / period()
		return num("fill", 0.06) * delta / maxf(lane_share, 0.3)
	if _must_repress:
		cue = tr("Let go and press again")
	elif not holding:
		cue = tr("Hold on the lane")
	else:
		cue = tr("Follow the lane")
	return -num("drain", 0.04) * delta


func has_autoplay() -> bool:
	return true


func autoplay(delta: float) -> Dictionary:
	var wx := world_x(side * LURE_X)
	if in_gap(wx) or in_gap(wx + num("speed", 40.0) * 0.05):
		return {"fingers": {}}
	var want := lane_y(wx + num("speed", 40.0) * 0.08)
	_bot_y = move_toward(_bot_y, want, 400.0 * delta)
	var out := {0: Vector2(slider().get_center().x, _bot_y)}
	var rects := band_buttons(FightCatalog.box_gap())
	if rects.has("Hold"):
		out[1] = (rects["Hold"] as Rect2).get_center()   # the other finger holds (#614)
	return {"fingers": out}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The lane, one stretch at a time, from its exact start to its exact end
	# (#614), with an X past each end and a > before each start.
	var scroll := time * num("speed", 40.0)
	var first := _segment(scroll)
	var last := _segment(scroll + side)
	for k in range(first, last + 1):
		var a := k * period() - scroll
		var b := (k + 1) * period() - num("gap_len", 45.0) - scroll
		var from := maxf(a, 0.0)
		var to := minf(b, side)
		if to - from < 0.5:
			continue
		var top := PackedVector2Array()
		var bottom := PackedVector2Array()
		var x := from
		while true:
			var cy := lane_y(minf(x, to - 0.01) + scroll)
			top.append(Vector2(x, cy - width() / 2.0))
			bottom.append(Vector2(x, cy + width() / 2.0))
			if x >= to:
				break
			x = minf(x + 3.0, to)
		_draw_band(canvas, top, bottom)
		if b <= side:
			_draw_end(canvas, top[top.size() - 1], bottom[bottom.size() - 1])
		if k > 0 and a >= 0.0:
			_draw_start(canvas, top[0], bottom[0])
	# The slider: a dark record strip with grooves, and its knob at the
	# lure's depth, tied to the lure by a faint line (issue #388).
	var r := slider()
	canvas.draw_rect(r, Color("0b1824"))
	var gy := r.position.y + 3.0
	while gy < r.end.y - 2.0:
		canvas.draw_line(Vector2(r.position.x + 2.0, gy), Vector2(r.end.x - 2.0, gy), Color(1, 1, 1, 0.06), 1.0)
		gy += 4.0
	canvas.draw_rect(r, Color(BLUE, 0.8), false, 1.0)
	var p := Vector2(side * LURE_X, lure_y)
	var knob := Vector2(r.get_center().x, lure_y)
	canvas.draw_line(knob, p, Color(1, 1, 1, 0.2), 1.0)
	canvas.draw_rect(Rect2(r.position.x + 1.0, lure_y - 2.0, r.size.x - 2.0, 4.0), Color(GREEN if _on else GOLD, 0.9))
	canvas.draw_circle(knob, 3.0, GREEN if _on else GOLD)
	canvas.draw_line(Vector2(p.x, 0), p, Color(1, 1, 1, 0.25), 1.0)
	# Held: a filled lure; let go: a ring (#600).
	if holding:
		canvas.draw_circle(p, 3.0, GREEN if _on else (RED if _must_repress else GOLD))
	else:
		ring(canvas, p, 3.0, GOLD, 1.0)
	if on_buttons and not holding and not in_gap(world_x(side * LURE_X)):
		var g := button_glyph(JOY_BUTTON_A)
		var pulse := 0.5 + 0.5 * sin(time * TAU * 1.5)
		canvas.draw_texture(g, (p + Vector2(6, -6 - g.get_height())).round(), Color(1, 1, 1, 0.35 + 0.65 * pulse))


## Past a stretch's end: let go here (#614).
func _draw_end(canvas: CanvasItem, top: Vector2, bottom: Vector2) -> void:
	for p in [top, bottom]:
		var c: Vector2 = p + Vector2(4, 0)
		canvas.draw_line(c + Vector2(-2, -2), c + Vector2(2, 2), RED, 1.0)
		canvas.draw_line(c + Vector2(-2, 2), c + Vector2(2, -2), RED, 1.0)


## Before a new stretch's start: come back in here (#614).
func _draw_start(canvas: CanvasItem, top: Vector2, bottom: Vector2) -> void:
	for p in [top, bottom]:
		var c: Vector2 = p + Vector2(-4, 0)
		canvas.draw_polyline(PackedVector2Array([c + Vector2(-2, -2.5), c + Vector2(1, 0), c + Vector2(-2, 2.5)]), GREEN, 1.0)


func _draw_band(canvas: CanvasItem, top: PackedVector2Array, bottom: PackedVector2Array) -> void:
	var band := top.duplicate()
	var back := bottom.duplicate()
	back.reverse()
	band.append_array(back)
	canvas.draw_colored_polygon(band, Color(1, 1, 1, 0.1))
	canvas.draw_polyline(top, Color(WHITE, 0.4), 1.0)
	canvas.draw_polyline(bottom, Color(WHITE, 0.4), 1.0)


## The touch standard (#333): the finger belongs on the slider, at the
## lane's height.
func finger_aim(at: Vector2, order := 0, _count := 1) -> Dictionary:
	var rects := band_buttons(FightCatalog.box_gap())
	if order == 1 and rects.has("Hold"):
		var r: Rect2 = rects["Hold"]
		return {"ok": r.has_point(at), "to": r.get_center()}
	var want := lane_y(world_x(side * LURE_X))
	var to := Vector2(slider().get_center().x, want)
	return {"ok": on_slider(at) and absf(at.y - want) <= width() / 2.0, "to": to}
