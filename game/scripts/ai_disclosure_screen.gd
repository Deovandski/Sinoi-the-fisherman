extends Control
## The full AI disclosure, inside the game (issue #109; Deovandski,
## 2026-12-03): opened from AI info, so reading it never leaves the game and
## back returns to AI info. The text is all of AI-DISCLOSURE.md, copied into
## data/ai_info.json ("full") by tools/sync_site.py (the one source; the
## website's ai.html shows the same). The website page is an extra link at
## the end.

const BACK_TO := "res://scenes/ai_info.tscn"
const STYLE := {
	"h1": [12, Color("f3e3b3")],
	"h2": [10, Color("f3e3b3")],
	"h3": [9, Color("9fc3d6")],
	"p": [8, Color("d7e6ec")],
	"li": [8, Color("d7e6ec")],
	"quote": [7, Color("c0cbdc")],
}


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
	top.add_child(UiParts.back_button(tr("< AI info"), func(): get_tree().change_scene_to_file(BACK_TO)))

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

	for block in blocks():
		var kind := str(block.get("t", "p"))
		if kind in ["h2", "h3"]:
			box.add_child(_gap(4))
		box.add_child(_block(kind, tr(str(block.get("s", "")))))
	box.add_child(_gap(6))
	var web := Button.new()
	web.text = tr("Open it on the website")
	web.add_theme_font_size_override("font_size", 8)
	web.pressed.connect(func(): OS.shell_open(Credits.link("ai")))
	box.add_child(web)
	box.add_child(_gap(6))


## The disclosure's blocks from data/ai_info.json: [{"t": kind, "s": words}].
static func blocks() -> Array:
	var file := FileAccess.open("res://data/ai_info.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	return parsed.get("full", []) if typeof(parsed) == TYPE_DICTIONARY else []


func _block(kind: String, text: String) -> Control:
	var style: Array = STYLE.get(kind, STYLE["p"])
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(100, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", int(style[0]))
	l.add_theme_color_override("font_color", style[1])
	if kind == "li" or kind == "quote":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var mark := ColorRect.new()
		mark.color = Color("feae34") if kind == "li" else Color("5a6988")
		mark.custom_minimum_size = Vector2(3, 3) if kind == "li" else Vector2(2, 0)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if kind == "li" else Control.SIZE_FILL
		var holder := MarginContainer.new()
		holder.add_theme_constant_override("margin_top", 5 if kind == "li" else 0)
		holder.add_child(mark)
		row.add_child(holder)
		row.add_child(l)
		return row
	return l


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
