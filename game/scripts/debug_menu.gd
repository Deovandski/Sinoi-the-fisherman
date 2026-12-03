extends Control
## Debug screen (Home › Debug): the test screens and the save tools, kept
## away from Play (Deovandski, 2026-12-02, issue #54). Every test screen's
## Back button returns here.

var _status: Label


func _ready() -> void:
	theme = UiTheme.build()
	Sound.music("title")
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.small_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/main.tscn")))
	var title := Label.new()
	title.text = tr("Debug")
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	top.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 20
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(164, 0)
	column.add_theme_constant_override("separation", 3)
	center.add_child(column)

	column.add_child(_heading(tr("Test screens")))
	column.add_child(_go(tr("Fish test"), "res://scenes/fish_test.tscn"))
	column.add_child(_go(tr("Fight box: try the modes"), "res://scenes/touch_test.tscn"))
	column.add_child(_go(tr("Backpack test"), "res://scenes/backpack_test.tscn"))
	column.add_child(_go(tr("World map"), "res://scenes/world_map.tscn"))
	column.add_child(_go(tr("Journal"), "res://scenes/journal.tscn"))
	column.add_child(_go(tr("Assets: all the art"), "res://scenes/assets.tscn"))
	column.add_child(_go(tr("Intro (webcomic)"), "res://scenes/intro.tscn"))
	column.add_child(_go(tr("Sounds: music and effects"), "res://scenes/sounds.tscn"))

	column.add_child(_heading(tr("Settings")))
	column.add_child(_row([_switch("music", tr("Music")), _switch("sounds", tr("Sound"))]))

	column.add_child(_heading(tr("Save")))
	column.add_child(_row([
		_button(tr("Export save"), SaveManager.export_save),
		_button(tr("Import save"), SaveManager.import_save),
	]))
	var tools: Array[Control] = [_button(tr("Reset save"), _on_reset)]
	if not OS.has_feature("web"):
		tools.push_front(_button(tr("Paste save"), SaveManager.import_from_clipboard))
	column.add_child(_row(tools))
	_status = UiParts.small_label(Color("ffe08a"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(164, 0)
	column.add_child(_status)
	SaveManager.message.connect(_show_status)


## A button that turns a setting (settings.music or settings.sounds) on and off.
func _switch(key: String, name: String) -> Button:
	var b := Button.new()
	var show := func():
		var on := bool(SaveManager.data.settings.get(key, true))
		b.text = (tr("%s: on") if on else tr("%s: off")) % name
	show.call()
	b.pressed.connect(func():
		SaveManager.data.settings[key] = not bool(SaveManager.data.settings.get(key, true))
		SaveManager.save_local()
		Sound.refresh()
		show.call())
	return b


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("9fc3d6"))
	return label


func _go(text: String, scene: String) -> Button:
	return _button(text, func(): get_tree().change_scene_to_file(scene))


func _button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_press)
	return button


func _row(children: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	for child in children:
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(child)
	return row


func _show_status(text: String) -> void:
	_status.text = text


func _on_reset() -> void:
	SaveManager.reset()
	_status.text = tr("Save reset.")
