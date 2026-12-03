extends Control
## Game over (issue #85; Deovandski, 2026-12-03): after the loan sharks
## killed his daughter Itanema, grief took a little more of Sinoi's energy
## every day until there was none left. The only way on is to start again
## from zero: a new purse, day 1, an empty backpack, no catches.

func _ready() -> void:
	theme = UiTheme.build()
	Sound.stop_music()
	Sound.play("snap")
	var bg := ColorRect.new()
	bg.color = Color("1a0a10")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(160, 0)
	column.add_theme_constant_override("separation", 6)
	center.add_child(column)
	var save := get_node_or_null("/root/SaveManager")
	var data: Dictionary = save.data if save != null else {}
	var play: Dictionary = data.get("play", {})
	column.add_child(_label(tr("Game over"), 16, Color("e43b44")))
	column.add_child(_label(tr("Without Itanema, Sinoi had nothing left. Grief took the last of his strength."), 8, Color("eef6fa")))
	column.add_child(_label(tr_n("He fished for %d day.", "He fished for %d days.", int(play.get("day", 1))) % int(play.get("day", 1)), 8, Color("c0cbdc")))
	var again := Button.new()
	again.text = tr("Start again from zero")
	again.add_theme_font_size_override("font_size", 10)
	again.custom_minimum_size = Vector2(0, 24)
	again.pressed.connect(func():
		if save != null:
			Trip.start_over(save.data)
			save.save_local()
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	column.add_child(again)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(160, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
