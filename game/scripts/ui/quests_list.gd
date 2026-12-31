class_name QuestsList
extends VBoxContainer
## The Journal's Quests page (issues #723, #826; Deovandski: "Have it be part
## of the switch like Fish/Merchants. It appears by default", and "Allow the
## user to track up to 5 quests (by selecting a active quest and having it
## highlight) then it will appear on the main world map and fishing combat
## screens"). Rules: Quests (scripts/map/quests.gd).
## - Each quest is a card: its icon, its title, what it says (balls drawn in)
##   and a bar toward an achievement's goal. The pin on an open quest's right
##   tracks it, up to Quests.MAX_TRACKED, and lights it gold; pressed again,
##   it stops (issue #830, Deovandski: "Let have a "pin" icon on the right side
##   to highlight and track quests. Remove the on click to track as it does not
##   work with the scroll"). Remove ignores it. A gold frame marks news.
## - Tracked quests come first, finished ones last.
## - Add a quest opens the achievements still locked, each with a bar of how
##   far Sinoi has got on its right (Deovandski: "only show locked
##   achivements, and also show a progress bar on the right side of the
##   button"). There are no goals of the player's own any more (#826).
##
##   var page := QuestsList.new(save)
##   list.add_child(page)

const GOLD := Color("ffd166")
const FRAME := Color("3d5596")
const DIM := Color("8b9bb4")
const LIT := Color("2a2a1a")   # a tracked quest's card

var _save: Dictionary
var _building := false
var _at := ""   # the picked quest on a wide screen
var _debug := false   # Dev Mode: each card shows its id, and saving is left alone (the save is a copy)


func _init(save: Dictionary, debug := false) -> void:
	_save = save
	_debug = debug
	add_theme_constant_override("separation", 3)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	_fill()


func _fill() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if _building:
		_fill_builder()
	else:
		_fill_list()


# --- The list -------------------------------------------------------------------------

func _fill_list() -> void:
	var n := Quests.tracked(_save).size()
	add_child(UiParts.paragraph(tr("Pin a quest to track it: the ones you track show on the world map and while you fish. Nothing here is required, and a quest with a last day says which."), 7, Color("c0cbdc")))
	var count := UiParts.small_label(GOLD if n > 0 else DIM)
	count.text = tr("Tracking %d of %d") % [n, Quests.MAX_TRACKED]
	var wide := ScreenFit.landscape(get_viewport_rect().size)
	if not wide:
		add_child(count)
	var add := UiParts.button(tr("Add a quest"), func():
		_building = true
		_fill())
	if wide:
		_fill_pair(count, add)
		return
	add_child(add)
	var quests := Quests.ordered(_save)
	if quests.is_empty():
		add_child(UiParts.paragraph(tr("No quests yet. The game adds some as things happen, and you can aim at an achievement."), 7, DIM))
		return
	var finished_shown := false
	for q in quests:
		if str(q.state) != Quests.OPEN and not finished_shown:
			finished_shown = true
			var line := UiParts.small_label(DIM)
			line.text = tr("Finished")
			add_child(line)
		add_child(_card(q))


## On a wide screen the quests are rows, and the picked one's card beside them
## (white paper chapter 16, "List").
func _fill_pair(count: Control, add: Button) -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(count)
	top.add_child(add)
	add_child(top)
	var quests := Quests.ordered(_save)
	if quests.is_empty():
		add_child(UiParts.paragraph(tr("No quests yet. The game adds some as things happen, and you can aim at an achievement."), 7, DIM))
		return
	var pair := ListPair.new()
	pair.at = _at
	pair.picked.connect(func(id: String): _at = id)
	add_child(pair)
	for q in quests:
		var v := Quests.view(_save, q)
		var open := str(q.state) == Quests.OPEN
		var on := open and bool(q.get("tracked", false))
		pair.add({"id": str(q.id), "text": str(v.title), "icon": HudIcons.icon("pushpin") if on else HudIcons.icon("pushpin_off") if open else null,
			"dim": not open, "tint": GOLD if on or bool(q.get("news", false)) else (Color("eef6fa") if open else DIM)}, _card.bind(q))
	pair.done()


func _card(q: Dictionary) -> Control:
	var open := str(q.state) == Quests.OPEN
	var on := open and bool(q.get("tracked", false))
	var v := Quests.view(_save, q)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = LIT if on else (Color("16203a") if open else Color("121a2c"))
	style.border_color = GOLD if on or bool(q.get("news", false)) else (FRAME if open else Color("2c3e56"))
	style.set_border_width_all(2 if on else 1)
	style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_icon(v.icon))
	var name := UiParts.line(str(v.title), 8, (GOLD if on else Color("eef6fa")) if open else DIM)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	if _debug:
		# Its id, for debugging (Deovandski: "Show an id per quest"): the
		# number and, for an achievement's, which one.
		var tag := UiParts.small_label(Color("7fe0a0"))
		tag.text = "#%d %s" % [int(q.id), str(q.get("ach", q.kind))]
		tag.set_meta("debug_id", true)
		col.add_child(tag)
	if on:
		var tag := UiParts.small_label(GOLD)
		tag.text = tr("Tracked")
		head.add_child(tag)
	var id := int(q.id)
	if open:
		head.add_child(_pin(id, on, card))
	col.add_child(head)
	var color := Color("c0cbdc") if open else DIM
	if str(q.state) == Quests.FAILED:
		color = Color("f6757a")
	elif str(q.state) == Quests.DONE:
		color = Color("7fe0a0")
	if not (v.get("amounts", []) as Array).is_empty():
		var t := Money.text(str(v.text), v.amounts, 7, color, false)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(t)
	elif str(v.text) != "":
		col.add_child(UiParts.paragraph(str(v.text), 7, color))
	var progress: Array = v.get("progress", [])
	if not progress.is_empty() and open:
		col.add_child(_bar(progress, true))
	var row := UiParts.flow_row(3)
	row.add_child(UiParts.small_button(tr("Remove"), func():
		Quests.remove(_save, id)
		_saved()))
	col.add_child(row)
	# The card itself takes no tap, so dragging the list never tracks one.
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	return card


## The pin on an open quest's right: tracks it, or stops (a button, so a
## controller reaches it like any other).
func _pin(id: int, on: bool, card: Control) -> Button:
	var b := UiParts.small_button("", func(): _toggle(id, not on, card))
	b.icon = HudIcons.icon("pushpin" if on else "pushpin_off")
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(18, 16)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.set_meta("quest_pin", id)
	Explain.attach(b, tr("Track a quest"), tr("Press the pin to track a quest, and again to stop. Up to %d show on the world map and while you fish.") % Quests.MAX_TRACKED, HudIcons.icon("pushpin"))
	return b


func _toggle(id: int, on: bool, card: Control) -> void:
	if not Quests.track(_save, id, on):
		# Five already: say so on the card, and leave it be.
		Sound.play("error")
		var note := UiParts.small_label(Color("f6757a"))
		note.text = tr("You're tracking %d already: stop one first.") % Quests.MAX_TRACKED
		(card.get_child(0) as VBoxContainer).add_child(note)
		return
	Sound.play("ui_tap")
	_saved()


func _saved() -> void:
	if not _debug:
		SaveManager.save_local()
	_fill()


## A bar and its "n / goal" (the card's, or on the end of a builder button).
func _bar(progress: Array, numbers_below: bool) -> Control:
	var bar := ProgressBar.new()
	bar.max_value = maxi(int(progress[1]), 1)
	bar.value = int(progress[0])
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 3)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not numbers_below:
		return bar
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	var n := UiParts.small_label(DIM)
	n.text = "%d / %d" % [int(progress[0]), int(progress[1])]
	box.add_child(n)
	return box


func _icon(tex: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(16, 16) if tex != null and tex.get_width() > 16 else (tex.get_size() if tex != null else Vector2(9, 9))
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


# --- The builder: toward an achievement -----------------------------------------------

func _fill_builder() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	head.add_child(UiParts.small_button(tr("< Back"), func():
		_building = false
		_fill()))
	head.add_child(UiParts.line(tr("Toward an achievement"), 9, GOLD))
	add_child(head)
	var open := Quests.achievements_open(_save)
	if open.is_empty():
		add_child(UiParts.paragraph(tr("Every achievement is unlocked or already a quest."), 7, DIM))
		return
	for a in open:
		add_child(_achievement_button(a))


## A locked achievement: its medal and name, and on its right how far Sinoi
## has got (a bar over "n / goal").
func _achievement_button(a: Dictionary) -> Button:
	var id := str(a.id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func():
		Quests.add_achievement(_save, id)
		Sound.play("ui_tap")
		_building = false
		_saved())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 4
	row.offset_right = -4
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var pic := _icon(AchievementMedals.texture(a, "locked"))
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var name := UiParts.line(tr(str(a.get("name", id))), 7, Color("eef6fa"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name)
	var right := _bar(Quests.achievement_progress(_save, a), true)
	right.custom_minimum_size.x = 34
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(right)
	# The button grows with its words (a long name in a long language wraps).
	row.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(22.0, row.get_combined_minimum_size().y + 4.0))
	Explain.attach(b, tr(str(a.get("name", id))), tr(str(a.get("about", ""))), AchievementMedals.texture(a, "locked"))
	return b
