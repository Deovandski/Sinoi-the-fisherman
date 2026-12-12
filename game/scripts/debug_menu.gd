extends Control
## Debug screen (Home › Debug): the test screens and the save tools, kept
## away from Play (Deovandski, 2026-12-02, issue #54). Every test screen's
## Back button returns here.

var _status: Label
var _restore: Button


func _ready() -> void:
	theme = UiTheme.build()
	StoryPreview.stop()   # back from a story scene (issue #322)
	Sound.music("title")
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
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/main.tscn")))
	var title := UiParts.line(tr("Debug"), 10, Color("f3e3b3"))
	top.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 20
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(164, 0)
	column.add_theme_constant_override("separation", 3)
	center.add_child(column)

	# Show performance (issue #550): the frame graph on every screen, to find
	# hitches on each device. Kept on this device (FpsGraph).
	var graph := get_node("/root/FpsGraph")
	var perf := _button("", func(): pass)
	perf.toggle_mode = true
	perf.set_pressed_no_signal(bool(graph.on))
	var show := func(on: bool) -> void:
		perf.text = tr("Show performance: %s") % (tr("On") if on else tr("Off"))
	show.call(bool(graph.on))
	perf.toggled.connect(func(on: bool):
		graph.set_on(on)
		show.call(on))
	column.add_child(perf)
	column.add_child(_label(tr("A graph of the frames at the top right of every screen: green is smooth, red is a hitch.")))

	# Grouped (issue #261): the games, the world, then art and sound.
	column.add_child(_heading(tr("Games")))
	column.add_child(_go(tr("Fish test"), "res://scenes/fish_test.tscn"))
	# Fish games and land games, each tried on its own screen (issue #257).
	column.add_child(_go(tr("Fish games: try the modes"), "res://scenes/touch_test.tscn"))
	column.add_child(_go(tr("Land games: try them"), "res://scenes/land_test.tscn"))
	column.add_child(_go(tr("Road events: try them"), "res://scenes/road_test.tscn"))
	# The CPU player plays every game at every skill (issue #333).
	column.add_child(_go(tr("CPU stress test"), "res://scenes/bot_test.tscn"))
	# What the game hears from each controller (issue #560).
	column.add_child(_go(tr("Controller test"), "res://scenes/controller_test.tscn"))

	column.add_child(_heading(tr("World")))
	column.add_child(_go(tr("World map"), "res://scenes/world_map.tscn"))
	column.add_child(_go(tr("Inns: where they are"), "res://scenes/inns_test.tscn"))
	column.add_child(_go(tr("Backpack test"), "res://scenes/backpack_test.tscn"))
	column.add_child(_go(tr("Journal"), "res://scenes/journal.tscn"))

	column.add_child(_heading(tr("Art and sound")))
	column.add_child(_go(tr("Assets: all the art"), "res://scenes/assets.tscn"))
	# Music and sound effects, each in its own view (issue #249).
	column.add_child(_button(tr("Music"), func(): SoundsScreen.open(self, "music")))
	column.add_child(_button(tr("Sound effects"), func(): SoundsScreen.open(self, "sfx")))

	# Every story scene and ending, played without touching the save (issue #322).
	column.add_child(_heading(tr("Story")))
	column.add_child(_story(tr("Intro (webcomic)"), "res://scenes/intro.tscn"))
	column.add_child(_label(tr("Bedtime:")))
	var beds: Array = [_small(TranslationServer.translate("Home"), func(): Bedtime.start(self, Inn.HOME, StoryPreview.BACK))]
	for t in Inn.config().get("tiers", []):
		var id := str(t.id)
		beds.append(_small(tr(str(t.name)), func(): Bedtime.start(self, id, StoryPreview.BACK)))
	beds.append(_small(tr("Rough"), func(): Bedtime.start(self, Inn.ROUGH, StoryPreview.BACK)))
	column.add_child(_row(beds))
	column.add_child(_story(tr("The sharks' threat (Winga mail)"), "res://scenes/itanema.tscn", "threat"))
	column.add_child(_story(tr("The taking at night, then game over"), "res://scenes/itanema.tscn", "ending"))
	column.add_child(_story(tr("Winga mail: Sinoi asks a loan shark for more time"), WingaMailScreen.SCENE, "send"))
	column.add_child(_story(tr("Winga mail: the loan shark says yes"), WingaMailScreen.SCENE, "yes"))
	column.add_child(_story(tr("Winga mail: the loan shark says no"), WingaMailScreen.SCENE, "no"))
	column.add_child(_story(tr("Game over"), "res://scenes/game_over.tscn"))
	column.add_child(_story(tr("Good ending"), GoodEnding.SCENE))

	# Games set just before the big moments, to load and play (issue #322).
	column.add_child(_heading(tr("Ready-made saves")))
	column.add_child(_label(tr("Loading one replaces your game; your own save is kept for Restore. Hold one to see what it is.")))
	for s in DebugSaves.list():
		var b := _button(str(s.name), func(): _load_ready_made(s))
		Explain.attach(b, str(s.name), str(s.about))
		column.add_child(b)
	_restore = _button(tr("Restore my save"), _on_restore)
	_restore.disabled = not DebugSaves.has_backup()
	column.add_child(_restore)

	column.add_child(_heading(tr("Save")))
	column.add_child(_row([
		_button(tr("Export save"), SaveManager.export_save),
		_button(tr("Import save"), SaveManager.import_save),
	]))
	var tools: Array[Control] = [_button(tr("Reset save"), _on_reset)]
	if not OS.has_feature("web"):
		tools.push_front(_button(tr("Paste save"), SaveManager.import_from_clipboard))
	column.add_child(_row(tools))
	_status = UiParts.paragraph("", 7, Color("ffe08a"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(164, 0)
	column.add_child(_status)
	SaveManager.message.connect(_show_status)

	# Last, in red: crash the game on purpose, to try Report issue's crash
	# path (Deovandski, 2026-12-10, issue #475). The first press asks; the
	# second crashes. The save is written first.
	column.add_child(_heading(tr("Crash test")))
	column.add_child(_label(tr("Closes the game the way a crash would. Open it again and it offers to report the crash.")))
	column.add_child(_crash_button())


## The red Crash button: press once to arm it, again to crash.
func _crash_button() -> Button:
	var crash := Button.new()
	crash.text = tr("Crash the game")
	crash.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var red := StyleBoxFlat.new()
	red.bg_color = Color("a8202c")
	red.border_color = Color("ff5a5a")
	red.set_border_width_all(1)
	red.set_content_margin_all(3)
	for state in ["normal", "hover", "pressed", "focus"]:
		crash.add_theme_stylebox_override(state, red)
	crash.add_theme_color_override("font_color", Color("ffffff"))
	crash.add_theme_color_override("font_hover_color", Color("ffffff"))
	crash.add_theme_color_override("font_pressed_color", Color("ffffff"))
	var armed := [false]
	crash.pressed.connect(func():
		if not armed[0]:
			armed[0] = true
			crash.text = tr("Press again to crash")
			return
		SaveManager.save_local()
		push_error("Debug › Crash the game: crashed on purpose")
		OS.crash("Debug › Crash the game (issue #475)"))
	return crash


func _heading(text: String) -> Label:
	var label := UiParts.line(text, 8, Color("9fc3d6"))
	return label


## A story scene, played without touching the save; it comes back here (issue #322).
func _story(text: String, scene: String, mode := "") -> Button:
	return _button(text, func(): StoryPreview.play(self, scene, mode))


func _small(text: String, on_press: Callable) -> Button:
	var b := UiParts.small_button(text, on_press)
	b.custom_minimum_size = Vector2(0, 16)
	return b


func _label(text: String) -> Label:
	var l := UiParts.paragraph("", 7, Color("c0cbdc"))
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(164, 0)
	return l


func _load_ready_made(s: Dictionary) -> void:
	if DebugSaves.load_into(SaveManager, str(s.id)):
		_status.text = tr("Loaded: %s. Press Back, then Play.") % str(s.name)
		_restore.disabled = false


func _on_restore() -> void:
	if DebugSaves.restore(SaveManager):
		_status.text = tr("Your own save is back.")
		_restore.disabled = true


func _go(text: String, scene: String) -> Button:
	return _button(text, func(): get_tree().change_scene_to_file(scene))


func _button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	# Long words wrap instead of pushing the column off the screen (German: "Die Entführung bei Nacht, dann Spiel vorbei").
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(on_press)
	return button


## Buttons side by side, wrapping onto the next line when the words don't
## fit (issue #28: German "Spielstand importieren").
func _row(children: Array) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 3)
	row.add_theme_constant_override("v_separation", 3)
	for child in children:
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(child)
	return row


func _show_status(text: String) -> void:
	_status.text = text


func _on_reset() -> void:
	SaveManager.reset()
	_status.text = tr("Save reset.")
