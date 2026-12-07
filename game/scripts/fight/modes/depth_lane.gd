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

const LURE_X := 0.28
const SLIDER_W := 0.15   # the slider's width, of the pad's

var lure_y := 60.0
var _on := false
var _bot_y := 60.0


## The lane's middle at world position `wx` (scrolls left over time).
func lane_y(wx: float) -> float:
	var w := num("wiggle", 0.6)
	var a := side * 0.36
	return side / 2.0 + sin(wx * 0.021 * w) * a * 0.7 + sin(wx * 0.047 * w + 1.3) * a * 0.3


func width() -> float:
	return num("width", 18.0)


## World x of a point on the screen.
func world_x(sx: float) -> float:
	return sx + time * num("speed", 40.0)


## The slider strip down the left side (issue #388).
func slider() -> Rect2:
	return Rect2(1.0, 1.0, side * SLIDER_W, side - 2.0)


## Whether a finger counts: on the slider, or just off its edge.
func on_slider(at: Vector2) -> bool:
	return slider().grow(6.0).has_point(at)


func _step(delta: float, fingers: Dictionary) -> float:
	for f in fingers.values():
		if on_slider(f):
			lure_y = move_toward(lure_y, clampf(f.y, 2.0, side - 2.0), num("follow", 200.0) * delta)
			break
	var target := lane_y(world_x(side * LURE_X))
	_on = absf(lure_y - target) <= width() / 2.0
	judge(1.0 if _on else 0.0, delta)
	if _on:
		cue = ""
		return num("fill", 0.06) * delta
	cue = tr("Follow the lane")
	return -num("drain", 0.04) * delta


func has_autoplay() -> bool:
	return true


func autoplay(delta: float) -> Dictionary:
	var want := lane_y(world_x(side * LURE_X) + num("speed", 40.0) * 0.08)
	_bot_y = move_toward(_bot_y, want, 400.0 * delta)
	return {"fingers": {0: Vector2(slider().get_center().x, _bot_y)}}


func _draw_pad(canvas: CanvasItem, _shadow: bool) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 31:
		var sx := side * i / 30.0
		var cy := lane_y(world_x(sx))
		top.append(Vector2(sx, cy - width() / 2.0))
		bottom.append(Vector2(sx, cy + width() / 2.0))
	var band := top.duplicate()
	var back := bottom.duplicate()
	back.reverse()
	band.append_array(back)
	canvas.draw_colored_polygon(band, Color(1, 1, 1, 0.1))
	canvas.draw_polyline(top, Color(WHITE, 0.4), 1.0)
	canvas.draw_polyline(bottom, Color(WHITE, 0.4), 1.0)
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
	canvas.draw_circle(p, 3.0, GREEN if _on else GOLD)


## The touch standard (#333): the finger belongs on the slider, at the
## lane's height.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var want := lane_y(world_x(side * LURE_X))
	var to := Vector2(slider().get_center().x, want)
	return {"ok": on_slider(at) and absf(at.y - want) <= width() / 2.0, "to": to}
