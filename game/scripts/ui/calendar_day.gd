class_name CalendarDay
extends Control
## One day on the calendar (issue #146): its number, the weather icon (when
## known), and the fish caught that day (the one caught most, and how many).
## Today has a gold border; days before the story starts are dimmed and
## can't be opened. Tap, or Enter when focused, sends `picked(day)`.

signal picked(day: int)

var number := 1
var day := 1
var today := false
var before := false
var ahead := false
var rest := false
var count := 0
var fish_art: Texture2D
var sky: Texture2D
var festival := false   # the White Roundie festival (issue #164), or a fishing competition (#725)

var _down := false


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE if before else Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE if before else Control.MOUSE_FILTER_PASS
	tooltip_text = "" if before else VrakiDate.text(day)


func _gui_input(event: InputEvent) -> void:
	if before:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				picked.emit(day)
				accept_event()
	elif event.is_action_pressed("ui_accept"):
		picked.emit(day)
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var bg := Color("13263a")
	if before:
		bg = Color("0a131d")
	elif ahead:
		bg = Color("0f1d2c")
	elif rest:
		bg = Color("1a2d3e")
	draw_rect(r, bg)
	if today:
		draw_rect(r.grow(-0.5), Color("ffd166"), false, 1.0)
	elif has_focus():
		draw_rect(r.grow(-0.5), Color("9fc3d6"), false, 1.0)
	var font := get_theme_default_font()
	var col := Color("34475a") if before else (Color("6f8799") if ahead else Color("d7e6ec"))
	if today:
		col = Color("ffd166")
	draw_string(font, Vector2(2, 8), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col)
	if sky != null:
		draw_texture(sky, Vector2(size.x - sky.get_width() - 1, 1))
	if festival and not before:
		# A little gold pennant, bottom right.
		var b := Vector2(size.x - 3, size.y - 2)
		draw_line(b, b + Vector2(0, -10), Color("c0cbdc"), 1.0)
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, -10), b + Vector2(-6, -8), b + Vector2(0, -6)]), Color("ffd166"))
	if count > 0:
		if fish_art != null:
			draw_texture_rect(fish_art, Rect2(1, size.y - 15, 14, 14), false)
		draw_string(font, Vector2(16, size.y - 3), "%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("f3e3b3"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()
