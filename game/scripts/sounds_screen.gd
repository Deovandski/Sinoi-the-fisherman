extends Control
## Debug › Sounds (issue #74): every music track and sound effect in the
## game, like Debug › Assets for the art. Tap one to hear it; a track loops
## until you tap it again (or another). The fight box's own blips (made in
## code, scripts/fight/blip.gd) are at the end. The lists come from the
## sound folders, so new sounds show up by themselves.

var _list: VBoxContainer
var _note: Label
var _blips := {}
var _blip_player: AudioStreamPlayer
var _playing := ""
var _lights: StatusLights


func _ready() -> void:
	theme = UiTheme.build()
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
	top.add_child(UiParts.back_button(tr("< Back"), _back))
	var title := Label.new()
	title.text = tr("Sounds")
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	top.add_child(title)
	# The note and the list share a column, so a note that wraps further in
	# another language pushes the list down (issue #28); the note keeps clear
	# of the status lights on the right.
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 4
	column.offset_right = -4
	column.offset_top = 17
	column.offset_bottom = -4
	column.add_theme_constant_override("separation", 3)
	add_child(column)
	var note_box := MarginContainer.new()
	# The lights are on the right, or on the left in a right-to-left language.
	note_box.add_theme_constant_override("margin_left" if is_layout_rtl() else "margin_right", 74)
	column.add_child(note_box)
	_note = UiParts.small_label(Color("9fc3d6"))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_box.add_child(_note)
	# The last sound played: AI / Illustrator WIP / Done! (issue #75).
	_lights = StatusLights.new()
	_lights.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lights.offset_left = -74
	_lights.offset_right = -2
	_lights.offset_top = 2
	_lights.offset_bottom = 31
	add_child(_lights)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	_blip_player = AudioStreamPlayer.new()
	_blip_player.bus = Sound.bus(Sound.SFX_BUS)
	add_child(_blip_player)
	_blips = Blip.build_all()
	Sound.stop_music()

	_heading(tr("Music (loops)"))
	for name in Sound.names("music"):
		_row(name, "music")
	_heading(tr("Sound effects"))
	for name in Sound.names("sfx"):
		_row(name, "sfx")
	_heading(tr("Fight box (made in code)"))
	for name in _blips:
		_row(name, "blip")
	var keys := []
	for name in Sound.names("music"):
		keys.append("music/" + name)
	for name in Sound.names("sfx"):
		keys.append("sfx/" + name)
	for name in _blips:
		keys.append("blip/" + name)
	var c := AssetStatus.counts(keys)
	_note.text = tr("Tap to listen. AI %d · WIP %d · Done %d") % [c.ai, c.wip, c.done]


func _heading(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("feae34"))
	_list.add_child(l)


func _row(name: String, kind: String) -> void:
	var b := Button.new()
	b.text = name.replace("_", " ").capitalize()
	if kind == "music" and MusicCatalog.all().has(name):
		b.text = MusicCatalog.title_of(name)   # Deo's titles (music.json)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 8)
	b.set_meta("kind", kind)
	b.set_meta("sound", name)
	b.pressed.connect(_on_row.bind(b))
	var led := StatusLights.new(AssetStatus.state(_key(kind, name)), true)
	led.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	led.offset_left = -12
	led.offset_top = -4
	b.add_child(led)
	_list.add_child(b)


func _key(kind: String, name: String) -> String:
	return ("blip/" if kind == "blip" else kind + "/") + name


func _on_row(b: Button) -> void:
	var kind := str(b.get_meta("kind"))
	var name := str(b.get_meta("sound"))
	_lights.state = AssetStatus.state(_key(kind, name))
	match kind:
		"music":
			if _playing == name:
				Sound.stop_music()
				_playing = ""
				_note.text = tr("Stopped.")
			else:
				Sound.music(name)
				_playing = name
				_note.text = tr("Playing %s (loops)") % b.text
		"sfx":
			Sound.play(name)
			_note.text = tr("Played %s") % b.text
		"blip":
			_blip_player.stream = _blips[name]
			_blip_player.play()
			_note.text = tr("Played %s") % b.text


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/debug.tscn")
