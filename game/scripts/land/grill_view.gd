class_name GrillView
extends Control
## The campfire over Grill the Fish (issue #430): a fish on a spit turning
## over a fire, drawn above the fight box. Every fish uses the same picture
## (Deovandski: "We will play the same animation regardless of the fish"):
## it turns as the meter fills, browns as it cooks, and goes black if it
## burns. The fire flickers in code; the fish is
## res://assets/placeholder/land/grill_fish.png (4 frames of 24 x 12).
##
##   var run := LandGameRun.new()
##   add_child(run)
##   var view := GrillView.attach(run)   # before run.start()
##   run.start(Grill.GAME)

const ART := "res://assets/placeholder/land/grill_fish.png"
const FRAME := Vector2i(24, 12)
const RAW := Color(1.0, 0.86, 0.82)
const COOKED := Color(0.92, 0.62, 0.3)
const BURNT := Color(0.24, 0.19, 0.17)
const TURN := 0.06   # meter per quarter turn
const SCALE := 2.0

var run: LandGameRun
## Set when the run ends badly: the fish is charred.
var burnt := false

var _tex: Texture2D
var _last := -1.0
var _turned := 0.0
var _frame := 0
var _t := 0.0


## Makes room above `run`'s fight box (call before run.start()) and puts
## the campfire there.
static func attach(run: LandGameRun, height := 72.0) -> GrillView:
	run.stage_top += height
	var view := GrillView.new()
	view.run = run
	view.set_anchors_preset(Control.PRESET_TOP_WIDE)
	view.offset_top = run.stage_top - height
	view.offset_bottom = run.stage_top
	run.add_child(view)
	return view


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex = Art.tex(ART)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if run != null and not burnt:
		var m := run.meter()
		if _last >= 0.0 and m > _last:
			_turned += m - _last
			while _turned >= TURN:
				_turned -= TURN
				_frame = (_frame + 1) % 4
		_last = m
	queue_redraw()


func _draw() -> void:
	# Drawn at 1x around the logs, shown at a whole 2x (pixel rules).
	draw_set_transform(Vector2(roundf(size.x / 2.0), size.y - 8.0), 0.0, Vector2(SCALE, SCALE))
	var mid := Vector2.ZERO
	var flick := 0.0 if burnt else sin(_t * 11.0) * 0.5 + sin(_t * 17.0) * 0.5
	# Logs and coals.
	draw_rect(Rect2(mid.x - 14, mid.y, 28, 3), Color("733e39"))
	draw_rect(Rect2(mid.x - 10, mid.y - 1, 20, 2), Color("b86f50"))
	draw_rect(Rect2(mid.x - 9, mid.y - 2, 18, 1), Color("e43b44") if not burnt else Color("3e2731"))
	# Flames, three tongues that sway.
	if not burnt:
		for k in 3:
			var x := mid.x + (k - 1) * 6.0
			var h := 10.0 + 4.0 * sin(_t * (9.0 + k * 3.0) + k) + flick
			_flame(Vector2(x, mid.y - 2), 4.0, h, Color("f77622"))
			_flame(Vector2(x, mid.y - 2), 2.0, h * 0.6, Color("feae34"))
	else:   # smoke
		for k in 3:
			var y := fmod(_t * 8.0 + k * 6.0, 18.0)
			draw_circle(Vector2(mid.x + sin(_t * 2.0 + k) * 3.0, mid.y - 4.0 - y), 2.0 + y * 0.12, Color(0.55, 0.55, 0.6, 0.6 - y / 36.0))
	# The forked sticks and the fish on the spit.
	var spit_y := mid.y - 18.0
	for side in [-1.0, 1.0]:
		var x: float = mid.x + side * 16.0
		draw_line(Vector2(x, mid.y + 2), Vector2(x, spit_y), Color("733e39"), 1.0)
		draw_line(Vector2(x, spit_y), Vector2(x - side * 2.0, spit_y - 3.0), Color("733e39"), 1.0)
	if _tex != null:
		var src := Rect2(_frame * FRAME.x, 0, FRAME.x, FRAME.y)
		var dst := Rect2(mid.x - FRAME.x / 2.0, spit_y - FRAME.y / 2.0, FRAME.x, FRAME.y)
		draw_texture_rect_region(_tex, dst, src, _tint())


func _flame(base: Vector2, half: float, h: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([base + Vector2(-half, 0), base + Vector2(0, -h), base + Vector2(half, 0)]), c)


## Raw at the start, golden when done, black when burnt.
func _tint() -> Color:
	if burnt:
		return BURNT
	var m := run.meter() if run != null else 0.0
	return RAW.lerp(COOKED, clampf(m, 0.0, 1.0))
