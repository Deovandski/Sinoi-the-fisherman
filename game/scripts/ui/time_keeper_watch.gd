class_name TimeKeeperWatch
extends Control
## The Time Keeper as a small pixel pocket watch (issue #467; Deovandski,
## 2026-12-10: a pixel watch). Its dial is the sixteen half timehunks in
## their colours, running clockwise from sunrise at 6 o'clock as on the
## series' Time Keeper; the one it is now is lit, with a hand at the time.
## The dial maths is ported from HusbandOutWorld's time-keeper.js (TimeKeeper).
## Tap it (when `opens_panel`) for the Time Keeper panel.
##
##   var w := TimeKeeperWatch.new(10)            # dial radius in pixels
##   w.minute = TimeKeeper.minute(save)

const SILVER := Color("c0cbdc")
const INK := Color("262b44")

var radius := 10
var minute := 360.0:
	set(value):
		minute = value
		queue_redraw()
var opens_panel := true
var _down := Vector2(-1, -1)


func _init(p_radius := 10) -> void:
	radius = p_radius
	var k := maxf(1.0, roundf(radius / 10.0))
	custom_minimum_size = Vector2(radius * 2 + 4, radius * 2 + 10 * k)
	mouse_filter = Control.MOUSE_FILTER_STOP if opens_panel else Control.MOUSE_FILTER_IGNORE
	tooltip_text = ""


func _draw() -> void:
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
