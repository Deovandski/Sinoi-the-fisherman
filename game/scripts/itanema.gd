extends Control
## The morning after the sharks' roll went bad (issue #85; Deovandski,
## 2026-12-03): the loan sharks went for Sinoi's daughter Itanema, and she is
## dead. The game goes on, but grief takes some of his energy every day
## after, until he has none left and dies too (game over).

func _ready() -> void:
	theme = UiTheme.build()
	Sound.stop_music()
	Sound.play("snap")
	var bg := ColorRect.new()
	bg.color = Color("0e0a14")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(160, 0)
	column.add_theme_constant_override("separation", 6)
	center.add_child(column)
	var per_day := int(Loans.config().get("grief", {}).get("per_day", 2))
	column.add_child(_label(tr("Itanema"), 16, Color("c0cbdc")))
	column.add_child(_label(tr("The loan sharks stopped waiting. They went for Sinoi's daughter, Itanema, and she is dead."), 8, Color("eef6fa")))
	column.add_child(_label(tr("It crushes him. Grief takes %d energy bars from him every day now, until there are none left.") % per_day, 8, Color("c0cbdc")))
	var go := Button.new()
	go.text = tr("Go on")
	go.add_theme_font_size_override("font_size", 10)
	go.custom_minimum_size = Vector2(0, 24)
	go.pressed.connect(go_back)
	column.add_child(go)


## Back (BackNav, issue #108) does what "Go on" does: on to the Play map.
func go_back() -> bool:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
	return true


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(160, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
