extends Control
## Achievements (issue #136): every achievement, unlocked ones first lit, the
## rest dim with how far along Sinoi is (a bar for the ones that take many
## steps). Opened from the home screen. The list: data/achievements.json.

var _save: Dictionary


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	var bg := ColorRect.new()
	bg.color = Color("10243a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Home"), func(): get_tree().change_scene_to_file("res://scenes/main.tscn")))
	var title := Label.new()
	title.text = tr("Achievements")
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var tally := Label.new()
	tally.text = tr("%d of %d") % [Achievements.unlocked_count(_save), Achievements.all().size()]
	tally.add_theme_font_size_override("font_size", 8)
	tally.add_theme_color_override("font_color", Color("feae34"))
	top.add_child(tally)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	scroll.add_child(box)
	for a in Achievements.all():
		box.add_child(_row(a))


func _row(a: Dictionary) -> PanelContainer:
	var id := str(a.id)
	var done := Achievements.is_unlocked(_save, id)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1d3349") if done else Color("16202e")
	style.border_color = Color("feae34") if done else Color("3a4466")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)
	row.add_child(_medal(done))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(_label(tr(str(a.get("name", id))), 9, Color("f3e3b3") if done else Color("c0cbdc")))
	col.add_child(_label(tr(str(a.get("about", ""))), 7, Color("d7e6ec") if done else Color("8b9bb4")))
	if done:
		col.add_child(_label(tr("Unlocked %s") % str(Achievements.record(_save).unlocked[id]), 6, Color("63c74d")))
	elif Achievements.incremental(a):
		var have := Achievements.progress(_save, a)
		var need := Achievements.goal(a)
		var bar := ProgressBar.new()
		bar.max_value = need
		bar.value = have
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 4)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("243447")
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("feae34")
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		col.add_child(bar)
		col.add_child(_label("%d / %d" % [have, need], 6, Color("8b9bb4")))
	return card


## A small medal: gold when unlocked, a grey ring when not.
func _medal(done: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(12, 12)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		if done:
			c.draw_circle(Vector2(6, 6), 5.0, Color("feae34"))
			c.draw_circle(Vector2(6, 6), 3.0, Color("f3e3b3"))
		else:
			c.draw_arc(Vector2(6, 6), 4.5, 0.0, TAU, 16, Color("5a6988"), 1.0))
	return c


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(80, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
