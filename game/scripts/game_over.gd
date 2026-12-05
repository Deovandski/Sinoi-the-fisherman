extends Control
## Game over (issues #85, #152, #274; Deovandski): the days to pay the loan
## sharks ran out. It ends as the World Lore tells it: the debts kept growing,
## and closer to 1025 A.G. the sharks took Itanema (the sharks' charcoal
## drawing of it, taken/letter_drawing); the series has the rest, a button
## away. The only way on is to start again from zero: a new purse, day 1, an
## empty backpack, no catches.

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
	var art := "res://assets/placeholder/taken/letter_drawing.png"
	if ResourceLoader.exists(art):
		var paper := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.92, 0.83, 0.67)
		style.border_color = Color("733e39")
		style.set_border_width_all(1)
		style.set_content_margin_all(3)
		paper.add_theme_stylebox_override("panel", style)
		paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pic := TextureRect.new()
		pic.texture = load(art)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.add_child(pic)
		column.add_child(paper)
	column.add_child(_label(tr("The days ran out, and Sinoi couldn't pay the loan sharks. The debts kept growing, and closer to 1025 A.G. they took Itanema."), 8, Color("eef6fa")))
	column.add_child(_label(tr("What happened next is told in the #HusbandOutWorld series."), 7, Color("c0cbdc")))
	var series := Button.new()
	series.text = tr("Read the series")
	series.add_theme_font_size_override("font_size", 8)
	series.pressed.connect(func(): OS.shell_open(Credits.link("series")))
	column.add_child(series)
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
