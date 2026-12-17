class_name QuestTracker
extends PanelContainer
## The quests Sinoi is tracking, on the world map and the fishing screen
## (issue #826; Deovandski: "Allow the user to track up to 5 quests … then it
## will appear on the main world map and fishing combat screens"). A small
## see-through card: a row per tracked quest, its icon, its name and how far
## along it is, as a row of white LEDs that fill up (a LedBar, #830; on a large
## screen the numbers too, "3/10"), or for a quest with no count a single LED
## that lights when it's done (#855). Hidden while
## nothing is tracked. With `opens_journal` (the map), a tap opens the
## Journal on its Quests page; on the fishing screen it only shows, and
## `compact` makes each quest a small chip (its icon and its LEDs), stacked one
## under another (Deovandski, #830: "have the quests being tracked verticall
## stacked always"), held to read its name, so it stays clear of the Time Keeper.
##
##   var tracker := QuestTracker.new()
##   add_child(tracker)
##   tracker.refresh(save)

const GOLD := Color("ffd166")
const WIDTH := 84.0   # wide enough for a name to read, narrow enough to leave the map and the sky
const WIDTH_LARGE := 104.0   # a large screen: room for the numbers beside the LEDs
const ROW_NAMED := 14.0   # about how tall a quest is with its name (#859)
const NAMES_MIN := 60.0   # the fishing screen's card shows names only this wide or wider (#859)

var opens_journal := false
var compact := false
## The fishing screen's card with room to spare (#859; Deovandski: "there
## seems to be enough space to show the text on the quests in the fight
## mode"): this wide, each quest shows its name over its LEDs, as on the map.
## 0: icons only.
var name_width := 0.0
var _rows: VBoxContainer


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.14, 0.78)
	style.border_color = Color(1.0, 0.82, 0.4, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(2)
	add_theme_stylebox_override("panel", style)
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 1)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rows)
	visible = false


func _ready() -> void:
	if opens_journal:
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_meta("pad_focus", true)
		gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
				JournalBack.scene = get_tree().current_scene.scene_file_path
				get_tree().change_scene_to_file("res://scenes/journal.tscn"))
		Explain.attach(self, tr("Tracked quests"), tr("The quests you track in the Journal. Tap to open them."), HudIcons.icon("quest"))


## Shows what `save` tracks now (hidden when nothing).
func refresh(save: Dictionary) -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	Quests.refresh(save)   # a first step or an achievement reached since (#840)
	var tracked := Quests.tracked(save)
	visible = not tracked.is_empty()
	if not visible:
		return
	# The fishing screen's compact card has no heading and no set width, to
	# keep its corner of the sky clear (#830): each chip's icon says what it is.
	var names := compact and name_width > 0.0
	custom_minimum_size.x = name_width if names else (0.0 if compact else (WIDTH_LARGE if _large() else WIDTH))
	if not compact:
		var head := UiParts.small_label(GOLD)
		head.text = tr("Quests")
		_rows.add_child(head)
	if names:
		for q in tracked:
			_rows.add_child(_row(save, q))
	elif compact:
		# One under another (#830), in a column as tall as its chips.
		var grid := GridContainer.new()
		grid.columns = 1
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 1)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rows.add_child(grid)
		for q in tracked:
			grid.add_child(_chip(save, q))
	else:
		for q in tracked:
			_rows.add_child(_row(save, q))
	size = Vector2.ZERO
	reset_size()


## A compact quest: its icon and "3/10", held (or Y on a controller) to read
## its name and what it asks.
func _chip(save: Dictionary, q: Dictionary) -> Control:
	var v := Quests.view(save, q)
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 1)
	var pic := TextureRect.new()
	pic.texture = v.icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(9, 9)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(pic)
	var progress: Array = v.get("progress", [])
	if not progress.is_empty():
		chip.add_child(LedBar.new(int(progress[0]), int(progress[1])))
		if _large():
			chip.add_child(_numbers(progress))
	else:
		chip.add_child(_light(v))
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	# Its words, with any balls named in them as a number (the card has no room for coins).
	var words := str(v.text)
	if not (v.get("amounts", []) as Array).is_empty():
		words = words % (v.amounts as Array).map(func(a): return str(a))
	Explain.attach(chip, str(v.title), words, v.icon)
	return chip


func _row(save: Dictionary, q: Dictionary) -> Control:
	var v := Quests.view(save, q)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = v.icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(9, 9)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	# Its name, and under it the LEDs (and on a large screen the numbers
	# beside them), so the name has the row's whole width.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var name := UiParts.line(str(v.title), 6, Color("eef6fa"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name)
	var progress: Array = v.get("progress", [])
	if not progress.is_empty():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 2)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(LedBar.new(int(progress[0]), int(progress[1]), 12))
		if _large():
			line.add_child(_numbers(progress))
		col.add_child(line)
	else:
		row.add_child(_light(v))
	return row


## A quest with no count (a new game's first steps): one LED, off until it's
## done (#855; Deovandski: "Instead of a check, use a single off/on light").
func _light(v: Dictionary) -> Control:
	var led := LedBar.new(1 if bool(v.get("done", false)) else 0, 1, 1)
	led.name = "Light"
	return led


func _numbers(progress: Array) -> Control:
	var n := UiParts.line("%d/%d" % [int(progress[0]), int(progress[1])], 6, GOLD)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return n


## A large screen (a landscape window: the Steam Deck, a computer) has room
## for the numbers beside the LEDs (Deovandski: "On Large screen we show the
## numbers and and bar").
func _large() -> bool:
	return is_inside_tree() and ScreenFit.landscape(get_viewport_rect().size)
