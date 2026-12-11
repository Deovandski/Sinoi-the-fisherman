class_name ButtonText
extends RichTextLabel
## Words with the controller's buttons in them (issue #539; white paper
## chapter 15): `{btn:name}` in the text is drawn as that button's glyph,
## inline, so the sentence wraps like any other ("Hold [L1] to …"). The name
## is anything ButtonGlyph.named() knows: an action ("ui_accept",
## "finger_1"…), "move", "tabs", "stick1", "stick2", "dpad", "lstick",
## "rstick". The glyphs follow the button style, remapping and Swap the
## sticks, and redraw when those change.
##
##   box.add_child(ButtonText.new(tr("In a fight, finger 1 moves with {btn:stick1}."), 7, Color("9fc3d6")))
##
## Translations keep every {btn:…} token as it is (`game_i18n.py apply`
## refuses one that doesn't), and may move them to where their sentence
## needs them. Use it for words meant for controller players; a touch player
## sees the same glyphs.

const TOKEN := "\\{btn:([a-z_0-9]+)\\}"

var source := ""
var font_size := 8
var color := Color("eef6fa")

static var _regex: RegEx


func _init(p_text := "", p_font_size := 8, p_color := Color("eef6fa")) -> void:
	source = p_text
	font_size = p_font_size
	color = p_color
	bbcode_enabled = false
	fit_content = true
	scroll_active = false
	selection_enabled = false
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("normal_font_size", p_font_size)
	add_theme_color_override("default_color", p_color)
	_build()


func _ready() -> void:
	var pad := get_node_or_null("/root/PadInput")
	if pad != null:
		pad.glyphs_changed.connect(_build)


## Shows other words.
func set_source(p_text: String) -> void:
	source = p_text
	_build()


## The text split into words and glyph names: ["Hold ", ["btn", "ui_accept"], "."].
static func parts(text: String) -> Array:
	if _regex == null:
		_regex = RegEx.create_from_string(TOKEN)
	var out := []
	var at := 0
	for m in _regex.search_all(text):
		if m.get_start() > at:
			out.append(text.substr(at, m.get_start() - at))
		out.append(["btn", m.get_string(1)])
		at = m.get_end()
	if at < text.length():
		out.append(text.substr(at))
	return out


func _build() -> void:
	clear()
	for part in parts(source):
		if part is String:
			add_text(part)
			continue
		var glyphs := ButtonGlyph.named(str(part[1]))
		if glyphs.is_empty():
			add_text("?")   # a name nothing draws: shown, not hidden, so it gets fixed
			continue
		for i in glyphs.size():
			var g: Texture2D = glyphs[i]
			add_image(g, g.get_width(), g.get_height(), Color.WHITE, INLINE_ALIGNMENT_CENTER)
	_fit_width()


## Narrowest it may get: its widest word or glyph, so it never breaks a word.
func _fit_width() -> void:
	var font := get_theme_font("normal_font")
	if font == null:
		return
	var plain := ""
	var w := 0.0
	for part in parts(source):
		if part is String:
			plain += part
		else:
			plain += " "
			for g in ButtonGlyph.named(str(part[1])):
				w = maxf(w, (g as Texture2D).get_width())
	w = maxf(w, FitLabel.widest_word(plain, font, font_size))
	custom_minimum_size.x = ceilf(w)
