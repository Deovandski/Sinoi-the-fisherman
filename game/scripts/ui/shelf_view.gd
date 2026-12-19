class_name ShelfView
extends Control
## The treasure shelf at home (issue #960), drawn: its picture
## (home/shelf.png, the illustrator's first through Art) and what's on it,
## 16 x 16 each, side by side on the plank.
##
##   var view := ShelfView.new(save)

const ART := "res://assets/placeholder/home/shelf.png"
const ITEM := 16
const LEFT := 4    # where the first thing stands, from the picture's left
const BASE := 18   # the plank's top, where things stand

var _save: Dictionary
var _tex: Texture2D


func _init(save: Dictionary) -> void:
	_save = save
	_tex = Art.tex(ART)
	custom_minimum_size = Vector2(0, _tex.get_height() if _tex != null else 24)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if _tex == null:
		return
	var at := Vector2(floorf((size.x - _tex.get_width()) / 2.0), 0)
	draw_texture(_tex, at)
	var list := HomeShelf.items(_save)
	for i in list.size():
		var tex := FishCatalog.art(str(list[i].item), ITEM)
		if tex != null:
			draw_texture(tex, at + Vector2(LEFT + i * ITEM, BASE - ITEM))
