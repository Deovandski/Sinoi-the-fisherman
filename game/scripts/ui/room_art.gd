class_name RoomArt
extends Control
## The room he'd sleep in, as an inn's picture (ShopFrame): the first frame of
## its bedtime scene (Bedtime), Sinoi about to turn in. The picture is a
## little wider than a phone's screen has room for, so its sides are cut.
##
##   var room := RoomArt.new(Inn.HOME)
##   room.show_room("amethyst")   # another bed

const WIDTH := 152.0
const HEIGHT := 88.0

var id := ""

var _sheet: Sheet


func _init(p_id := "") -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	show_room(p_id)


func show_room(p_id: String) -> void:
	if p_id == id:
		return
	id = p_id
	_sheet = Bedtime.sheet_for(id)
	queue_redraw()


func _draw() -> void:
	if _sheet == null:
		return
	_sheet.draw(self, 0, ((size - Vector2(_sheet.size)) / 2.0).floor())
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), Color("f3e3b3"), false, 1.0)
