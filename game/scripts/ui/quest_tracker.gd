class_name QuestTracker
extends PanelContainer
## The quests Sinoi is tracking, on the world map and the fishing screen
## (issue #826; Deovandski: "Allow the user to track up to 5 quests … then it
## will appear on the main world map and fishing combat screens"). A small
## see-through card: a row per tracked quest, its icon, its name and how far
## along it is ("3/10", or nothing for a quest with no count). Hidden while
## nothing is tracked. With `opens_journal` (the map), a tap opens the
## Journal on its Quests page; on the fishing screen it only shows, and
## `compact` makes each quest a small chip (its icon and how far along), held
## to read its name, so it stays clear of the Time Keeper.
##
##   var tracker := QuestTracker.new()
##   add_child(tracker)
##   tracker.refresh(save)

const GOLD := Color("ffd166")
const WIDTH := 84.0   # wide enough for a name to read, narrow enough to leave the map and the sky

var opens_journal := false
var compact := false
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
	var tracked := Quests.tracked(save)
	visible = not tracked.is_empty()
	if not visible:
		return
	var head := UiParts.small_label(GOLD)
	head.text = tr("Quests")
	_rows.add_child(head)
	if compact:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 3)
		flow.add_theme_constant_override("v_separation", 1)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rows.add_child(flow)
		for q in tracked:
			flow.add_child(_chip(save, q))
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
		var n := UiParts.line("%d/%d" % [int(progress[0]), int(progress[1])], 6, GOLD)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(n)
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
	var name := UiParts.line(str(v.title), 6, Color("eef6fa"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name)
	var progress: Array = v.get("progress", [])
	if not progress.is_empty():
		var n := UiParts.line("%d/%d" % [int(progress[0]), int(progress[1])], 6, GOLD)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(n)
	return row
