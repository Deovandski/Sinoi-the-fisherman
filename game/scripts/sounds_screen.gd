class_name SoundsScreen
extends Control
## Debug › Music and Debug › Sound effects (issues #74, #249): every music
## track, or every sound effect (with the fight box's own blips, made in code
## in scripts/fight/blip.gd, at the end), like Debug › Assets for the art.
## Tap one to hear it; a track loops until you tap it again (or another). The
## lists come from the sound folders, so new sounds show up by themselves.
## Each view names its lights its own way: music is AI / Deo Review / Suno
## (AI), sound effects AI / Deo Review / TBD (Deo, 2026-12-04).
##
##   SoundsScreen.open(self, "sfx")      # "music" or "sfx"

## Which view the next opening shows.
static var view := "music"

var _list: VBoxContainer
var _note: Label
var _blips := {}
var _blip_player: AudioStreamPlayer
var _playing := ""
var _lights: StatusLights


## What a view lists, in order: [[kind, name], ...]. Music lists the
## tracks; sound effects list the effects, then the fight box's blips.
static func sounds_of(which: String, blips: Array) -> Array:
	var out := []
	if which != "sfx":
		for name in Sound.names("music"):
			out.append(["music", name])
		return out
	for name in Sound.names("sfx"):
		out.append(["sfx", name])
	for name in blips:
		out.append(["blip", name])
	return out


static func open(from: Node, which: String) -> void:
	view = which
	from.get_tree().change_scene_to_file("res://scenes/sounds.tscn")


func _ready() -> void:
	theme = UiTheme.build()
	var music := view != "sfx"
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
	var title := UiParts.line(tr("Music") if music else tr("Sound effects"), 10, Color("f3e3b3"))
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
	_note = UiParts.paragraph("", 7, Color("9fc3d6"))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_box.add_child(_note)
	# The last sound played (issue #75), its rows named for this view.
	_lights = StatusLights.new()
	_lights.labels = StatusLights.music_labels() if music else StatusLights.sfx_labels()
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

	var keys := []
	var kind := ""
	for entry in sounds_of(view, _blips.keys()):
		if entry[0] != kind:
			kind = entry[0]
			_heading({"music": tr("Music (loops)"), "sfx": tr("Sound effects"), "blip": tr("Fight box (made in code)")}[kind])
		_row(entry[1], kind)
		keys.append(_key(kind, entry[1]))
	if view != "sfx":
		_groups()
	var c := AssetStatus.counts(keys)
	var names := _lights.labels
	_note.text = tr("Tap to listen. %s %d · %s %d · %s %d") % [names.ai, c.ai, names.wip, c.wip, names.done, c.done]


## After every track, each music group and the tracks that play in it (issue
## #419): the main menu, the map and menus, day and night fishing, the inn
## and the road (one group, #485), and any narrower group in music.json (a place or season), then
## the "anywhere" tracks. Tracks a group gets from "anywhere" are marked so.
## Last, in red, the tracks no group plays (issue #428).
func _groups() -> void:
	_heading(tr("Music groups"))
	var names := {
		"title": tr("Main menu"), "world": tr("Map and menus"), "day": tr("Day fishing"),
		"night": tr("Night fishing"), "inn": tr("Inn and road"), "trouble": tr("Itanema and the endings"),
		"any": tr("Anywhere but the main menu"),
	}
	var groups: Array = MusicCatalog.VIBES.duplicate()
	var narrow := []
	for t in MusicCatalog.all():
		for v in MusicCatalog.data().tracks[t].get("vibes", []):
			if not groups.has(v) and not narrow.has(v) and v != MusicCatalog.ANYWHERE:
				narrow.append(v)
	narrow.sort()
	groups.append_array(narrow)
	groups.append(MusicCatalog.ANYWHERE)
	var anywhere := MusicCatalog.tagged(MusicCatalog.ANYWHERE)
	for g in groups:
		var label := str(names.get(g, g))
		_list.add_child(UiParts.line("%s (%s)" % [label, g], 8, Color("f3e3b3")))
		var list := MusicCatalog.tagged(g) if g == MusicCatalog.ANYWHERE else MusicCatalog.tracks(g)
		if list.is_empty():
			_list.add_child(UiParts.line("  " + tr("(none)"), 7, Color("8b9bb4")))
		for t in list:
			var line := "  " + MusicCatalog.title_of(t)
			if g != MusicCatalog.ANYWHERE and anywhere.has(t) and not MusicCatalog.tagged(g).has(t):
				line += " " + tr("(anywhere)")
			_list.add_child(UiParts.line(line, 7, Color("c0cbdc")))
	# In red: tracks no screen plays, so each one gets a group (issue #428).
	var red := Color("e43b44")
	_list.add_child(UiParts.line(tr("Not used anywhere"), 8, red))
	var unused := MusicCatalog.unused()
	if unused.is_empty():
		_list.add_child(UiParts.line("  " + tr("(none)"), 7, Color("8b9bb4")))
	for t in unused:
		_list.add_child(UiParts.line("  " + MusicCatalog.title_of(t), 7, red))


func _heading(text: String) -> void:
	var l := UiParts.line(text, 8, Color("feae34"))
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
