extends Control
## Barter with a Cruro (issue #206): Cruro has no market. A Cruro behind a
## driftwood counter keeps today's offers in his journal (Cruros can't speak,
## only grunt; the smart ones write). Each offer wants some of one fish (a
## Hash fish counts for half) and gives another fish, a trinket or a
## treasure. Fish he gives go to the backpack's hand. Some offers want junk a
## Cruro likes, and some give gear (issue #958). Every trade fills his hearts
## (issue #959): more hearts, he asks less, gives more, and is kinder about
## Hash, shiny and young fish.

const ART := "res://assets/placeholder/characters/cruro"

var _save: Dictionary
var _place := ""
var _bag: Backpack
var _box: VBoxContainer
var _note: Label
var _cruro: Sheet
var _art: Control
var _t := 0.0
var _tag := "write"
var _tag_t := 0.0


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_bag = Bags.backpack(_save.play)
	Sound.music_for("world")
	var bg := ColorRect.new()
	bg.color = Color("1b2a22")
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
	top.add_child(UiParts.back_button(tr("< Map"), _to_map))
	var title := UiParts.line(tr("Barter with a Cruro"), 9, Color("7ed89a"))
	top.add_child(title)
	# The Cruro, at twice the size: writing, grunting, nodding.
	_cruro = Sheet.open(ART)
	_art = Control.new()
	_art.anchor_left = 0.5
	_art.anchor_right = 0.5
	_art.offset_left = -64
	_art.offset_right = 64
	_art.offset_top = 16
	_art.offset_bottom = 144
	TapSize.under_bar(_art)
	_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_art.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_play("grunt"))
	_art.draw.connect(_draw_cruro)
	add_child(_art)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 146
	scroll.offset_bottom = -4
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_box)
	_note = _label("", 7, Color("ffd166"))
	_build()
	_play("grunt")


func _process(delta: float) -> void:
	_t += delta
	_tag_t += delta
	if _tag != "write" and _cruro != null and _tag_t >= _cruro.length(_tag):
		_tag = "write"
		_tag_t = 0.0
	_art.queue_redraw()


func _play(tag: String) -> void:
	_tag = tag
	_tag_t = 0.0
	if tag == "grunt":
		Sound.play("ui_tap")


func _draw_cruro() -> void:
	if _cruro == null:
		return
	_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	_cruro.draw(_art, _cruro.frame_at(_tag, _tag_t if _tag != "write" else _t, _tag == "write"), Vector2.ZERO)
	_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _tag == "grunt":
		var font := ThemeDB.fallback_font
		_art.draw_string_outline(font, Vector2(0, 22), tr("*grunt*"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("181425"))
		_art.draw_string(font, Vector2(0, 22), tr("*grunt*"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("eef6fa"))


func _build() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		if child != _note:
			child.queue_free()
	var hearts := HBoxContainer.new()
	hearts.add_theme_constant_override("separation", 3)
	hearts.mouse_filter = Control.MOUSE_FILTER_STOP
	var who := UiParts.small_label(Color("c0cbdc"))
	who.text = tr("Cruro")
	hearts.add_child(who)
	hearts.add_child(HeartRow.new(Barter.hearts(_save, _place), Barter.max_hearts()))
	_box.add_child(hearts)
	Explain.attach(hearts, func() -> Dictionary:
		return {"title": tr("Cruro hearts"), "text": tr("Every trade makes friends with this Cruro, and his hearts fill up to %d. The more hearts, the fewer things he asks for, the better what he gives, and the more a Hash, shiny or young fish counts.") % Barter.max_hearts()})
	_box.add_child(_label(tr("Cruros can't talk, but this one writes. Today's trades, from his journal:"), 7, Color("c0cbdc")))
	for offer in Barter.offers(_save, _place):
		_box.add_child(_offer_row(offer))
	_box.add_child(_label(tr("A Hash fish counts as half: not every Cruro wants to eat one. Fish he gives go in your backpack."), 7, Color("8b9bb4")))
	_box.add_child(_label(tr("Cruros love ink, feathers, books to write in and shiny things, even the junk no market wants."), 7, Color("8b9bb4")))
	_box.add_child(_note)


func _offer_row(offer: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("223a2c")
	style.border_color = Color("3e6b4c")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	panel.add_child(row)
	var junk := str(offer.get("want_kind", "")) == "junk"
	var want := _icon(FishCatalog.art(str(offer.want), 16))
	if not junk:
		FishTap.attach(want, str(offer.want))   # a tap: the fish pop-up (#940)
	row.add_child(want)
	var want_name := tr(str((Junk.entry(str(offer.want)) if junk else FishCatalog.entry(str(offer.want))).get("name", offer.want)))
	var words := UiParts.paragraph("", 7, Color("eef6fa"))
	words.text = tr("%d %s for %s") % [int(offer.count), want_name, _give_name(offer)]
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	if str(offer.kind) == "fish":
		var give := _icon(FishCatalog.art(str(offer.give), 16))
		FishTap.attach(give, str(offer.give))
		row.add_child(give)
	elif str(offer.kind) == "gear":   # issue #958: hold it to compare with yours
		var gear := _icon(Gear.icon(str(offer.give)))
		gear.mouse_filter = Control.MOUSE_FILTER_STOP
		Explain.attach(gear, func() -> Dictionary: return Explainers.gear(_save, {"item": str(offer.give)}))
		row.add_child(gear)
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 7)
	b.focus_mode = Control.FOCUS_NONE
	if bool(offer.done):
		b.text = tr("Done")
		b.disabled = true
	elif Barter.owns_gear(_bag, offer):
		b.text = tr("You have it")
		b.disabled = true
	elif Barter.can_take(_bag, offer):
		b.text = tr("Trade")
		b.pressed.connect(_trade.bind(offer))
	else:
		var have := Barter.have(_bag, offer)
		b.text = tr("Have %s/%d") % [("%.1f" % have).trim_suffix(".0"), int(offer.count)]
		b.disabled = true
	row.add_child(b)
	return panel


func _give_name(offer: Dictionary) -> String:
	var give := str(offer.give)
	match str(offer.kind):
		"fish":
			var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
			var quality: String = names[clampi(int(offer.get("quality", 0)), 0, names.size() - 1)]
			return tr("a %s %s") % [tr(quality), tr(str(FishCatalog.entry(give).get("name", give)))]
		"gear":
			return tr(str(Gear.entry(give).get("name", give)))
	var item := Roundies.trinket(give)
	return tr(str(item.get("name", give)))


func _trade(offer: Dictionary) -> void:
	var done := Barter.take(_save, _bag, offer)
	if not bool(done.get("ok", false)):
		if str(done.get("why", "")) == "room":
			_note.text = tr("No room in your backpack for the %s. Make some and come back.") % _give_name(offer)
			_play("grunt")
		return
	SaveManager.save_local()
	Sound.play("coin")
	_play("nod")
	if int(done.get("hearts", 0)) > 0:
		Sound.play("fanfare")
	if str(offer.kind) == "fish":
		_note.text = tr("Traded. The %s is in your backpack's hand: pack it on the map.") % tr(str(FishCatalog.entry(str(offer.give)).get("name", offer.give)))
	elif str(offer.kind) == "gear":
		_note.text = tr("Traded. The %s is in your backpack.") % _give_name(offer)
	else:
		var item := Roundies.trinket(str(offer.give))
		_note.text = tr("Traded for the %s. %s Any market buys it.") % [tr(str(item.get("name", offer.give))), tr(str(item.get("about", "")))]
	if int(done.get("hearts", 0)) > 0:
		_note.text += " " + tr("+♥ This Cruro likes Sinoi more: %d of %d hearts.") % [Barter.hearts(_save, _place), Barter.max_hearts()]
	_build()


func _icon(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.custom_minimum_size = Vector2(16, 16)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _to_map() -> void:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
