class_name DifficultySlider
extends Control
## "Easy ---o--- Hard" slider with whole steps (0..MAX). Drag the knob or
## tap anywhere on the track. `changed` fires when the finger lifts, so the
## fight restarts once, not on every step of a drag. Other words for its
## ends (`low_word`, `high_word`) and `good_high` (the high end is the good
## one, green) make it the CPU player's skill dial too (issue #333).

signal changed(level: int)

const MAX := 10
const FONT_SIZE := 7

var level := 5
## The words at each end ("" = Easy and Hard), already translated.
var low_word := ""
var high_word := ""
## True when the high end is the good one (skill), so the colours run red to green.
var good_high := false
## A colour drawn behind it, for a slider over a picture (the Demo's skill
## dial over the fishing scene); transparent by default.
var backing := Color(0, 0, 0, 0)
var _dragging := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_level(value: int) -> void:
	level = clampi(value, 0, MAX)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_move_to(event.position.x)
		elif _dragging:
			_dragging = false
			_move_to(event.position.x)
			changed.emit(level)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_move_to(event.position.x)
		accept_event()


func _move_to(x: float) -> void:
	var track := _track()
	var value := roundi(clampf((x - track.x) / (track.y - track.x), 0.0, 1.0) * MAX)
	if value != level:
		level = value
		queue_redraw()


## Track's left and right x.
func _track() -> Vector2:
	var font := ThemeDB.fallback_font
	var left := font.get_string_size(_low(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 8.0
	var right := font.get_string_size(_high() + " 10", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 8.0
	return Vector2(left, size.x - right)


func _draw() -> void:
	if backing.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), backing)
	var font := ThemeDB.fallback_font
	var cy := size.y / 2.0
	var track := _track()
	var baseline := cy + FONT_SIZE / 2.0 - 1.0
	var low_color := Color("ef476f") if good_high else Color("06d6a0")
	var high_color := Color("06d6a0") if good_high else Color("ef476f")
	draw_string(font, Vector2(2, baseline), _low(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, low_color)
	var t := float(level) / MAX
	var color := low_color.lerp(Color("ffd166"), minf(t * 2.0, 1.0)).lerp(high_color, maxf(t * 2.0 - 1.0, 0.0))
	draw_string(font, Vector2(track.y + 6.0, baseline), _high(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, high_color)
	var value := str(level)
	var value_width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	draw_string(font, Vector2(size.x - 2.0 - value_width, baseline), value, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
	draw_rect(Rect2(track.x, cy - 1.0, track.y - track.x, 2.0), Color("23415a"))
	draw_rect(Rect2(track.x, cy - 1.0, (track.y - track.x) * t, 2.0), color)
	for i in MAX + 1:
		var x := roundf(lerpf(track.x, track.y, float(i) / MAX))
		draw_rect(Rect2(x, cy + 2.0, 1.0, 2.0 if i % 5 == 0 else 1.0), Color("3d6680"))
	var kx := roundf(lerpf(track.x, track.y, t))
	draw_rect(Rect2(kx - 2.0, cy - 4.0, 5.0, 8.0), color)
	draw_rect(Rect2(kx - 2.0, cy - 4.0, 5.0, 8.0), Color("0d1b2a"), false, 1.0)


func _low() -> String:
	return low_word if low_word != "" else tr("Easy")


func _high() -> String:
	return high_word if high_word != "" else tr("Hard")
