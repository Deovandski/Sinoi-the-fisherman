extends Control
## The Half-Cruro guild's house in Sanbi (white paper chapter 9, "The
## Half-Cruro guild"; HalfCruros). Zico waves his notebook at the counter and
## Kiko writes behind him: neither can speak. Three tabs (ShopFrame): the
## week's good turns and, for a friend, a parcel to carry; where the guild's
## boats go; and what the guild is.

const ZICO := "res://assets/placeholder/characters/zico"
const KIKO := "res://assets/placeholder/characters/kiko"
const COLOUR := Color("e8c04a")

var _save: Dictionary
var _bag: Backpack
var _frame: ShopFrame
var _zico: Sheet
var _kiko: Sheet
var _art: Control
var _t := 0.0
var _first := false   # his first time here
var _note := ""
var _paid := []   # the pearls in the note


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_bag = Bags.backpack(_save.play)
	Sound.music_for("world")
	_first = HalfCruros.say_hi(_save)
	if _first:
		SaveManager.save_local()
	_frame = ShopFrame.new(tr("Half-Cruro guild"), tr("< Map"), _to_map, COLOUR, Color("2a1f1c"))
	_frame.fill = _fill
	add_child(_frame)
	_zico = Sheet.open(ZICO)
	_kiko = Sheet.open(KIKO)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(160, 128)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_them)
	_frame.picture(_art)
	_build()


func pad_first() -> Control:
	return _frame.first()


func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()


## Zico in front, twice the size; Kiko behind him, a little in the dark.
func _draw_them() -> void:
	_art.draw_set_transform(Vector2(-12, 0), 0.0, Vector2(2, 2))
	if _kiko != null:
		_kiko.draw(_art, _kiko.frame_at("write", _t, true), Vector2.ZERO)
	_art.draw_set_transform(Vector2(44, 0), 0.0, Vector2(2, 2))
	if _zico != null:
		_zico.draw(_art, _zico.frame_at("hi", _t, true), Vector2.ZERO)
	_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _build() -> void:
	_frame.clear_side()
	var hearts := HBoxContainer.new()
	hearts.add_theme_constant_override("separation", 3)
	hearts.alignment = BoxContainer.ALIGNMENT_CENTER
	hearts.mouse_filter = Control.MOUSE_FILTER_STOP
	hearts.add_child(HeartRow.new(HalfCruros.hearts(_save), HalfCruros.max_hearts()))
	_frame.side.add_child(hearts)
	Explain.attach(hearts, func() -> Dictionary:
		return {"title": Factions.name_of(HalfCruros.WHO), "text": Factions.about(HalfCruros.WHO)})
	_frame.say(tr("Zico holds up his notebook: \"%s\"") % _zico_says(), Color("f3e3b3"), 7)
	if _note != "":
		_frame.side.add_child(Money.text(_note, _paid, 7, Color("ffd166")))
	var ready := HalfCruros.turns(_save).filter(func(t): return HalfCruros.can_do(_save, _bag, str(t.id))).size() + (1 if HalfCruros.can_carry(_save) else 0)
	_frame.show_tabs([
		{"id": "turns", "icon": HudIcons.icon("notice"), "text": tr("Good turns"), "color": COLOUR, "badge": str(ready) if ready > 0 else ""},
		{"id": "boats", "icon": HudIcons.icon("deck" if HalfCruros.friend(_save) else "lock"), "text": tr("Boats"), "color": Color("7ec8e8")},
		{"id": "guild", "icon": HudIcons.icon("heart"), "text": tr("The guild"), "color": Color("ff8fa8")},
	])


## What Zico writes: how well they know Sinoi.
func _zico_says() -> String:
	if HalfCruros.family(_save):
		return tr("you family. cheap boat")
	if HalfCruros.friend(_save):
		return tr("boat ok for you now!! Kiko say")
	return tr("hi! you fish man. we need things") if _first else tr("hi again! more things pls")


func _fill(id: String, body: VBoxContainer) -> void:
	match id:
		"turns":
			for t in HalfCruros.turns(_save):
				body.add_child(_turn_row(t))
			if HalfCruros.friend(_save) or HalfCruros.parcel(_save) != "":
				body.add_child(_parcel_row())
			body.add_child(UiParts.paragraph(tr("New ones every Freeday. They pay the market's price."), 7, Color("c0cbdc")))
		"boats":
			_boats(body)
		_:
			body.add_child(UiParts.paragraph(tr("Kiko left the swamp and started the guild for every Cruro who wants another life. They come with nothing, not even a name."), 8, Color("eef6fa")))
			body.add_child(UiParts.paragraph(tr("Cruros can't speak, so the guild writes. Zico does the hellos."), 7, Color("c0cbdc")))


func _turn_row(t: Dictionary) -> Control:
	var id := str(t.id)
	var n := int(t.count)
	var title := tr("Something to write with")
	var words := tr("Ink, a feather or an old journal, for a newcomer who can't speak. The market sells Black Ink.")
	var icon := FishCatalog.art("junk_black_ink", 16)
	if id == "dinner":
		title = tr("Dinner for the newcomers")
		words = tr_n("%d fish, any kind but Hash. No greens.", "%d fish, any kind but Hash. No greens.", n) % n
		icon = FishCatalog.art("sabala", 16)
	var b: Button
	if bool(t.done):
		b = _button(tr("Done"))
	elif HalfCruros.can_do(_save, _bag, id):
		b = _button(tr("Hand over"), _do_turn.bind(id))
	else:
		b = _button(tr("Have %s/%d") % [str(HalfCruros.payers(_save, _bag, id).size()), n])
	return _row(icon, title, words, b)


func _parcel_row() -> Control:
	var to := HalfCruros.parcel(_save)
	var b: Button
	if to != "":
		b = _button(tr("With you"))
	elif HalfCruros.can_carry(_save):
		to = HalfCruros.parcel_to(_save)
		b = _button(tr("Take it"), _carry)
	else:
		to = HalfCruros.parcel_to(_save)
		b = _button(tr("Done"))
	return _row(HudIcons.icon("deck"), tr("A parcel for %s") % tr(to), tr("By any way he likes. It takes no room."), b)


## Where the boats go from here: the days and what he'd pay.
func _boats(body: VBoxContainer) -> void:
	var from := str(HalfCruros.config().get("place", ""))
	for to in HalfCruros.config().get("parcel", {}).get("to", []):
		var trip := Travel.trip_for(from, str(to), "half_cruro")
		var days := int(trip.get("circles", 0))
		var cost := Money.new(Travel.price_for(_save, trip, "half_cruro"), 8, COLOUR)
		body.add_child(_row(HudIcons.icon("deck"), tr("%s to %s") % [tr(from), tr(str(to))], tr_n("%d day.", "%d days.", days) % days, cost))
	body.add_child(UiParts.paragraph(HalfCruros.boat_words(_save), 7, Color("7fe0a0") if HalfCruros.friend(_save) else Color("ffb0a0")))
	body.add_child(UiParts.paragraph(tr("Only between Sanbi, Cruro and Tastyleaf, both ways. Pick it on the world map."), 7, Color("c0cbdc")))


## A button; with nothing to do it's off.
func _button(words: String, on_press := Callable()) -> Button:
	var b := UiParts.small_button(words, on_press if on_press.is_valid() else func(): pass)
	b.disabled = not on_press.is_valid()
	return b


func _row(icon: Texture2D, title: String, words: String, tail: Control) -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("3d2b25")
	style.border_color = Color("7a5136")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	var pic := TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(16, 16)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiParts.line(title, 8, Color("ffd166")))
	col.add_child(UiParts.paragraph(words, 7, Color("eef6fa")))
	row.add_child(col)
	tail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tail)
	return panel


func _do_turn(id: String) -> void:
	var was := HalfCruros.friend(_save)
	var got := HalfCruros.do_turn(_save, _bag, id)
	if not bool(got.get("ok", false)):
		return
	SaveManager.save_local()
	Sound.play("coin")
	_paid = [int(got.kept)]
	_note = tr("Handed over for %s.")
	if int(got.kept) < int(got.pearls):
		_note += " " + tr("Forway took its share.")
	_hearts_filled(int(got.hearts), was)
	_build()


func _hearts_filled(n: int, was_friend: bool) -> void:
	if n <= 0:
		return
	Sound.play("fanfare")
	_note += " " + tr("+♥ The Half-Cruros like Sinoi more.")
	if HalfCruros.friend(_save) and not was_friend:
		_note += " " + tr("Their boat is open to him.")


func _carry() -> void:
	if HalfCruros.carry(_save):
		SaveManager.save_local()
		Sound.play("ui_tap")
		_paid = []
		_note = tr("He hands it over when he gets there.")
		_build()


func _to_map() -> void:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
