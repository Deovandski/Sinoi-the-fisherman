extends FightMode
## Depth Lane (issue #168, the pitch lane of Deo's StageKaraoke; chapter
## 11): the fish's depth scrolls in from the right as a lane. Drag up and
## down to keep the lure on it. Time on the lane fills the meter; time off
## it drains it slowly.

const LURE_X := 0.28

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


func _step(delta: float, fingers: Dictionary) -> float:
	if not fingers.is_empty():
		var f: Vector2 = fingers.values()[0]
		lure_y = move_toward(lure_y, clampf(f.y, 2.0, side - 2.0), num("follow", 200.0) * delta)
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
	return {"fingers": {0: Vector2(side * LURE_X, _bot_y)}}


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
	# Depth marks on the left.
	for k in range(1, 4):
		var my := side * k / 4.0
		canvas.draw_line(Vector2(0, my), Vector2(4, my), Color(1, 1, 1, 0.2), 1.0)
	var p := Vector2(side * LURE_X, lure_y)
	canvas.draw_line(Vector2(p.x, 0), p, Color(1, 1, 1, 0.25), 1.0)
	canvas.draw_circle(p, 3.0, GREEN if _on else GOLD)


## The touch standard (#333): the finger's height belongs on the lane.
func finger_aim(at: Vector2, _order := 0, _count := 1) -> Dictionary:
	var want := lane_y(world_x(side * LURE_X))
	return {"ok": absf(at.y - want) <= width() / 2.0, "to": Vector2(at.x, want)}
