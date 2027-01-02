extends Control
## Debug screen (Home › Debug): the test screens and the ready-made saves, kept
## away from Play (Deovandski, 2026-12-02, issue #54). Every test screen's
## Back button returns here.
##
## The save tools (Export, Import, Paste, Reset) moved to Settings › Save in #648.
##
## Dev Mode (#620): opened from Settings' top right on the home screen (the
## home screen's Debug button went). Its list page opens with DevModeHeader
## (Deo in his hammock over Sinoi's boat) and Deo's words, then the GitHub
## link and the groups (Deovandski: "Go play the game instead, but if you're
## a dev, or the curious type, then Deo wants to inspire you by showing how
## the sausage is made!"; "Check out the Github Repo for the open source
## code! Enjoy! :)").

var _status: Label
var _restore: Button


## Debug's groups (issue #564; Deovandski: "just the group buttons like Games,
## World, Story, and then inside of those the respective options would live
## inside"), in order. Their titles: title().
const GROUPS := ["performance", "games", "world", "art", "story", "ready", "crash"]
## Groups open even while Dev Mode is locked (Deovandski: "allow performance
## button outside the lock switch since it does not alter the game in any
## meaningful way"): Show performance only shows frame times.
const OPEN_WHEN_LOCKED := ["performance"]
## The group that was open: back from a test screen lands in it again.
static var open_group := ""

var _column: VBoxContainer
var _title: Label
var _scroll: ScrollContainer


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
	top.add_child(UiParts.back_button(tr("< Back"), func(): go_back()))
	_title = UiParts.line(tr("Dev Mode"), 10, Color("f3e3b3"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_top = 20
	# A long title wraps onto a second line (Japanese, German, Italian): the
	# list starts under it, not over it (issue #706).
	top.minimum_size_changed.connect(func() -> void: _fit_top(top))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center)
	_column = VBoxContainer.new()
	_column.custom_minimum_size = Vector2(164, 0)
	_column.add_theme_constant_override("separation", 3)
	center.add_child(_column)
	_status = UiParts.paragraph("", 7, Color("ffe08a"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(164, 0)
	SaveManager.message.connect(_show_status)
	show_group(open_group)


## The top row's real height (its title may wrap): the row grows to it, and
## the list starts under it.
func _fit_top(top: Control) -> void:
	var h := maxf(13.0, top.get_combined_minimum_size().y)
	top.offset_bottom = top.offset_top + h
	_scroll.offset_top = top.offset_top + h + 5.0


## Back: from a group to the list, from the list to the home screen.
func go_back() -> bool:
	if open_group != "":
		show_group("")
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	return true


## Shows the list of groups (`id` "") or one group's options. Locked (issue
## #731), only the list page's top, the warning and the switch.
func show_group(id: String) -> void:
	if not DevMode.on(SaveManager.data) and not id in OPEN_WHEN_LOCKED:
		id = ""
	open_group = id
	for child in _column.get_children():
		_column.remove_child(child)
		if child != _status:
			child.queue_free()
	_scroll.scroll_vertical = 0
	var title := title_of(id)
	_title.text = tr("Dev Mode") if title == "" else "%s › %s" % [tr("Dev Mode"), title]
	match id:
		"performance": _performance()
		"games": _games()
		"world": _world()
		"art": _art()
		"story": _story_group()
		"ready": _ready_made()
		"crash": _crash()
		_:
			open_group = ""
			_intro()
			_lock()
			var on := DevMode.on(SaveManager.data)
			for gid in GROUPS:
				if on or gid in OPEN_WHEN_LOCKED:
					_column.add_child(_button(title_of(gid), func(): show_group(gid)))
	# A controller lands on the first button of the new page.
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons():
		(func(): pad.focus_first()).call_deferred()


## The list page's top (#620): Deo in his hammock, his words, the GitHub link.
func _intro() -> void:
	var head := DevModeHeader.new()
	head.custom_minimum_size = Vector2(0, DevModeHeader.HEIGHT)
	_column.add_child(head)
	_column.add_child(_label(tr("Go play the game instead, but if you're a dev, or the curious type, then Deo wants to inspire you by showing how the sausage is made!")))
	_column.add_child(_label(tr("Check out the Github Repo for the open source code! Enjoy! :)")))
	var repo := _button(tr("GitHub"), func(): Credits.open("github"))
	_column.add_child(repo)


## Dev Mode's lock (issue #731; Deovandski: "Have the dev mode say that while
## hidding all the buttons, and if the user swipes a "switch" the dev mode
## unlocks"): what it means for this game's achievements, and the switch.
## Once it's unlocked for this game the switch stays on: a new game locks it.
func _lock() -> void:
	var on := DevMode.on(SaveManager.data)
	var words := tr("Unlocking Dev Mode opens every test screen and ready-made save, but this game won't earn achievements any more. A new game locks it again.")
	if on:
		words = tr("Dev Mode is on for this game, so it can't earn achievements. A new game locks it again.")
	var warning := _label(words)
	warning.add_theme_color_override("font_color", Color("ffd166"))
	_column.add_child(warning)
	var lock := SegmentSwitch.new([
		{"text": tr("Locked"), "icon": HudIcons.icon("lock")},
		{"text": tr("Unlocked"), "icon": HudIcons.icon("unlock")},
	], 1 if on else 0)
	lock.name = "DevLock"
	Explain.attach(lock, func() -> Dictionary: return {"title": tr("Dev Mode"), "text": words})
	lock.changed.connect(_on_lock.bind(lock))
	_column.add_child(lock)


func _on_lock(i: int, lock: SegmentSwitch) -> void:
	if i == 1 and not DevMode.on(SaveManager.data):
		DevMode.unlock(SaveManager.data)
		SaveManager.save_local()
		Sound.play("coin")
		show_group.call_deferred("")
	elif i == 0 and DevMode.on(SaveManager.data):
		lock.select(1, false)   # tied to the game: only a new game locks it


# --- The groups ---------------------------------------------------------------------

## A group's title ("" for the list).
func title_of(id: String) -> String:
	match id:
		"performance": return tr("Performance")
		"games": return tr("Games")
		"world": return tr("World")
		"art": return tr("Art and sound")
		"story": return tr("Story")
		"ready": return tr("Ready-made saves")
		"crash": return tr("Crash test")
	return ""


## Show performance (issue #550): the frame graph on every screen, to find
## hitches on each device. Kept on this device (FpsGraph).
func _performance() -> void:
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
	_column.add_child(perf)
	_column.add_child(_label(tr("A graph of the frames at the top right of every screen: green is smooth, red is a hitch.")))


func _games() -> void:
	# The new fight, before it's on any trip (Deovandski, 2027-01-02).
	_column.add_child(_go(tr("New fishing fight"), "res://scenes/line_test.tscn"))
	_column.add_child(_go(tr("Fish test"), "res://scenes/fish_test.tscn"))
	# Fish games and land games, each tried on its own screen (issue #257).
	_column.add_child(_go(tr("Fish games"), "res://scenes/touch_test.tscn"))
	_column.add_child(_go(tr("Land games"), "res://scenes/land_test.tscn"))
	_wide_frame()
	_column.add_child(_go(tr("Road events"), "res://scenes/road_test.tscn"))
	# Read the Water and the float after it, over and over (issue #1068).
	_column.add_child(_go(tr("Read the water"), "res://scenes/water_test.tscn"))
	# The fishing spots through a whole day, with no fight (issue #824).
	_column.add_child(_go(tr("Background & Day/Night Cycle"), "res://scenes/scenery_test.tscn"))
	# Which fish each fish game plays in, and in which section (#616).
	_column.add_child(_go(tr("Minigame matrix"), "res://scenes/minigame_matrix.tscn"))
	# The CPU player plays every game at every skill (issue #333).
	_column.add_child(_go(tr("CPU stress test"), "res://scenes/bot_test.tscn"))
	# What the game hears from each controller (issue #560).
	_column.add_child(_go(tr("Controller test"), "res://scenes/controller_test.tscn"))


## Wide frame (#733): land games and craft games in a frame of their own
## that breaks out of the fight box, everywhere they're played. Off by
## default; kept on this device (DevFlags).
func _wide_frame() -> void:
	var flip := _button("", func(): pass)
	flip.toggle_mode = true
	flip.set_pressed_no_signal(LandGames.wide_frame())
	var show := func(on: bool) -> void:
		flip.text = tr("Wide frame: %s") % (tr("On") if on else tr("Off"))
	show.call(LandGames.wide_frame())
	flip.toggled.connect(func(on: bool):
		DevFlags.set_on("land_frame", on)
		show.call(on))
	_column.add_child(flip)
	_column.add_child(_label(tr("Land games in a wider frame than the fight box, so they don't look like fishing.")))


func _world() -> void:
	_column.add_child(_go(tr("World map"), "res://scenes/world_map.tscn"))
	_column.add_child(_go(tr("Inns: where they are"), "res://scenes/inns_test.tscn"))
	_column.add_child(_go(tr("Backpack test"), "res://scenes/backpack_test.tscn"))
	# The Journal, as the world map shows it: its icon (#826). Its Quests page
	# here shows every quest there can be, with their ids.
	var journal := _go("", "res://scenes/journal.tscn")
	journal.icon = HudIcons.journal()
	journal.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	journal.custom_minimum_size.y = 18
	Explain.attach(journal, tr("Journal"), tr("The Journal, as on the world map. Its Quests page shows every quest there can be, each with its id, on a copy of the save."), HudIcons.journal())
	_column.add_child(journal)


func _art() -> void:
	_column.add_child(_go(tr("Assets: all the art"), "res://scenes/assets.tscn"))
	# Music and sound effects, each in its own view (issue #249).
	_column.add_child(_button(tr("Music"), func(): SoundsScreen.open(self, "music")))
	_column.add_child(_button(tr("Sound effects"), func(): SoundsScreen.open(self, "sfx")))


## Every story scene and ending, played without touching the save (issue #322).
func _story_group() -> void:
	_column.add_child(_story(tr("Intro (webcomic)"), "res://scenes/intro.tscn"))
	_column.add_child(_label(tr("Bedtime:")))
	var beds: Array = [_small(TranslationServer.translate("Home"), func(): Bedtime.start(self, Inn.HOME, StoryPreview.BACK))]
	for t in Inn.config().get("tiers", []):
		var id := str(t.id)
		beds.append(_small(tr(str(t.name)), func(): Bedtime.start(self, id, StoryPreview.BACK)))
	beds.append(_small(tr("Rough"), func(): Bedtime.start(self, Inn.ROUGH, StoryPreview.BACK)))
	_column.add_child(_row(beds))
	# The day in review before bed (issue #937), from this save's day so far.
	_column.add_child(_small(tr("The day in review, then bed"), func():
		DayLedger.pending = DayLedger.review(SaveManager.data)
		Bedtime.start(self, Inn.HOME, StoryPreview.BACK)))
	# The end of trip card, as if everything in this save were one trip.
	_column.add_child(_small(tr("End of trip"), func():
		var copy: Dictionary = SaveManager.data.duplicate(true)
		DayLedger.start_trip(copy, "fishing", str(copy.get("location", Travel.start())))
		DayLedger.state(copy).trip.merge({"day": 1, "caught": 0}, true)
		TripReviewCard.show_trip(self, DayLedger.trip_review(copy))))
	_column.add_child(_story(tr("The sharks' threat (Winga mail)"), "res://scenes/itanema.tscn", "threat"))
	_column.add_child(_story(tr("The taking at night, then game over"), "res://scenes/itanema.tscn", "ending"))
	_column.add_child(_story(tr("Winga mail: Sinoi asks a loan shark for more time"), WingaMailScreen.SCENE, "send"))
	_column.add_child(_story(tr("Winga mail: the loan shark says yes"), WingaMailScreen.SCENE, "yes"))
	_column.add_child(_story(tr("Winga mail: the loan shark says no"), WingaMailScreen.SCENE, "no"))
	_column.add_child(_story(tr("Game over"), "res://scenes/game_over.tscn"))
	_column.add_child(_story(tr("He collapses, then wakes"), CollapseScreen.SCENE, "wakes"))   # issue #814
	_column.add_child(_story(tr("He collapses, and his soul leaves (game over)"), CollapseScreen.SCENE, "dies"))
	_column.add_child(_story(tr("Good ending"), GoodEnding.SCENE))
	_column.add_child(_story(tr("The True Sanbi King"), TrueKingScene.SCENE))   # issue #690


## Games set just before the big moments, to load and play (issue #322).
func _ready_made() -> void:
	_column.add_child(_label(tr("Loading one replaces your game; your own save is kept for Restore. Hold one to see what it is.")))
	# Issue #726: a ready-made game only starts over from nothing.
	_column.add_child(_label(tr("A ready-made game can't carry anything into a new one: starting it again erases everything, as a hard reset does.")))
	for s in DebugSaves.list():
		var b := _button(str(s.name), func(): _load_ready_made(s))
		Explain.attach(b, str(s.name), str(s.about))
		_column.add_child(b)
	_restore = _button(tr("Restore my save"), _on_restore)
	_restore.disabled = not DebugSaves.has_backup()
	_column.add_child(_restore)
	_column.add_child(_status)


## In red: crash the game on purpose, to try Report issue's crash path
## (Deovandski, 2026-12-10, issue #475). The first press asks; the second
## crashes. The save is written first.
func _crash() -> void:
	_column.add_child(_label(tr("Closes the game the way a crash would. Open it again and it offers to report the crash.")))
	_column.add_child(_crash_button())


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
		if is_instance_valid(_restore):
			_restore.disabled = false


func _on_restore() -> void:
	if DebugSaves.restore(SaveManager):
		_status.text = tr("Your own save is back.")
		if is_instance_valid(_restore):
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


func _exit_tree() -> void:
	# The status line is moved between groups, so it may sit outside the tree.
	if is_instance_valid(_status) and not _status.is_inside_tree():
		_status.free()


func _show_status(text: String) -> void:
	_status.text = text

