extends Control
## Game over (issues #85, #152, #274; Deovandski): the days to pay the loan
## sharks ran out. The sharks took Itanema (their charcoal drawing of it,
## taken/letter_drawing), and Sinoi kept fumbling until not even Forway would
## help him (wording: Deo, issue #318). The series' website has what happens
## next, a button away; or start again from zero: a new purse, day 1, an
## empty backpack, no catches.

func _ready() -> void:
	theme = UiTheme.build()
	Sound.music("trouble")   # every ending plays Dies Irie (issue #434)
	Sound.play("snap")
	var bg := ColorRect.new()
	bg.color = Color("1a0a10")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# It scrolls when the screen is too short for it all (a wide window).
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(160, 0)
	column.add_theme_constant_override("separation", 6)
	center.add_child(column)
	var save := get_node_or_null("/root/SaveManager")
	var data: Dictionary = save.data if save != null else {}
	var play: Dictionary = data.get("play", {})
	column.add_child(_label(tr("Game over"), 16, Color("e43b44")))
	# His soul left when he collapsed (issue #814): its own picture and words.
	var soul := str(play.get("game_over_why", "")) == "soul" or (StoryPreview.active and StoryPreview.mode == "soul")
	if soul:
		var down := CollapsedSinoi.new()
		down.soul = true
		column.add_child(down)
		column.add_child(_label(tr("Sinoi pushed on through five days without sleep, until he fell where he stood. This time his soul drifted away instead of waking."), 8, Color("eef6fa")))
	var art := "" if soul else "res://assets/placeholder/taken/letter_drawing.png"
	art = Art.find(art) if art != "" else ""   # the illustrator's drawing first (issue #433)
	if art != "" and ResourceLoader.exists(art):
		var paper := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.92, 0.83, 0.67)
		style.border_color = Color("733e39")
		style.set_border_width_all(1)
		style.set_content_margin_all(3)
		paper.add_theme_stylebox_override("panel", style)
		paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pic := TextureRect.new()
		pic.texture = load(art)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.add_child(pic)
		column.add_child(paper)
	if not soul:
		column.add_child(_label(tr("The loan sharks took Itanema away, and Sinoi kept fumbling things until not even Forway would help him."), 8, Color("eef6fa")))
	column.add_child(_label(tr("Find out what happens next on the #HusbandOutWorld website. Or play again!"), 7, Color("c0cbdc")))
	var series := Button.new()
	series.text = tr("What happens next")
	series.add_theme_font_size_override("font_size", 8)
	series.pressed.connect(func(): Credits.open("series"))
	column.add_child(series)
	column.add_child(_label(tr_n("He fished for %d day.", "He fished for %d days.", int(play.get("day", 1))) % int(play.get("day", 1)), 8, Color("c0cbdc")))
	# What a new game keeps (issue #726); nothing, from a ready-made save.
	var keeps := tr("Starting again, he keeps his Journal, his XP and the merchants' hearts.")
	if save != null and DevMode.ready_made(save.data):
		keeps = tr("This is a ready-made save from Dev Mode: starting again erases everything, as a hard reset does.")
	column.add_child(_label(keeps, 7, Color("ffe08a")))
	var again := Button.new()
	again.text = tr("Start again")   # it keeps his record now (#726)
	again.add_theme_font_size_override("font_size", 10)
	again.custom_minimum_size = Vector2(0, 24)
	again.set_meta("pad_start", true)   # a controller starts here, not on the web link
	again.pressed.connect(func():
		# Debug › Story (issue #322): back to Debug; nothing is reset.
		if StoryPreview.active:
			StoryPreview.done(get_tree())
			return
		if save != null:
			save.soft_reset()   # a game over's new game, or nothing kept from a ready-made save (#726)
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	column.add_child(again)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(160, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
