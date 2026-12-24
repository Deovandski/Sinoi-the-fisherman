extends Control
## Sinoi (issue #82): his level, XP and skills. Each level gives a skill
## point: Energy (+1 bar), Bartering (better market prices and loan rates)
## or Fish sense (where and when more fish bite). Opened from the Play
## map's bottom bar, where the Journal is too (issue #401).

var _save: Dictionary
var _head: VBoxContainer   # his level and points: above the list on a wide screen
var _list: ListPair


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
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
	top.add_child(UiParts.back_button(tr("< Map"), func(): get_tree().change_scene_to_file("res://scenes/play_map.tscn")))
	var title := UiParts.line(tr("Sinoi"), 10, Color("f3e3b3"))
	top.add_child(title)
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 4
	page.offset_right = -4
	page.offset_top = 18
	page.offset_bottom = -4
	TapSize.under_bar(page)
	page.add_theme_constant_override("separation", 4)
	add_child(page)
	_head = VBoxContainer.new()
	page.add_child(_head)
	# The skills, and what each does beside them on a wide screen.
	_list = ListPair.new()
	_list.turned.connect(_build)
	page.add_child(_list)
	_build()


func _build() -> void:
	for child in _head.get_children():
		_head.remove_child(child)
		child.queue_free()
	_list.clear()
	_head.visible = _list.wide()
	if _list.wide():
		_head.add_child(_level_box())
	else:
		_list.add({}, _level_box)   # upright it scrolls with the rest
	_skills()
	_list.done()


## His level, how far to the next one, and the points to spend.
func _level_box() -> VBoxContainer:
	var _box := VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	var p := Skills.progress(_save)
	var level := int(p.level)
	var need := Skills.xp_to_next(level)
	_box.add_child(_label(tr("Level %d") % level, 12, Color("ffd166")))
	var bar := ProgressBar.new()
	bar.max_value = need
	bar.value = int(p.xp)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := StyleBoxFlat.new()
	back.bg_color = Color("26324a")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("feae34")
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	_box.add_child(bar)
	_box.add_child(_label(tr("%d / %d XP to level %d. A fish is %d XP, a Hash fish %d.") % [int(p.xp), need, level + 1, Skills.xp_for({}), Skills.xp_for({"hash_of": ""})], 7, Color("9fc3d6")))
	var points := int(p.points)
	_box.add_child(_label(tr_n("%d skill point to spend", "%d skill points to spend", points) % points, 8, Color("63c74d") if points > 0 else Color("5a6988")))
	return _box


func _skills() -> void:
	_skill("energy", tr("Energy"), tr("A full battery lasts %d timehunks of fishing (+%d a point).") % [Skills.max_energy(_save), Skills.energy_per_point()])
	# The numbers come from data/skills.json, so tuning them keeps this right.
	var barter := Skills.level(_save, "barter")
	var market := roundi(Skills.barter_market() * 100.0)
	var loan := roundi(Skills.barter_loan() * 100.0)
	_skill("barter", tr("Bartering"), tr("Markets pay %d%% more; loan rates %d%% lower (a point: +%d%%, -%d%%).") % [barter * market, barter * loan, market, loan])
	var sensed := Skills.sensed(_save)
	var names := []
	for id in sensed:
		names.append(tr(str(FishCatalog.entry(str(id)).get("name", id))))
	var per_point := Skills.sense_per_point()
	var sense_text := tr_n("A sense for where and when %d more fish bites, and the weather one more day ahead, a point.", "A sense for where and when %d more fish bite, and the weather one more day ahead, a point.", per_point) % per_point
	if not names.is_empty():
		sense_text += " " + tr("Known: %s.") % ", ".join(names)
	var days := Skills.forecast_days(_save)
	if days > 0:
		sense_text += " " + tr_n("Weather: %d day ahead.", "Weather: %d days ahead.", days) % days
	_skill("sense", tr("Fish sense"), sense_text)
	# Danger sense (issue #253): what's waiting on the road.
	var danger := Skills.senses_danger(_save)
	var danger_text := tr("A sense for trouble on the road: first how much is waiting, then what it is, then how to slip past it.")
	if int(danger.slips) > 0:
		danger_text += " " + tr_n("Slips past %d encounter a trip.", "Slips past %d encounters a trip.", int(danger.slips)) % int(danger.slips)
	elif danger.names:
		danger_text += " " + tr("Knows what waits on the way.")
	elif danger.count:
		danger_text += " " + tr("Knows how much waits on the way.")
	_skill("danger", tr("Danger sense"), danger_text)
	# Hooking (issue #674): a light touch on the float.
	var nibble := Skills.nibble_seconds(_save)
	var hook_text := tr("A light touch on the float: first a tap on a nibble stops scaring the fish, then it brings the bite sooner, and a missed bite costs less energy.")
	if nibble > 0.0:
		hook_text += " " + tr("A tap on a nibble scares the fish: the bite comes %s s later.") % _seconds(nibble)
	elif nibble < 0.0:
		hook_text += " " + tr("A tap on a nibble brings the bite %s s sooner.") % _seconds(-nibble)
	else:
		hook_text += " " + tr("A tap on a nibble does nothing.")
	var miss := Skills.miss_bars(_save)
	if miss > 0.0:
		hook_text += " " + tr("A missed bite drains %d%% of his battery.") % maxi(Battery.share(miss, _save), 1)
	else:
		hook_text += " " + tr("A missed bite costs nothing.")
	_skill("hook", tr("Hooking"), hook_text)
	# The True King's blessing (issue #690).
	if TrueKing.met(_save):
		_more("king", tr("The True King's blessing"), Color("ffd166"), [tr("Every Sanbi Sinoi lands is a quality better. Never a Dock Sanbi.")])
	# The Safe Fishing Prayer's blessing, for the rest of the day (#752).
	if Prayer.blessed(_save):
		_more("prayer", tr("The sea listened"), Color("ffd166"), [tr("He drummed the Safe Fishing Prayer today: every fish fight starts a little fuller until he sleeps.")])
	# Trinkets from the White Roundies (issue #161).
	var mine := Roundies.owned(_save)
	if not mine.is_empty():
		var lines := [tr("Gifts from the White Roundies and trades with the Cruros. Any market buys them.")]
		for t in Roundies.keepsakes():
			var n := int(mine.get(str(t.id), 0))
			if n > 0:
				lines.append(tr("%s ×%d: %s") % [tr(str(t.name)), n, tr(str(t.about))])
		_more("trinkets", tr("Trinkets"), Color("f3e3b3"), lines)


## Something else he has: a title and its lines.
func _more(id: String, title: String, tint: Color, lines: Array) -> void:
	_list.add({"id": id, "text": title, "tint": tint}, func() -> Control:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		col.add_child(_label(title, 9, tint))
		for i in lines.size():
			col.add_child(_label(str(lines[i]), 7, Color("9fc3d6") if i == 0 else Color("d7e6ec")))
		return col)


## Seconds as words: "2", "1.5".
static func _seconds(s: float) -> String:
	return str(snappedf(s, 0.1)).trim_suffix(".0")


func _skill(key: String, name: String, effect: String) -> void:
	_list.add({"id": key, "text": name, "note": "%d/%d" % [Skills.level(_save, key), Skills.max_level(key)]}, _skill_card.bind(key, name, effect))


func _skill_card(key: String, name: String, effect: String) -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("16324a")
	style.border_color = Color("3d6680")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	panel.add_child(col)
	var row := HBoxContainer.new()
	var title := _label("%s  %d/%d" % [name, Skills.level(_save, key), Skills.max_level(key)], 9, Color("eef6fa"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var plus := UiParts.small_button("+", func():
		if Skills.spend(_save, key):
			if key == "energy":
				_save.play.energy = int(_save.play.get("energy", 0)) + Skills.energy_per_point()
			get_node("/root/SaveManager").save_local()
			Sound.play("ui_tap")
			_build())
	plus.disabled = not Skills.can_spend(_save, key)
	row.add_child(plus)
	col.add_child(row)
	col.add_child(_label(effect, 7, Color("c0cbdc")))
	return panel


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
