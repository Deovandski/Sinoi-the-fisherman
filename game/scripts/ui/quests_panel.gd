class_name QuestsPanel
extends OverlayPanel
## The Quests list, opened from the Journal's bottom right (issue #723;
## Deovandski: "That way users can pin quests and do those at whatever thing
## they want to do. The idea of the game here is to not got rail the user
## towards something."). Rules: Quests (scripts/map/quests.gd).
## - Each quest is a card: its icon, its title, what it says (balls drawn in),
##   a bar toward an achievement's goal; Pin or Unpin, Done for the player's
##   own goal, Remove to ignore it. A gold frame marks news.
## - Pinned quests come first, finished ones last.
## - Add a quest opens the builder: toward an achievement (one not unlocked
##   yet), or a goal the player writes.
## Closing it marks every quest seen, so the gold dots go.
##
##   var p := OverlayPanel.open(QuestsPanel.new(), self) as QuestsPanel
##   p.closed.connect(_refresh)

signal closed

const GOLD := Color("ffd166")
const FRAME := Color("3d5596")
const DIM := Color("8b9bb4")

var _save: Dictionary
var _building := false
var _goal: LineEdit


func build() -> void:
	super.build()
	_save = SaveManager.data
	_fill()


func close() -> void:
	Quests.seen(_save)
	SaveManager.save_local()
	closed.emit()
	super.close()


func _fill() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if _building:
		_fill_builder()
	else:
		_fill_list()
	_center.call_deferred()


# --- The list -------------------------------------------------------------------------

func _fill_list() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	var pic := TextureRect.new()
	pic.texture = HudIcons.icon("quest")
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(pic)
	var title := UiParts.line(tr("Quests"), 10, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := UiParts.small_button("X", close)
	x.add_to_group("close_button")
	head.add_child(x)
	box.add_child(head)
	box.add_child(UiParts.paragraph(tr("Pin the ones you care about and ignore the rest. Nothing here is required, and nothing runs out."), 7, Color("c0cbdc")))
	var add := UiParts.button(tr("Add a quest"), func():
		_building = true
		_fill())
	box.add_child(add)
	var quests := Quests.ordered(_save)
	if quests.is_empty():
		box.add_child(UiParts.paragraph(tr("No quests yet. The game adds some as things happen, and you can add your own."), 7, DIM))
		return
	var finished_shown := false
	for q in quests:
		if str(q.state) != Quests.OPEN and not finished_shown:
			finished_shown = true
			var line := UiParts.small_label(DIM)
			line.text = tr("Finished")
			box.add_child(line)
		box.add_child(_card(q))
	if PadInput.uses_buttons():
		add.grab_focus.call_deferred()


func _card(q: Dictionary) -> Control:
	var open := str(q.state) == Quests.OPEN
	var v := Quests.view(_save, q)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("16203a") if open else Color("121a2c")
	style.border_color = GOLD if bool(q.get("news", false)) else (FRAME if open else Color("2c3e56"))
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	var pic := TextureRect.new()
	pic.texture = v.icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(16, 16) if (v.icon as Texture2D).get_width() > 16 else Vector2(v.icon.get_width(), v.icon.get_height())
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(pic)
	var name := UiParts.line(str(v.title), 8, (GOLD if bool(q.get("pinned", false)) else Color("eef6fa")) if open else DIM)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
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
		var bar := ProgressBar.new()
		bar.max_value = int(progress[1])
		bar.value = int(progress[0])
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 3)
		col.add_child(bar)
		var n := UiParts.small_label(DIM)
		n.text = "%d / %d" % [int(progress[0]), int(progress[1])]
		col.add_child(n)
	var row := UiParts.flow_row(3)
	var id := int(q.id)
	if open:
		row.add_child(UiParts.small_button(tr("Unpin") if bool(q.get("pinned", false)) else tr("Pin"), func():
			Quests.pin(_save, id, not bool(q.get("pinned", false)))
			_saved()))
		if str(q.kind) == "goal":
			row.add_child(UiParts.small_button(tr("Done"), func():
				Quests.finish(_save, id)
				Sound.play("ui_tap")
				_saved()))
	row.add_child(UiParts.small_button(tr("Remove"), func():
		Quests.remove(_save, id)
		_saved()))
	col.add_child(row)
	return card


func _saved() -> void:
	SaveManager.save_local()
	_fill()


# --- The builder ----------------------------------------------------------------------

func _fill_builder() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 3)
	head.add_child(UiParts.small_button(tr("< Back"), func():
		_building = false
		_fill()))
	head.add_child(UiParts.line(tr("New quest"), 9, GOLD))
	box.add_child(head)
	# A goal of the player's own.
	box.add_child(_section(tr("Your own goal")))
	_goal = LineEdit.new()
	_goal.placeholder_text = tr("What do you want to do?")
	_goal.max_length = 80
	_goal.add_theme_font_size_override("font_size", 7)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.text_submitted.connect(func(_t): _add_goal())
	box.add_child(_goal)
	box.add_child(UiParts.button(tr("Add this goal"), _add_goal))
	# A step toward an achievement.
	box.add_child(_section(tr("Toward an achievement")))
	var open := Quests.achievements_open(_save)
	if open.is_empty():
		box.add_child(UiParts.paragraph(tr("Every achievement is unlocked or already a quest."), 7, DIM))
		return
	for a in open:
		box.add_child(_achievement_button(a))


func _section(text: String) -> Control:
	var l := UiParts.small_label(GOLD)
	l.text = text
	return l


func _achievement_button(a: Dictionary) -> Button:
	var id := str(a.id)
	var b := UiParts.button(tr(str(a.get("name", id))), func():
		Quests.add_achievement(_save, id)
		Sound.play("ui_tap")
		_building = false
		_saved())
	b.icon = AchievementMedals.texture(a, "locked")
	b.add_theme_constant_override("icon_max_width", 16)   # a medal at half its 32 px
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.tooltip_text = tr(str(a.get("about", "")))
	b.add_theme_font_size_override("font_size", 7)
	return b


func _add_goal() -> void:
	if _goal == null or Quests.add_goal(_save, _goal.text) == 0:
		return
	Sound.play("ui_tap")
	_building = false
	_saved()
