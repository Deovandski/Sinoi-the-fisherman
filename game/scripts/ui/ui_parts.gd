class_name UiParts
extends RefCounted
## Small placeholder UI pieces shared by the test screens.

static func small_button(label: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.add_theme_font_size_override("font_size", 7)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


## A small button that steps through the seasons (Debug screens, issue
## #173): shows the season's icon and name, and calls `changed(season)`.
static func season_button(start: String, changed: Callable) -> Button:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 7)
	b.focus_mode = Control.FOCUS_NONE
	var show := func(season: String) -> void:
		b.set_meta("season", season)
		b.text = Seasons.label(season)
		b.icon = Seasons.icon(season)
	show.call(start if start in Seasons.ALL else "summer")
	b.pressed.connect(func() -> void:
		var i := Seasons.ALL.find(str(b.get_meta("season")))
		var next: String = Seasons.ALL[(i + 1) % Seasons.ALL.size()]
		show.call(next)
		changed.call(next))
	return b


## A screen's back button ("< Home", "< Map", "< Back"). It's in the
## "back_button" group, so Android's back and the browser's back press it
## (BackNav, issue #108).
static func back_button(label: String, action: Callable) -> Button:
	var b := small_button(label, action)
	b.add_to_group("back_button")
	return b


## A drop-down listing `names`; `on_pick` gets the chosen index.
static func picker(names: PackedStringArray, on_pick: Callable) -> OptionButton:
	var p := OptionButton.new()
	p.focus_mode = Control.FOCUS_NONE
	p.fit_to_longest_item = false
	p.clip_text = true
	for n in names:
		p.add_item(n)
	p.item_selected.connect(on_pick)
	return p


static func small_label(color := Color("c9dbe4")) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", color)
	return l


## The row under the picker: Back, a stats label (returned) and Copy.
static func status_row(parent: Control, y: float, on_copy: Callable) -> Label:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = y
	row.offset_bottom = y + 13
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	row.add_child(back_button(TranslationServer.translate("< Back"), func(): parent.get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	var stats := small_label()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.clip_text = true
	row.add_child(stats)
	row.add_child(small_button(TranslationServer.translate("Copy"), on_copy))
	return stats
