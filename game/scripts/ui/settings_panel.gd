class_name SettingsPanel
extends Control
## Settings (issue #91): the Music and Sound effects volumes, as sliders
## from 0 (off) to 100%. Opened by the gear (SettingsGear). Changes are heard
## at once and saved when a slider is let go and when the panel closes.
## Tap outside the panel, or Done, to close.
##
##   SettingsPanel.show_for(some_control)

const WIDTH := 150.0

var _panel: PanelContainer


static func show_for(from: Node) -> SettingsPanel:
	var panel := SettingsPanel.new()
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	panel.build()
	return panel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()


func build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("9fc3d6")
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	box.add_child(_label(tr("Settings"), 10, Color("f3e3b3")))
	box.add_child(_slider_row(tr("Music"), "music_volume", ""))
	box.add_child(_slider_row(tr("Sound effects"), "sounds_volume", "coin"))
	var done := Button.new()
	done.text = tr("Done")
	done.pressed.connect(close)
	box.add_child(done)
	_center.call_deferred()


func _slider_row(title: String, key: String, sample: String) -> VBoxContainer:
	var settings := _settings()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	var title_label := _label(title, 8, Color("eef6fa"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	var pct := _label("", 8, Color("9fc3d6"))
	head.add_child(pct)
	col.add_child(head)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(0, 14)
	slider.focus_mode = Control.FOCUS_ALL
	_style_slider(slider)
	slider.value = roundf(Sound.volume(settings, key) * 100.0)
	pct.text = _percent(slider.value)
	slider.value_changed.connect(func(v: float):
		_settings()[key] = v / 100.0
		pct.text = _percent(v)
		Sound.refresh())
	slider.drag_ended.connect(func(_changed: bool):
		if sample != "":
			Sound.play(sample)
		_save())
	col.add_child(slider)
	return col


func _percent(v: float) -> String:
	return tr("Off") if v <= 0.0 else "%d%%" % int(v)


func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("243447")
	track.border_color = Color("5a6988")
	track.set_border_width_all(1)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("feae34")
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := Image.create(7, 11, false, Image.FORMAT_RGBA8)
	knob.fill(Color("eef6fa"))
	for y in 11:
		knob.set_pixel(0, y, Color("181425"))
		knob.set_pixel(6, y, Color("181425"))
	for x in 7:
		knob.set_pixel(x, 0, Color("181425"))
		knob.set_pixel(x, 10, Color("181425"))
	var tex := ImageTexture.create_from_image(knob)
	slider.add_theme_icon_override("grabber", tex)
	slider.add_theme_icon_override("grabber_highlight", tex)


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return {}
	if not save.data.has("settings"):
		save.data["settings"] = {}
	return save.data.settings


func _save() -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		save.save_local()


func close() -> void:
	_save()
	queue_free()


func _center() -> void:
	_panel.reset_size()
	_panel.position = ((size - _panel.size) / 2.0).round()


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _gui_input(event: InputEvent) -> void:
	# A tap outside the panel closes it.
	if event is InputEventMouseButton and not event.pressed and not _panel.get_global_rect().has_point(event.global_position):
		close()
		accept_event()
