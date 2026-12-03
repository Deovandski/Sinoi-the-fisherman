extends Control
## AI info (issue #102; Deovandski, 2026-12-03): in short, what in the game
## is made by people and what is made with AI, then a button to the full AI
## disclosure (shown in the game since issue #109: ai_disclosure_screen.gd). The lists are the "At a glance" section of
## AI-DISCLOSURE.md, copied into data/ai_info.json by tools/sync_site.py
## (the one source; the website's AI disclosure page shows the same text).

const INFO := "res://data/ai_info.json"
## Each group's colour, in the order the disclosure lists them: people, AI.
const COLORS := [Color("63c74d"), Color("feae34")]


func _ready() -> void:
	theme = UiTheme.build()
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
	title.text = tr("AI info")
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	top.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 6
	scroll.offset_right = -6
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	scroll.add_child(box)

	box.add_child(_text(tr("This game is made by people, with help from an AI assistant, Claude (by Anthropic). In short:"), 8, Color("eef6fa")))
	var groups := groups()
	for i in groups.size():
		var color: Color = COLORS[mini(i, COLORS.size() - 1)]
		box.add_child(_gap(3))
		box.add_child(_text(tr(str(groups[i].get("title", ""))), 9, color))
		for item in groups[i].get("items", []):
			box.add_child(_bullet(tr(str(item)), color))
	box.add_child(_gap(6))
	var full := Button.new()
	full.text = tr("Read the full AI disclosure")
	full.custom_minimum_size = Vector2(0, 22)
	# Inside the game (issue #109): back comes back here.
	full.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ai_disclosure.tscn"))
	box.add_child(full)
	box.add_child(_gap(6))


## The groups from data/ai_info.json: [{"title", "items": [...]}].
static func groups() -> Array:
	var file := FileAccess.open(INFO, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	return parsed.get("groups", []) if typeof(parsed) == TYPE_DICTIONARY else []


func _bullet(text: String, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var dot := ColorRect.new()
	dot.color = color
	dot.custom_minimum_size = Vector2(3, 3)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var holder := MarginContainer.new()
	holder.add_theme_constant_override("margin_top", 5)
	holder.add_child(dot)
	row.add_child(holder)
	var l := _text(text, 8, Color("d7e6ec"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	return row


func _text(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(100, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
