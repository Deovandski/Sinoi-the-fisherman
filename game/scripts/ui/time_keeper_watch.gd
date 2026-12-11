class_name TimeKeeperWatch
extends Control
## The Time Keeper (issue #467): the series' own picture (issue #491; the
## illustration HusbandOutWorld's Legacy/Public/images/048.png, shrunk by
## tools/time_keeper_art.py to game/assets/lore/time_keeper_<radius>.png),
## with only the highlight drawn on top, as the series' website does: the
## half timehunk it is now lit, the others dimmed, and (on a big one) a hand
## at the time.
## Its dial is the sixteen half timehunks, running clockwise from sunrise at
## 6 o'clock. For a radius with no picture it draws its own small pixel watch
## (Deovandski, 2026-12-10, #467). The dial maths is ported from
## HusbandOutWorld's time-keeper.js (TimeKeeper).
## Tap it (when `opens_panel`) for the Time Keeper panel.
##
##   var w := TimeKeeperWatch.new(10)            # dial radius in pixels
##   w.minute = TimeKeeper.minute(save)

const PICTURE := "res://assets/lore/time_keeper_%d.png"
## The rest of the ring, under the lit half timehunk (the website's .time-keeper__dim).
const DIM := Color(0, 0, 0, 0.55)
## The lit half timehunk, a touch brighter (.time-keeper__lit).
const LIT := Color(1, 1, 1, 0.16)
const SILVER := Color("c0cbdc")
const INK := Color("262b44")

var radius := 10
var minute := 360.0:
	set(value):
		minute = value
		queue_redraw()
var opens_panel := true
var _down := Vector2(-1, -1)


var _pic: Texture2D
var _centre := Vector2.ZERO   # the dial's centre in the picture
var _inner := 0.0             # the coloured ring's inner edge in the picture


func _init(p_radius := 10) -> void:
	radius = p_radius
	var path := PICTURE % radius
	if ResourceLoader.exists(path):
		_pic = load(path)
	if _pic != null:
		var pic: Dictionary = TimeKeeper.data().get("picture", {})
		var dial: Dictionary = TimeKeeper.data().get("dial", {})
		var sx := _pic.get_width() / float(pic.get("w", 1))
		var sy := _pic.get_height() / float(pic.get("h", 1))
		_centre = Vector2(float(dial.get("cx", 0)) * sx, float(dial.get("cy", 0)) * sy)
		_inner = float(dial.get("inner", 0)) * radius / float(dial.get("outer", 1))
		custom_minimum_size = _pic.get_size()
	else:
		var k := maxf(1.0, roundf(radius / 10.0))
		custom_minimum_size = Vector2(radius * 2 + 4, radius * 2 + 10 * k)
	mouse_filter = Control.MOUSE_FILTER_STOP if opens_panel else Control.MOUSE_FILTER_IGNORE
	if opens_panel:
		set_meta("pad_focus", true)   # a controller can focus it and press A (PadInput, #520)
	tooltip_text = ""


func _draw() -> void:
	if _pic != null:
		_draw_picture()
		return
	var c := Vector2(size.x / 2.0, size.y - radius - 2.0).round()
	var r := float(radius)
	# The bow on top, the crown under it, the case (they grow with the dial).
	var k := maxf(1.0, roundf(r / 10.0))
	draw_arc(c + Vector2(0, -r - 5.0 * k), 3.0 * k, 0.0, TAU, 16, SILVER, k)
	draw_rect(Rect2(c + Vector2(-1.5 * k, -r - 3.0 * k), Vector2(3, 3) * k), SILVER)
	draw_circle(c, r + 1.5, INK)
	draw_circle(c, r + 0.5, SILVER)
	var now := TimeKeeper.index_at(minute)
	for i in TimeKeeper.count():
		var span := TimeKeeper.wedge(i)
		var pts := PackedVector2Array([c])
		for s in 5:
			pts.append(TimeKeeper.point(c, lerpf(span.x, span.y, s / 4.0), r - 0.5))
		var cols := TimeKeeper.colors(i)
		var col: Color = cols[0] if i % 2 == 0 else (cols[0] as Color).lerp(cols[1], 0.5)
		col = col.lightened(0.25) if i == now else col.darkened(0.45)
		draw_colored_polygon(pts, col)
	# The lit wedge's edges, the hand, the hub.
	var lit := TimeKeeper.wedge(now)
	draw_line(c, TimeKeeper.point(c, lit.x, r), Color.WHITE, 1.0)
	draw_line(c, TimeKeeper.point(c, lit.y, r), Color.WHITE, 1.0)
	draw_line(c, TimeKeeper.point(c, TimeKeeper.angle_at(minute), r - 2.0), INK, 1.5)
	draw_circle(c, 2.5 if radius >= 8 else 1.5, SILVER)
	draw_circle(c, 1.0, INK)


## The series' picture, and on its ring the lit half timehunk (a white edge),
## the rest dimmed, and the hand (issue #491; HusbandOutWorld's
## time-keeper.js lit and dim paths).
func _draw_picture() -> void:
	var at := ((size - _pic.get_size()) / 2.0).round()
	draw_texture(_pic, at)
	var c := at + _centre
	var r := float(radius)
	var now := TimeKeeper.index_at(minute)
	for i in TimeKeeper.count():
		if i != now:
			draw_colored_polygon(_band(c, TimeKeeper.wedge(i), _inner, r), DIM)
	var edge := _band(c, TimeKeeper.wedge(now), _inner, r)
	draw_colored_polygon(edge, LIT)
	edge.append(edge[0])
	var w := 1.0 if radius < 20 else 2.0
	draw_polyline(edge, Color.WHITE, w)
	# The hand, only where there's room for it beside the lit edge.
	if radius >= 20:
		var a := TimeKeeper.angle_at(minute)
		draw_line(TimeKeeper.point(c, a, _inner), TimeKeeper.point(c, a, r - w), INK, w)


## The part of the ring between `inner` and `outer` that `span` (degrees) covers.
static func _band(c: Vector2, span: Vector2, inner: float, outer: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 6
	for s in steps + 1:
		pts.append(TimeKeeper.point(c, lerpf(span.x, span.y, s / float(steps)), outer))
	for s in range(steps, -1, -1):
		pts.append(TimeKeeper.point(c, lerpf(span.x, span.y, s / float(steps)), inner))
	return pts


## A tap (not a drag) opens the panel.
func _gui_input(event: InputEvent) -> void:
	if not opens_panel:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = event.position
			accept_event()
		elif _down.x >= 0.0:
			if event.position.distance_to(_down) <= Explain.SLOP:
				Sound.play("tick")
				OverlayPanel.open(TimeKeeperPanel.new(minute), self)
			_down = Vector2(-1, -1)
			accept_event()
