class_name RoomArt
extends Control
## The room he'd sleep in, in the middle of the beds' wheel (SleepMenu): the
## pillow's end of its bedtime scene (Bedtime), before Sinoi turns in. The ring
## covers its corners.
##
##   RoomArt.new("amethyst")

const SIZE := 88.0
const LOOK := Vector2(12, 8)   # the scene's corner that shows

var id := ""

var _sheet: Sheet


func _init(p_id := "") -> void:
	id = p_id
	_sheet = Bedtime.sheet_for(id)
	custom_minimum_size = Vector2(SIZE, SIZE)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	if _sheet != null:
		_sheet.draw(self, 0, -LOOK)
