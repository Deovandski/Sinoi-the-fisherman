extends Control
## Support us (issue #96; Deovandski, 2026-12-03): a screen of its own,
## opened from the home screen. Three sections, in Deovandski's words
## (data/credits.json, support_screen), the series first (issue #104):
## - the #HusbandOutWorld cast, where to read the series for free, the
##   eBooks on Amazon, and spreading the word;
## - the game's own website: technical information, the open-source code
##   and the AI disclosure (issue #331; it replaced the home screen's GitHub,
##   Website and AI info buttons), under the game's menu art;
## - his photo on the throne, who brings you the game, and links to
##   his personal website and Wizard Deo Solutions.
## A carousel, one section a page (issue #572; Deovandski: "a carousel style
## on the support us page instead of the current scroll"): ‹ › and dots,
## swipe, L2/R2. Each picture is cut to 16:9 and takes most of the width. The cast and the throne
## are painted art and a photo, and the menu art is shrunk, so all three are
## drawn smooth (linear filtering).

const THRONE := "res://assets/credits/deovandski_throne.jpg"
const CAST := "res://assets/credits/husbandoutworld_cast.jpg"
## The main menu's sky, series logo and title, captured at 4x and cut to the
## top 16:9 (issue #331: "crop it to upper top").
const MENU := "res://assets/credits/sinoi_menu.png"
## How wide the pictures are, as a share of the page.
const PICTURE_SHARE := 0.9

var _carousel: Carousel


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
	var title := UiParts.line(tr("Support us"), 9, Color("f3e3b3"))
	top.add_child(title)

	_carousel = Carousel.new()
	_carousel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_carousel.offset_left = 2
	_carousel.offset_right = -2
	_carousel.offset_top = 18
	_carousel.offset_bottom = -3
	TapSize.under_bar(_carousel)
	add_child(_carousel)

	# The series first (Deovandski, 2026-12-03: "so it's not as self-aggrandizing").
	# Each picture is cut to 16:9; the number says where the cut sits (0 the top, 1 the bottom).
	_carousel.add_page(_page(_picture(CAST, tr("The cast of A Husband Out of This World, bowing under the title"), 0.35),
		tr(Credits.support_screen("series")), [[tr("Read it free"), "series"], [tr("eBooks on Amazon"), "amazon"]]))
	# Then the game's own website (issue #331).
	_carousel.add_page(_page(_picture(MENU, tr("The game's main menu: the A Husband Out of This World logo over a sunset sky, and the title Sinoi the Fisherman"), 0.0),
		tr(Credits.support_screen("website")), [[tr("Visit the website"), "website"]]))
	# Then who brings you the game.
	_carousel.add_page(_page(_picture(THRONE, tr("Deovandski on a throne, in a yellow dragon robe, between two attendants in blue"), 0.4),
		tr(Credits.support_screen("maker")), [[tr("Personal Website"), "deovandski"], [tr("Wizard Deo Solutions"), "wizard_deo"]]))


## One page: the picture, the words and the links, in the middle of the page.
## On a wide screen the picture is beside the words (white paper chapter 16).
func _page(picture: Control, words: String, links: Array) -> BoxContainer:
	var page := BoxContainer.new()
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 4)
	page.add_child(picture)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 4)
	column.add_child(_words(words))
	column.add_child(_links(links))
	page.add_child(column)
	page.vertical = not ScreenFit.landscape(get_viewport_rect().size)
	resized.connect(func(): page.vertical = not ScreenFit.landscape(size))
	return page


## A controller starts on the open page's first link; L2 and R2 turn the pages.
func pad_first() -> Control:
	for row in _carousel.page().find_children("*", "HFlowContainer", true, false):
		return row.get_child(0)
	return null


## A picture cut to 16:9 (`at`: where the cut sits, 0 the top, 1 the bottom),
## PICTURE_SHARE of the column wide, in the middle, drawn smooth.
func _picture(path: String, alt: String, at: float) -> TextureRect:
	var source: Texture2D = load(Art.find(path))
	var w := float(source.get_width())
	var h := minf(float(source.get_height()), roundf(w * 9.0 / 16.0))
	var cut := AtlasTexture.new()
	cut.atlas = source
	cut.region = Rect2(0, roundf((source.get_height() - h) * clampf(at, 0.0, 1.0)), w, h)
	var pic := TextureRect.new()
	pic.texture = cut
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# As tall as 16:9 of PICTURE_SHARE of the width: set whenever the width is
	# known. The page's width, not the picture's: the scroll bar takes some of
	# the picture's, so on some window sizes a picture just too tall for the
	# page shrank, lost the bar, grew again, and froze the game.
	pic.resized.connect(func():
		var page := pic.get_parent().get_parent() as Control
		var share := PICTURE_SHARE if (pic.get_parent() as BoxContainer).vertical else 0.5
		var tall := roundf(page.size.x * share * 9.0 / 16.0)
		if absf(pic.custom_minimum_size.y - tall) >= 1.0:
			pic.custom_minimum_size.y = tall)
	pic.set_meta("alt", alt)
	return pic


func _words(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_constant_override("line_spacing", -3)   # the font's own gap is generous; tighter fits one screen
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
		b.custom_minimum_size = Vector2(0, 16)
		b.add_theme_font_size_override("font_size", 7)
		var url := Credits.from_app(Credits.link(str(pair[1])))   # the game's own site knows it's from the game (#354)
		b.pressed.connect(func(): Credits.open_url(url))
		row.add_child(b)
	return row
