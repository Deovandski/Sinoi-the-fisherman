class_name GoodEnding
extends Control
## The good ending (issue #321; Deovandski, 2026-12-06): the player made it to
## 1025 A.G., the year the World Lore has Sinoi deep in debt and the loan
## sharks taking Itanema. The cast of the series bows to the player (the same
## picture as Support us), the game thanks them for doing better than Sinoi
## did in the books, tells what really happened (in Deo's words: the sharks
## took Itanema, even Forway stopped helping, and Queen Neferteri helped him),
## and asks them to spread the word. Then the game simply goes on.
##
## The Play map shows it once, on the first visit on or after the date in
## data/calendar.json ("good_ending"), and marks play.made_it.
##
##   if GoodEnding.due(save):
##       GoodEnding.mark(save)
##       get_tree().change_scene_to_file(GoodEnding.SCENE)

const SCENE := "res://scenes/good_ending.tscn"
const NEXT_SCENE := "res://scenes/play_map.tscn"
const CAST := "res://assets/credits/husbandoutworld_cast.jpg"

## The game day of the good ending (data/calendar.json "good_ending").
static func day() -> int:
	var d: Dictionary = VrakiDate.config().get("good_ending", {"year": 1025, "month": "Asa", "day": 1})
	return VrakiDate.day_of(int(d.year), str(d.month), int(d.day))


## True on the first Play map visit on or after that day, unless the game is over.
static func due(save: Dictionary) -> bool:
	var play: Dictionary = save.get("play", {})
	return int(play.get("made_it", 0)) == 0 and not bool(play.get("game_over", false)) \
		and int(play.get("day", 1)) >= day()


## Remembers that it was shown (the day it was).
static func mark(save: Dictionary) -> void:
	save.play.made_it = int(save.play.get("day", 1))
	Achievements.count(save, "made_it")   # Made It, hidden (issue #513)


func _ready() -> void:
	theme = UiTheme.build()
	Sound.music("trouble")   # every ending plays Dies Irie (issue #434)
	Sound.play("coin")
	var bg := ColorRect.new()
	bg.color = Color("10243a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 6
	scroll.offset_right = -6
	scroll.offset_top = 4
	scroll.offset_bottom = -2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(box)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL   # in the middle of a tall screen; it scrolls on a short one

	var manager := get_node_or_null("/root/SaveManager")
	var play: Dictionary = manager.data.get("play", {}) if manager != null else {}
	box.add_child(_words(tr("You made it to 1025 A.G.!"), 12, Color("ffd166")))
	box.add_child(_picture(CAST, tr("The cast of A Husband Out of This World, bowing under the title")))
	box.add_child(_words(tr("The whole cast bows to you. You did a much better job than Sinoi did in the #HusbandOutWorld series."), 8, Color("eef6fa")))
	box.add_child(_words(tr("In the books, Sinoi was deep in debt. It got so bad that the loan sharks took Itanema, his own daughter, and even Forway stopped helping him. He got lucky: Queen Neferteri helped him."), 7, Color("c0cbdc")))
	var days := int(play.get("day", 1))
	box.add_child(_words(tr_n("You kept him fishing for %d day.", "You kept him fishing for %d days.", days) % days, 7, Color("9fc3d6")))
	box.add_child(_words(tr("Keep playing as long as you like. We truly appreciate it all. Spread the word!"), 8, Color("f3e3b3")))

	var keep := Button.new()
	keep.text = tr("Keep playing")
	keep.add_theme_font_size_override("font_size", 10)
	keep.custom_minimum_size = Vector2(0, 24)
	keep.pressed.connect(go_on)
	box.add_child(keep)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 3)
	row.add_theme_constant_override("v_separation", 3)
	var share := Button.new()
	share.text = tr("Share")
	share.icon = HudIcons.icon("share")
	share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share.custom_minimum_size = Vector2(0, 20)
	share.pressed.connect(_on_share)
	row.add_child(share)
	var series := Button.new()
	series.text = tr("Read the series")
	series.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	series.custom_minimum_size = Vector2(0, 20)
	series.pressed.connect(func(): Credits.open("series"))   # a real browser tab (issue #313)
	row.add_child(series)
	box.add_child(row)
	_note = UiParts.paragraph("", 7, Color("ffe08a"))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(120, 0)
	box.add_child(_note)
	box.add_child(_gap(6))


var _note: Label


## Keep playing: back to the map (or to Debug when Debug › Story opened it, issue #322).
func go_on() -> void:
	if StoryPreview.active:
		StoryPreview.done(get_tree())
		return
	get_tree().change_scene_to_file(NEXT_SCENE)


## Back (Android or the browser) keeps playing too (issue #108).
func go_back() -> bool:
	go_on()
	return true


func _on_share() -> void:
	ShareLink.share(self, tr("Sinoi the Fisherman"), tr("I kept Sinoi out of the loan sharks' hands all the way to 1025 A.G. Can you?"), Credits.link("website"), func(t: String): _note.text = t)


func _words(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(120, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## As wide as the screen, kept in proportion, drawn smooth (it's painted art,
## as on Support us).
func _picture(path: String, alt: String) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = load(Art.find(path))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.resized.connect(func():
		var t := pic.texture
		if t != null and t.get_width() > 0:
			var h := roundf(pic.size.x * t.get_height() / float(t.get_width()))
			if absf(pic.custom_minimum_size.y - h) >= 1.0:
				pic.custom_minimum_size.y = h)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic.set_meta("alt", alt)
	return pic


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
