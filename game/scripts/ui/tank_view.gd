class_name TankView
extends Control
## The tank at home (issue #951), drawn: its picture (home/tank_<id>.png,
## the illustrator's first through Art) and the fish in it,
## in the water rect home.json gives it, 16 x 16, overlapping when they don't fit. Fish face both ways, by turns.
##
##   var view := TankView.new(save)

const ART := "res://assets/placeholder/home/tank_%s.png"
const FISH := 16

var _save: Dictionary
var _tex: Texture2D


func _init(save: Dictionary) -> void:
	_save = save
	_tex = Art.tex(ART % str(HomeTank.step(save).get("id", "barrel")))
	custom_minimum_size = Vector2(0, _tex.get_height() if _tex != null else 48)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if _tex == null:
		return
	var at := Vector2(floorf((size.x - _tex.get_width()) / 2.0), 0)
	draw_texture(_tex, at)
	var fish := HomeTank.fish(_save)
	if fish.is_empty():
		return
	var w: Array = HomeTank.step(_save).get("water", [8, 8, 80, 24])
	# A school, 16 x 16 each, closer together (overlapping) when they don't fit.
	var rows_fit := maxi(int(w[3] - FISH) / 10 + 1, 1)
	var rows := clampi(ceili(float(fish.size()) / maxi(int(w[2]) / (FISH - 2), 1)), 1, rows_fit)
	var cols := ceili(float(fish.size()) / rows)
	var step_x := minf(FISH, (float(w[2]) - FISH) / maxf(cols - 1, 1))
	var step_y := minf(FISH, (float(w[3]) - FISH) / maxf(rows - 1, 1))
	for i in fish.size():
		var tex := FishCatalog.art(str(fish[i].item), FISH)
		if tex == null:
			continue
		var row := i / cols
		var cell := Vector2(int(w[0]) + (i % cols) * step_x + (step_x / 2.0 if row % 2 == 1 else 0.0), int(w[1]) + row * step_y)
		var flip := (i + row) % 2 == 1
		var pos := (at + cell).floor()   # a negative width mirrors it in place
		draw_texture_rect(tex, Rect2(pos, Vector2(-FISH if flip else FISH, FISH)), false)
