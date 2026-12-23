extends Control
## Achievements (issue #136): every achievement, unlocked ones first lit, the
## rest dim with how far along Sinoi is (a bar for the ones that take many
## steps). Opened from the home screen. The list: data/achievements.json.
## Grouped by type (issue #678; Deovandski: "group the achievements by type and
## have those as buttons on the page that then the user clicks and the related
## achievements appear below"): a tab for each group, its list below.

var _save: Dictionary
var _box: VBoxContainer
var _summary: Label
var _scroll: ScrollContainer
static var _tab := 0   # the group open, kept while the game runs


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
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
	var title := UiParts.line(tr("Achievements"), 9, Color("f3e3b3"))
	top.add_child(title)
	var tally := UiParts.line(tr("%d of %d") % [Achievements.unlocked_count(_save), Achievements.all().size()], 8, Color("feae34"))
	top.add_child(tally)

	var groups := Achievements.groups()
	_tab = clampi(_tab, 0, maxi(groups.size() - 1, 0))
	# Under the top bar: a button for each group (they wrap onto a second
	# line on a narrow phone), the open group's tally, and its list.
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 4
	page.offset_right = -4
	page.offset_top = 18
	page.offset_bottom = -2
	TapSize.under_bar(page)
	page.add_theme_constant_override("separation", 2)
	add_child(page)
	var tabs := UiParts.flow_row(2, true)
	page.add_child(tabs)
	for i in groups.size():
		var g: Dictionary = groups[i]
		var b := UiParts.small_button(tr(str(g.name)), func():
			_tab = i
			Sound.play("ui_tap")
			_fill())
		b.icon = HudIcons.icon(str(g.icon))
		b.toggle_mode = true
		b.add_to_group("achievement_tabs")
		tabs.add_child(b)
	_summary = UiParts.small_label(Color("9fc3d6"))
	page.add_child(_summary)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	_scroll.add_child(_box)
	_fill()


## The open group's achievements, and how many of them are unlocked.
func _fill() -> void:
	for c in _box.get_children():
		c.queue_free()
	var groups := Achievements.groups()
	var list := Achievements.all() if groups.is_empty() else Achievements.in_group(str(groups[_tab].id))
	var done := 0
	for a in list:
		if Achievements.is_unlocked(_save, str(a.id)):
			done += 1
		_box.add_child(_row(a))
	var tabs := get_tree().get_nodes_in_group("achievement_tabs")
	for i in tabs.size():
		# The open group's button lit, the others dimmed.
		(tabs[i] as Button).set_pressed_no_signal(i == _tab)
		(tabs[i] as Button).modulate = Color.WHITE if i == _tab else Color(0.6, 0.6, 0.68)
	if not groups.is_empty():
		_summary.text = tr("%s: %d of %d") % [tr(str(groups[_tab].name)), done, list.size()]
	_scroll.scroll_vertical = 0


func _row(a: Dictionary) -> PanelContainer:
	var id := str(a.id)
	var done := Achievements.is_unlocked(_save, id)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1d3349") if done else Color("16202e")
	style.border_color = Color("feae34") if done else Color("3a4466")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)
	# A hidden one (issue #513) keeps its secret until it's unlocked.
	var hidden := bool(a.get("hidden", false)) and not done
	row.add_child(_medal(a, "unlocked" if done else ("hidden" if hidden else "locked")))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(_label(tr("Hidden achievement") if hidden else tr(str(a.get("name", id))), 9, Color("f3e3b3") if done else Color("c0cbdc")))
	col.add_child(_label(tr("Keep playing to find out.") if hidden else tr(str(a.get("about", ""))), 7, Color("d7e6ec") if done else Color("8b9bb4")))
	if done:
		col.add_child(_label(tr("Unlocked %s") % str(Achievements.record(_save).unlocked[id]), 6, Color("63c74d")))
	elif Achievements.incremental(a):
		var have := Achievements.progress(_save, a)
		var need := Achievements.goal(a)
		var bar := ProgressBar.new()
		bar.max_value = need
		bar.value = have
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 4)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("243447")
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("feae34")
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		col.add_child(bar)
		col.add_child(_label("%d / %d" % [have, need], 6, Color("8b9bb4")))
	return card


## A small medal: gold when unlocked, a grey ring when not.
## The achievement's medal (issue #517), grey until it's earned.
func _medal(a: Dictionary, state: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = AchievementMedals.texture(a, state)
	t.custom_minimum_size = Vector2(AchievementMedals.SIZE, AchievementMedals.SIZE)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(80, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
