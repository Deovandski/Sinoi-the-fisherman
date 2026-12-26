class_name ScientistPanel
extends Control
## Forway's scientist (issue #721): she sits at her table at the top (a Luny
## look-alike in Forway's black, holding a vial up to the light), and below
## are this month's requests. Each card lists what she wants and how many,
## ticks off what's in the backpack, says about what it pays (three times
## Forway's market) and hands it over when he carries all of it. Its pin makes
## it a quest and tracks it, and stops tracking it when pressed again. Back
## closes it.
##
##   var lab := ScientistPanel.open(self)
##   lab.closed.connect(func(): ...)

signal closed

var _save: Dictionary
var _bag: Backpack
var _box: VBoxContainer
var _pic: TextureRect
var _frame := 0
var _note := ""


static func open(from: Node) -> ScientistPanel:
	var panel := ScientistPanel.new()
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	return panel


static func frame(n: int) -> Texture2D:
	return Art.tex("res://assets/placeholder/characters/scientist_%d.png" % posmod(n, 2))


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_bag = Bags.backpack(_save.play)
	var bg := ColorRect.new()
	bg.color = Color("1b1a24")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), close))
	top.add_child(UiParts.line(tr("Scientist"), 9, Color("f3e3b3")))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	scroll.follow_focus = true
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_box)
	# Her vial, green then blue (two frames, like the tailor's sewing).
	var tick := Timer.new()
	tick.wait_time = 0.9
	tick.autostart = true
	tick.timeout.connect(func():
		_frame += 1
		if _pic != null and is_instance_valid(_pic):
			_pic.texture = frame(_frame))
	add_child(tick)
	move_to_front()
	_build()


func close() -> void:
	get_node("/root/SaveManager").save_local()
	closed.emit()
	queue_free()


## Where a controller starts: a request he can hand over, else the first pin.
func pad_first() -> Control:
	var first: Control = null
	for b in _box.find_children("*", "Button", true, false):
		if b.has_meta("hand_over") and not b.disabled:
			return b
		if first == null and b.has_meta("quest_pin"):
			first = b
	return first


func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var band := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("2a2740")
	st.border_color = Color("5a6988")
	st.set_border_width_all(1)
	st.set_content_margin_all(3)
	band.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	band.add_child(row)
	_pic = TextureRect.new()
	_pic.texture = frame(_frame)
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_pic.custom_minimum_size = Vector2(48, 48)
	row.add_child(_pic)
	var words := UiParts.paragraph(tr("Bring me all of one request at once, and Forway pays three times its market for it. New requests every month."), 7, Color("d7e6ec"))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_box.add_child(band)
	_box.add_child(Money.text(tr("Purse: %s"), [int(_save.get("pearls", 0))], 7, Color("ffd166")))
	if _note != "":
		_box.add_child(UiParts.paragraph(_note, 8, Color("63c74d")))
	var day := int(_save.play.get("day", 1))
	if not Science.open_on(day):
		_box.add_child(UiParts.paragraph(tr("Closed on Forrday. Come back tomorrow."), 8, Color("f6a66f")))
	var n := 0
	for r in Science.requests(_save):
		n += 1
		_box.add_child(_card(r, n))


func _card(r: Dictionary, n: int) -> PanelContainer:
	var card := PanelContainer.new()
	var can_give := Science.can_hand_over(_save, _bag, r)
	var done := Science.done(_save, r)
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color("262435")
	cs.border_color = Color("63c74d") if can_give else (Color("5a6988") if done else Color("8b6d9c"))
	cs.set_border_width_all(1)
	cs.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", cs)
	card.set_meta("request", str(r.id))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	col.add_child(UiParts.line(tr("Request %d") % n, 8, Color("f3e3b3")))
	for it in r.items:
		var id := str(it.id)
		var have := Science.carried(_bag, id).size()
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		var ic := TextureRect.new()
		ic.texture = FishCatalog.art(id, 16)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		FishTap.attach(ic, id)   # a tap: the fish pop-up (#940); junk and Hash pieces do nothing
		line.add_child(ic)
		var text := tr("%s ×%d") % [Science.item_name(id), int(it.count)]
		if have >= int(it.count):
			text += " " + tr("(in the backpack)")
		var label := UiParts.line(text, 7, Color("63c74d") if have >= int(it.count) else Color("c0cbdc"))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		col.add_child(line)
	if done:
		col.add_child(UiParts.paragraph(tr("Handed over. She'll have new requests next month."), 7, Color("5a6988")))
		return card
	col.add_child(Money.text(tr("Pays about %s (three times Forway's market)"), [Science.estimate(_save, r)], 7, Color("ffd166")))
	var b := UiParts.button(tr("Hand over") if can_give else tr("Not all in the backpack"), func(): _hand_over(r), 8)
	b.disabled = not can_give
	b.set_meta("hand_over", str(r.id))
	col.add_child(b)
	if Science.can_be_quest(_save, r):
		col.add_child(_pin(r, col))
	return card


## The pin under a request: makes it a quest, tracked on the map and while he
## fishes; pressed again, it stops (the quest stays in the Journal). It changes
## in place, so the list keeps its place and a controller its selection.
func _pin(r: Dictionary, col: VBoxContainer) -> Button:
	var b := FitButton.new("", 8)
	b.set_meta("quest_pin", str(r.id))
	var show := func():
		var on := bool(Science.quest_of(_save, r).get("tracked", false))
		b.text = tr("Pinned as a quest") if on else tr("Pin as a quest")
		b.icon = HudIcons.icon("pushpin" if on else "pushpin_off")
	show.call()
	b.pressed.connect(func():
		var old := col.get_node_or_null("PinNote")
		if old != null:
			col.remove_child(old)
			old.queue_free()
		var on := bool(Science.quest_of(_save, r).get("tracked", false))
		if Quests.track(_save, Science.add_quest(_save, r), not on):
			Sound.play("ui_tap")
		else:
			# Five already: it's a quest, and waits in the Journal.
			Sound.play("error")
			var note := UiParts.paragraph(tr("It's in the Journal's quests. You're tracking %d already: stop one there first.") % Quests.MAX_TRACKED, 7, Color("f6757a"))
			note.name = "PinNote"
			col.add_child(note)
		get_node("/root/SaveManager").save_local()
		show.call())
	Explain.attach(b, tr("Pin as a quest"), tr("Makes this request a quest in the Journal and tracks it: what she wants shows on the world map and while you fish. Press again to stop tracking it."), HudIcons.icon("pushpin"))
	return b


func _hand_over(r: Dictionary) -> void:
	var got := Science.hand_over(_save, _bag, r)
	if got.is_empty():
		return
	Sound.play("coins")
	_note = tr("She takes notes and pays you. +%d XP.") % int(got.xp)
	if int(got.levels) > 0:
		_note += " " + tr("Level up! Level %d") % int(Skills.progress(_save).level)
	get_node("/root/SaveManager").save_local()
	_build()
