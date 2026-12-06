extends Control
## Support us (issue #96; Deovandski, 2026-12-03): a screen of its own,
## opened from the home screen. Two sections, in Deovandski's words
## (data/credits.json, support_screen), the series first (issue #104):
## - the #HusbandOutWorld cast, where to read the series for free, the
##   eBooks on Amazon, and spreading the word;
## - his photo on the throne, who brings you the game, and links to
##   deovandski.com and Wizard Deo Solutions.
## The two pictures are photos and painted art, not pixel art, so they're
## drawn smooth (linear filtering) at the screen's full resolution.

const THRONE := "res://assets/credits/deovandski_throne.jpg"
const CAST := "res://assets/credits/husbandoutworld_cast.jpg"

var _box: VBoxContainer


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
	title.text = tr("Support us")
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
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_box)

	# The series first (Deovandski, 2026-12-03: "so it's not as self-aggrandizing").
	_box.add_child(_picture(CAST, tr("The cast of A Husband Out of This World, bowing under the title")))
	_box.add_child(_words(tr(Credits.support_screen("series"))))
	_box.add_child(_links([[tr("Read it free"), "series"], [tr("eBooks on Amazon"), "amazon"]]))
	_box.add_child(_rule())
	# Then who brings you the game.
	_box.add_child(_picture(THRONE, tr("Deovandski on a throne, in a yellow dragon robe, between two attendants in blue")))
	_box.add_child(_words(tr(Credits.support_screen("maker"))))
	_box.add_child(_links([[tr("deovandski.com"), "deovandski"], [tr("Wizard Deo Solutions"), "wizard_deo"]]))
	_box.add_child(_gap(8))


## A picture as wide as the screen, kept in proportion and drawn smooth.
func _picture(path: String, alt: String) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = load(path)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# As tall as the width needs: set whenever the screen's width is known.
	pic.resized.connect(func():
		var t := pic.texture
		if t != null and t.get_width() > 0:
			var h := roundf(pic.size.x * t.get_height() / float(t.get_width()))
			if absf(pic.custom_minimum_size.y - h) >= 1.0:
				pic.custom_minimum_size.y = h)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic.tooltip_text = alt
	pic.set_meta("alt", alt)
	return pic


func _words(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("eef6fa"))
	return l


## A row of link buttons: [[label, link name in credits.json], ...]. On a
## narrow screen (180 px wide, as on smaller phones) the buttons wrap onto
## their own lines instead of pushing the page wider than the screen (#194).
func _links(pairs: Array) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 3)
	row.add_theme_constant_override("v_separation", 3)
	for pair in pairs:
		var b := Button.new()
		b.text = str(pair[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 20)
		var url := Credits.link(str(pair[1]))
		b.pressed.connect(func(): Credits.open_url(url))
		row.add_child(b)
	return row


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color("2c4a66")
	r.custom_minimum_size = Vector2(0, 1)
	return r


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
