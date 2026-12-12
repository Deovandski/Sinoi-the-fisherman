class_name SettingsPanel
extends OverlayPanel
## Settings (issue #91): the Music and Sound effects volumes, as sliders
## from 0 (off) to 100%, links to the soundtrack (issue #421), the language and
## the Battery saver (issue #451), Controls (issue #528) and Report issue (issue #475). Opened by the gear (SettingsGear). Changes are heard
## at once and saved when a slider is let go and when the panel closes.
## Tap outside the panel, or Done, to close.
##
##   SettingsPanel.show_for(some_control)


static func show_for(from: Node) -> SettingsPanel:
	return OverlayPanel.open(SettingsPanel.new(), from) as SettingsPanel


func build() -> void:
	super.build()
	# The title, with an X at the top right that closes Settings (issue #570;
	# Deovandski: "remove the done button in the bottom and have a X on the top
	# right of the panel"). A controller shows B on it (issue #537).
	var head := HBoxContainer.new()
	var title := label(tr("Settings"), 10, Color("f3e3b3"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Button.new()
	x.text = "X"
	x.tooltip_text = tr("Close")
	x.add_theme_font_size_override("font_size", 7)
	x.custom_minimum_size = Vector2(12, 11)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(close)
	x.add_to_group("close_button")
	head.add_child(x)
	pin_header(head)   # stays at the top while the rest scrolls
	box.add_child(_slider_row(tr("Music"), "music_volume", ""))
	box.add_child(_slider_row(tr("Sound effects"), "sounds_volume", "coin"))
	box.add_child(_soundtrack_row())
	box.add_child(_language_row())
	box.add_child(_battery_row())
	box.add_child(_controls_row())
	box.add_child(_hold_row())
	box.add_child(_report_row())
	# Quit game (issues #558, #569; Deovandski: "Move Quit Game under the
	# settings menu"): computers only. Android has its own way out, and a web
	# page can't close itself.
	if shows_quit(OS.has_feature("pc"), OS.has_feature("web")):
		box.add_child(UiParts.small_button(tr("Quit game"), quit_game))


func _slider_row(title: String, key: String, sample: String) -> VBoxContainer:
	var settings := _settings()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	var title_label := label(title, 8, Color("eef6fa"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	var pct := label("", 8, Color("9fc3d6"))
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


## The soundtrack (issue #421): Deovandski's playlists of every song in the
## game, on YouTube and on Suno. Each opens in a new browser tab.
func _soundtrack_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.add_child(label(tr("The soundtrack"), 8, Color("eef6fa")))
	var row := UiParts.flow_row()
	# The sites' own names: the heading says what they hold, and names aren't translated.
	row.add_child(UiParts.small_button("YouTube", func(): Credits.open("soundtrack_youtube")))
	row.add_child(UiParts.small_button("Suno", func(): Credits.open("soundtrack_suno")))
	col.add_child(row)
	return col


## The game's language (issue #212): the device's, or one of the series'
## languages, each by its own name. Picking one saves it and redraws the
## screen in it.
func _language_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	# In another language the English word follows, so a player who picked a
	# language they can't read can still find the way back.
	var title := tr("Language")
	if title != "Language":
		title += " · Language"
	col.add_child(label(title, 8, Color("eef6fa")))
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(0, 16)
	pick.add_item(tr("Device language"))
	pick.set_item_metadata(0, "")
	var langs := get_node_or_null("/root/Languages")
	var chosen: String = langs.chosen_code() if langs != null else ""
	for code in Languages.LIST:
		pick.add_item(str(Languages.LIST[code][1]))
		var i := pick.item_count - 1
		pick.set_item_metadata(i, code)
		if code == chosen:
			pick.select(i)
	if chosen == "":
		pick.select(0)
	pick.item_selected.connect(func(i: int):
		var code := str(pick.get_item_metadata(i))
		close()
		if langs != null:
			langs.choose(code))
	col.add_child(pick)
	# Asking for another language (issue #28): the issue that collects them.
	var ask := UiParts.small_button(tr("Want a language added?"), func(): Credits.open("languages"))
	ask.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(ask)
	return col


## Battery saver (issue #451): off by default; on, the game draws at most
## 60 frames a second. The button says which, and pressing it switches.
func _battery_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	var title := label(tr("Battery saver"), 8, Color("eef6fa"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var flip := FitButton.new("", 7)
	flip.toggle_mode = true
	flip.button_pressed = BatterySaver.is_on(_settings())
	flip.text = _on_off(flip.button_pressed)
	flip.toggled.connect(func(on: bool):
		_settings()["battery_saver"] = on
		flip.text = _on_off(on)
		BatterySaver.apply(_settings())
		_save())
	head.add_child(flip)
	col.add_child(head)
	col.add_child(label(tr("At most %d frames a second. Uses less battery, looks the same.") % BatterySaver.FPS, 7, Color("9fc3d6"), true))
	return col


## Controls (issue #528): remap the controller and the keys.
func _controls_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var b := UiParts.small_button(tr("Controls"), func():
		var from := get_parent()
		close()
		ControlsPanel.show_for(from))
	b.icon = HudIcons.icon("gamepad")
	col.add_child(b)
	col.add_child(label(tr("Change the controller's buttons and the keys."), 7, Color("9fc3d6"), true))
	return col


## Hold to play (issue #541; like Dave the Diver's Automate button tapping):
## in some games, holding a finger down plays the tiring part.
func _hold_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var pad := get_node("/root/PadInput")
	var flip := UiParts.small_button("", func(): pass)
	flip.toggle_mode = true
	flip.set_pressed_no_signal(bool(pad.hold_to_play))
	var show := func(on: bool) -> void:
		flip.text = tr("Hold to play: %s") % (tr("On") if on else tr("Off"))
	show.call(bool(pad.hold_to_play))
	flip.toggled.connect(func(on: bool):
		pad.set_hold_to_play(on)
		Sound.play("ui_tap")
		show.call(on))
	col.add_child(flip)
	col.add_child(label(tr("Shake and follow games play by holding a finger down."), 7, Color("9fc3d6"), true))
	return col


## Report issue (issue #475): a title, a description and what the game adds
## for debugging, sent as a GitHub issue the player posts from the browser.
func _report_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.add_child(UiParts.small_button(tr("Report issue"), func():
		var from := get_parent()
		close()
		ReportPanel.show_for(from)))
	col.add_child(label(tr("Something wrong? Tell us, and the game adds what we need to fix it."), 7, Color("9fc3d6"), true))
	return col


## Quit game shows on a computer build (Steam, Linux, Windows, macOS), not on
## a phone or the web.
static func shows_quit(pc: bool, web: bool) -> bool:
	return pc and not web


## Saves (as closing the window does) and quits.
func quit_game() -> void:
	Sound.play("ui_tap")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()


func _on_off(on: bool) -> String:
	return tr("On") if on else tr("Off")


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
	super.close()
