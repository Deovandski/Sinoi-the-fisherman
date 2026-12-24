class_name SheetArt
extends Control
## A sprite sheet's animation as a control, twice the size (or `zoom`): who's behind the
## counter in a shop (ShopFrame's picture). With Reduce flashing and motion
## it stands still on the animation's first frame.
##
##   frame.picture(SheetArt.new("res://assets/placeholder/characters/forway_guard", "idle"))

const ZOOM := 2.0

var _sheet: Sheet
var _tag := ""
var _t := 0.0
var _shown := -1


var _zoom := ZOOM


func _init(path := "", tag := "", zoom := ZOOM) -> void:
	_tag = tag
	_zoom = zoom
	_sheet = Sheet.open(path) if path != "" else null
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _sheet != null:
		custom_minimum_size = _sheet.size * _zoom


func _frame() -> int:
	return _sheet.frame_at(_tag, 0.0 if AccessSettings.calm else _t)


func _process(delta: float) -> void:
	_t += delta
	if _sheet != null and is_visible_in_tree() and _frame() != _shown:
		queue_redraw()


func _draw() -> void:
	if _sheet == null:
		return
	_shown = _frame()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_zoom, _zoom))
	_sheet.draw(self, _shown, Vector2.ZERO)
