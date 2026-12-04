class_name MenuScene
extends Control
## The main menu's backdrop (issue #208): Sinoi asleep in his boat at sunset,
## laid bottom-centred at 1x (assets/placeholder/menu/menu_sunset, tag
## "sleep"), with the sky's top colour above it on tall screens and a Zzz
## drawn at the sheet's "zzz" slice, so it needs no translation.
##
##   add_child(MenuScene.new())   # full screen, behind the buttons

const SHEET := "res://assets/placeholder/menu/menu_sunset"
const TOP := Color("262b44")        # the sky's top row, for screens taller than the art

var _sheet: Sheet
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sheet = Sheet.open(SHEET)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Where the art's top-left goes: centred, its bottom on the screen's bottom.
func origin() -> Vector2:
	if _sheet == null:
		return Vector2.ZERO
	return Vector2(floorf((size.x - _sheet.size.x) / 2.0), size.y - _sheet.size.y)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TOP)
	if _sheet == null:
		return
	var at := origin()
	var frame := _sheet.frame_at("sleep", _t)
	_sheet.draw(self, frame, at)
	# His snore: three z's rising from his mouth and fading, one after another.
	var mouth := _sheet.slice("zzz", frame)
	if mouth.x < 0.0:
		return
	var font := ThemeDB.fallback_font
	for k in 3:
		var p := fmod(_t * 0.5 + k / 3.0, 1.0)
		var pos := at + mouth + Vector2(4.0 + p * 10.0 + sin(p * 6.0) * 2.0, -p * 22.0)
		var size_px := 6 + k
		var c := Color(1, 1, 1, 1.0 - p)
		draw_string_outline(font, pos.round(), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 2, Color(0.1, 0.08, 0.15, 1.0 - p))
		draw_string(font, pos.round(), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)
