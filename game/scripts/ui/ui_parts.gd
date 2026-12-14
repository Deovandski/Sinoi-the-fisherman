class_name UiParts
extends RefCounted
## Small UI pieces shared by the screens.
##
## Text comes in three kinds (issue #346), each made here, so every language
## fits on the narrowest phone (tests/text_fit.tscn checks it):
## - Paragraph (`paragraph`): descriptions, hints, notices. Always wraps at the
##   width it's given; never sets a width of its own.
## - Line (`line`, a FitLabel): titles, headers, status lines. Shrinks a font
##   size at a time (never below 6), then wraps to a second line.
## - Button (`button`, `small_button`, `back_button`, a FitButton): one line
##   when there's room; otherwise the caption wraps and the button grows taller.
## Never cut text (clip_text) or end it in "...". Two or more buttons side by
## side go in a `flow_row`, which wraps onto a second line when they don't fit.
## Money in text: Money.text() and Money.button(), which wrap the same way.


## Paragraph: wraps at the width its container gives it.
static func paragraph(text: String, size := 7, color := Color("c9dbe4")) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Line: shrinks, then wraps (FitLabel). Fills its row's spare width.
static func line(text: String, size := 8, color := Color("eef6fa")) -> FitLabel:
	return FitLabel.new(text, size, color)


## Button: one line when there's room, wraps and grows taller when there isn't.
static func button(label: String, action: Callable, size := 8) -> FitButton:
	var b := FitButton.new(label, size)
	b.pressed.connect(action)
	return b


static func small_button(label: String, action: Callable) -> FitButton:
	return button(label, action, 7)


## A row of buttons (or chips) that wraps onto a second line when they don't
## fit, instead of pushing past the screen's edge.
static func flow_row(gap := 3, centred := false) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", gap)
	row.add_theme_constant_override("v_separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if centred:
		row.alignment = FlowContainer.ALIGNMENT_CENTER
	return row


## A small button that steps through the seasons (Debug screens, issue
## #173): shows the season's icon and name, and calls `changed(season)`.
static func season_button(start: String, changed: Callable) -> Button:
	var b := FitButton.new("", 7)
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


## A button that steps through the mini-games' looks (issue #576), for the
## Debug test screens: its text is the look's name.
static func look_button(start: String, changed: Callable) -> Button:
	var b := FitButton.new("", 7)
	var ids: Array = Styles.of_kind(Styles.MINIGAMES).map(func(s): return str(s.id))
	var show := func(id: String) -> void:
		b.set_meta("look", id)
		b.text = TranslationServer.translate(str(Styles.find(id).get("name", id)))
	show.call(start if ids.has(start) else Styles.LCD)
	b.pressed.connect(func() -> void:
		var next: String = ids[(ids.find(str(b.get_meta("look"))) + 1) % ids.size()]
		show.call(next)
		changed.call(next))
	return b


## A screen's back button ("< Home", "< Map", "< Back"). It's in the
## "back_button" group, so Android's back and the browser's back press it
## (BackNav, issue #108).
static func back_button(label: String, action: Callable) -> FitButton:
	var b := small_button(label, action)
	b.add_to_group("back_button")
	return b


## A drop-down listing `names`; `on_pick` gets the chosen index.
static func picker(names: PackedStringArray, on_pick: Callable, icons: Array = []) -> OptionButton:
	var p := OptionButton.new()
	p.focus_mode = Control.FOCUS_NONE
	p.fit_to_longest_item = false
	# A long name wraps onto two lines (issue #346), never cut.
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in names.size():
		if i < icons.size() and icons[i] != null:   # a light in front of the name (issue #409)
			p.add_icon_item(icons[i], names[i])
		else:
			p.add_item(names[i])
	p.item_selected.connect(on_pick)
	return p


## A small Line (7), filled in later: `l.text = ...`.
## A small gold dot for the top right corner of a button: something new
## behind it (the Journal's quests, #723). Add it as the button's child.
static func news_dot() -> Control:
	var dot := ColorRect.new()
	dot.color = Color("ffd166")
	dot.custom_minimum_size = Vector2(3, 3)
	dot.size = Vector2(3, 3)
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -4
	dot.offset_right = -1
	dot.offset_top = 1
	dot.offset_bottom = 4
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


static func small_label(color := Color("c9dbe4")) -> FitLabel:
	return line("", 7, color)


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
	row.add_child(stats)
	row.add_child(small_button(TranslationServer.translate("Copy"), on_copy))
	return stats


## An icon with a word under it, as one button: the map's place buttons
## (Market, Sleep, Embassy; issues #186, #282) and the road's night choices
## (issue #316). `under` is an optional line below the word (a price). The
## caller adds its own hold-to-explain.
##
##   row.add_child(UiParts.icon_tile(HudIcons.icon("inn"), tr("Sleep"), tr("Inn"), func(): ...))
static func icon_tile(icon: Texture2D, caption: String, tooltip: String, action: Callable, under: Control = null) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(24, 26 if under == null else 34)
	var inside := VBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 0)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(pic)
	# The caption shrinks, then wraps to two lines (issue #346); the tile
	# grows to fit it, and its row gives every tile the same height.
	var word := line(caption, 6, Color("eef6fa"))
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(word)
	if under != null:
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inside.add_child(under)
	b.add_child(inside)
	var base := b.custom_minimum_size
	var grow := func() -> void:
		if is_instance_valid(b) and is_instance_valid(inside):
			var need := inside.get_combined_minimum_size()
			b.custom_minimum_size = Vector2(maxf(base.x, need.x + 2.0), maxf(base.y, need.y + 2.0))
	inside.minimum_size_changed.connect(grow)
	word.minimum_size_changed.connect(grow)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tooltip
	b.pressed.connect(action)
	return b
