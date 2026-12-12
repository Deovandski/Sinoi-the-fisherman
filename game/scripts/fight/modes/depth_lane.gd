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
	if wx < period():
		return false   # a clear start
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


## A controller (#600): A is the hold, the stick moves the lure.
func pad_buttons() -> Array:
	return [JOY_BUTTON_A]


func pad_button(button: int, pressed: bool) -> void:
	if button == JOY_BUTTON_A:
		_pad_hold = pressed


func pad_axis(stick: Vector2) -> void:
	_pad_stick = stick.y if absf(stick.y) > 0.2 else 0.0


func _step(delta: float, fingers: Dictionary) -> float:
	var touching := false
	for f in fingers.values():
		if on_slider(f):
			touching = true
			lure_y = move_toward(lure_y, clampf(f.y, 2.0, side - 2.0), num("follow", 200.0) * delta)
			break
	if _pad_stick != 0.0:
		lure_y = clampf(lure_y + _pad_stick * num("follow", 200.0) * delta, 2.0, side - 2.0)
	holding = touching or _pad_hold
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
	return {"fingers": {0: Vector2(slider().get_center().x, _bot_y)}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	# The lane, in pieces between its gaps (#600).
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var steps := 60
	for i in steps + 1:
		var sx := side * i / float(steps)
		var wx := world_x(sx)
		var gap := in_gap(wx) or (i < steps and _segment(wx) != _segment(world_x(side * (i + 1) / float(steps))))
		if not gap:
			var cy := lane_y(wx)
			top.append(Vector2(sx, cy - width() / 2.0))
			bottom.append(Vector2(sx, cy + width() / 2.0))
		if (gap or i == steps) and top.size() >= 2:
			_draw_band(canvas, top, bottom)
		if gap:
			top = PackedVector2Array()
			bottom = PackedVector2Array()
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
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var want := lane_y(world_x(side * LURE_X))
	var to := Vector2(slider().get_center().x, want)
	return {"ok": on_slider(at) and absf(at.y - want) <= width() / 2.0, "to": to}
