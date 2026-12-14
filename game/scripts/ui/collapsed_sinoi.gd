class_name CollapsedSinoi
extends Control
## Sinoi where he collapsed (issue #814): his sprite lying on its side on the
## ground. With `soul` on, his soul leaves him as a small light rising and
## fading, again and again (the soul game over). Drawn in code from his own
## sheet, so the illustrator's Sinoi drops in; Reduce flashing and motion
## (#610) keeps the light still, halfway up.
##
##   var art := CollapsedSinoi.new()
##   art.soul = true
##   column.add_child(art)

const W := 96.0
const H := 56.0
const SHEET := "res://assets/placeholder/characters/sinoi"

var soul := false
var _sheet: Sheet
var _frame := 0
var _lift := 0.0   # the sprite's empty columns on his back's side, so he lies on the ground
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(W, H)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet = Sheet.open(SHEET)
	if _sheet != null:
		_frame = (_sheet.tags["idle"] as Vector2i).x if _sheet.tags.has("idle") else 0
		var img := _sheet.texture.get_image()
		if img != null:
			var used := img.get_region(Rect2i(_sheet.frames[_frame])).get_used_rect()
			_lift = _sheet.size.x - float(used.end.x)
	set_process(soul and not AccessSettings.calm)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	# The ground, and his shadow on it.
	draw_rect(Rect2(0, H - 8, W, 8), Color("262b44"))
	draw_rect(Rect2(W / 2.0 - 22, H - 9, 44, 2), Color(0, 0, 0, 0.35))
	if _sheet != null:
		# Lying on his side: the sprite turned a quarter, his feet to the left.
		draw_set_transform(Vector2(W / 2.0 - _sheet.size.y / 2.0, H - 8 + _lift), -PI / 2.0)
		_sheet.draw(self, _frame, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not soul:
		# Out cold: a few z's over him.
		var z := Color("9fc3d6")
		for i in 3:
			var at := Vector2(W / 2.0 + 10 + i * 6, H - 22 - i * 6)
			draw_rect(Rect2(at, Vector2(3, 1)), z)
			draw_rect(Rect2(at + Vector2(2, 1), Vector2(1, 1)), z)
			draw_rect(Rect2(at + Vector2(1, 2), Vector2(1, 1)), z)
			draw_rect(Rect2(at + Vector2(0, 3), Vector2(3, 1)), z)
		return
	# His soul: a small light leaving his chest, rising and fading, then again.
	var k := 0.5 if AccessSettings.calm else fmod(_t / 3.0, 1.0)
	var at := Vector2(W / 2.0, H - 14 - k * 38).round()
	var glow := Color(0.85, 0.95, 1.0, 1.0 - k * 0.9)
	draw_rect(Rect2(at - Vector2(2, 1), Vector2(5, 3)), Color(glow, glow.a * 0.4))
	draw_rect(Rect2(at - Vector2(1, 2), Vector2(3, 5)), Color(glow, glow.a * 0.4))
	draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), glow)
