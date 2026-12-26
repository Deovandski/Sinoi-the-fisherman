class_name ThingsArt
extends Control
## A few things in the middle of a wheel (WheelMenu), to show what the picked
## slice is about: the first at twice the size, up to four more under it.
##
##   ThingsArt.new([FishCatalog.art("junk_braided_rope", 16), …])

const BIG := 32.0
const SMALL := 16.0
const MOST := 4

var _things: Array = []


func _init(things := []) -> void:
	for t in things:
		if t != null and not _things.has(t) and _things.size() < MOST + 1:
			_things.append(t)
	custom_minimum_size = Vector2(SMALL * MOST, BIG + (SMALL + 3.0 if _things.size() > 1 else 0.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	if _things.is_empty():
		return
	var tex: Texture2D = _things[0]
	var zoom := BIG / maxf(maxf(tex.get_width(), tex.get_height()), 1.0)
	zoom = maxf(floorf(zoom), 1.0)
	var s := tex.get_size() * zoom
	draw_texture_rect(tex, Rect2(((Vector2(size.x, BIG) - s) / 2.0).floor(), s), false)
	var rest := _things.slice(1)
	for i in rest.size():
		draw_texture(rest[i], Vector2(floorf((size.x - rest.size() * SMALL) / 2.0) + i * SMALL, BIG + 3.0))
