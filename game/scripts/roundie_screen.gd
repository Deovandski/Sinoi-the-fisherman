extends Control
## A White Roundie on the shore (issue #161; data/roundies.json, World Lore:
## Beasts, White Roundies). In winter one may haul itself onto the shore at
## Freeish, or sometimes Sanbi. Sinoi can give it fish from his backpack (up
## to three a day); the better the fish, the likelier it pays him back with a
## trinket. Tap it to rub its belly: the hair on its neck rumbles like a purr.
## Once a visit Sinoi can talk with it in gestures first (Roundie Trade,
## issue #756): understood, the next fish he gives is likelier to be paid
## back, and with a rarer trinket. The shore is the picture; feeding it and
## talking with it are tabs (ShopFrame, white paper chapter 16).

const ART := "res://assets/placeholder/characters/white_roundie"
const ART_H := 96.0

var _save: Dictionary
var _place := ""
var _bag: Backpack
var _frame: ShopFrame
var _note := ""
var _sprite: Sheet
var _art: Control
var _t := 0.0
var _tag := "idle"
var _tag_t := 0.0
var _talk: LandGameRun


func _ready() -> void:
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_place = str(_save.get("location", Travel.start()))
	_bag = Bags.backpack(_save.play)
	_frame = ShopFrame.new(tr("White Roundie"), tr("< Map"), func(): go_back(), Color("eef6fa"), Color("1a2130"))
	_frame.purse.visible = false   # nothing here costs balls
	_frame.fill = _fill
	add_child(_frame)
	# The shore in winter, and the Roundie at twice its size. Tap it to rub
	# its belly.
	_sprite = Sheet.open(ART)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(0, ART_H)
	_art.clip_contents = true
	_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_art.tooltip_text = tr("Rub its belly")
	_art.gui_input.connect(_on_art_input)
	_art.draw.connect(_draw_art)
	_frame.picture(_art, true)
	_build()


func pad_first() -> Control:
	return _frame.first()


## X (or F), where touch and the mouse press the Roundie itself.
func pad_shortcut() -> Array:
	return [tr("Rub its belly"), _rub] if Roundies.here(_save, _place) else []


func _process(delta: float) -> void:
	_t += delta
	_tag_t += delta
	if _tag != "idle" and _sprite != null and _tag_t >= _sprite.length(_tag) * (2.0 if _tag == "purr" else 1.0):
		_play("idle")
	_art.queue_redraw()


func _play(tag: String) -> void:
	_tag = tag
	_tag_t = 0.0


func _draw_art() -> void:
	var w := _art.size.x
	var h := _art.size.y
	# A pale winter sky, the grey sea, a snowy shore.
	_art.draw_rect(Rect2(0, 0, w, h * 0.45), Color("c0cbdc"))
	_art.draw_rect(Rect2(0, h * 0.45, w, h * 0.3), Color("5a6988"))
	for i in 6:
		var x := fposmod(i * 37.0 + _t * 6.0, w)
		_art.draw_line(Vector2(x, h * 0.5 + (i % 3) * 6), Vector2(x + 8, h * 0.5 + (i % 3) * 6), Color("8b9bb4"), 1.0)
	_art.draw_rect(Rect2(0, h * 0.75, w, h * 0.25), Color("ead4aa"))
	_art.draw_rect(Rect2(0, h * 0.75, w, 3), Color("ffffff"))
	if _sprite != null:
		var at := Vector2(roundf(w / 2.0 - _sprite.size.x), h - _sprite.size.y * 2.0 - 2.0)
		_art.draw_set_transform(at, 0.0, Vector2(2, 2))
		_sprite.draw(_art, _sprite.frame_at(_tag, _tag_t), Vector2.ZERO)
		_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _tag == "purr":
			var font := get_theme_default_font()
			var text := tr("Rrrrmmmm...")
			var p := at + Vector2(-4.0, 6.0 + sin(_tag_t * 30.0))
			_art.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color("181425"))
			_art.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffffff"))


## A tap on the Roundie: rub its belly; it rumbles.
func _on_art_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_rub()
		_art.accept_event()


func _rub() -> void:
	_play("purr")
	Sound.play("rumble")


func _build() -> void:
	_frame.clear_side()
	if not Roundies.here(_save, _place):
		_frame.say(tr("The shore is empty. White Roundies come up from Whiteland in winter."), Color("c0cbdc"))
		_frame.show_tabs([])
		return
	if _note != "":
		_frame.say(_note, Color("ffd166"))
	else:
		_frame.say(tr("A White Roundie hauled itself onto the shore, all the way from Whiteland. It can't speak Vraki, but it eyes your backpack and points its snout at the sea."), Color("c0cbdc"), 7)
		# The World Lore: Triangle's people keep them at a distance (issue #268).
		if (Roundies.config().get("wary", []) as Array).has(_place):
			_frame.say(tr("The locals keep well back from it. Sinoi doesn't."), Color("8b9bb4"), 7)
	var list := []
	# Roundie Trade (#756): talk in gestures first, once a visit.
	if Roundies.gifts_left(_save, _place) > 0 and not Roundies.understood(_save, _place) and not Roundies.talked(_save, _place):
		list.append({"id": "talk", "icon": HudIcons.icon("roundie"), "text": tr("Talk"), "color": Color("8fd3ff")})
	list.append({"id": "fish", "icon": FishCatalog.art("sanbi", 16), "text": tr("Give a fish"), "color": Color("ffd166"), "badge": str(_edible().size()) if not _edible().is_empty() and Roundies.gifts_left(_save, _place) > 0 else ""})
	_frame.show_tabs(list)


## The fish in his backpack: it eats fish, not junk (issue #349).
func _edible() -> Array:
	return _bag.fish().filter(func(p): return not Junk.is_junk(str(p.get("data", {}).get("fish", p.item))))


func _fill(id: String, body: VBoxContainer) -> void:
	if id == "talk":
		body.add_child(UiParts.paragraph(tr("Sinoi can talk with it in gestures, once a visit. Understood, it pays the next fish back more gladly."), 7, Color("c0cbdc")))
		body.add_child(UiParts.button(tr("Talk with it first ▶"), _start_talk))
		return
	var left := Roundies.gifts_left(_save, _place)
	if left <= 0:
		body.add_child(UiParts.paragraph(tr("It's full. It rolls onto its back for a belly rub. Maybe it'll eat again tomorrow."), 8, Color("eef6fa")))
		return
	body.add_child(UiParts.paragraph(tr_n("It will eat %d more fish today. The better the fish, the likelier it pays you back.", "It will eat %d more fish today. The better the fish, the likelier it pays you back.", left) % left, 7, Color("eef6fa")))
	if Roundies.understood(_save, _place):
		body.add_child(UiParts.paragraph(tr("It understood you. It'll pay the next fish back more gladly."), 7, Color("63c74d")))
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	for piece in _edible():
		var data: Dictionary = piece.get("data", {})
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 22)
		row.focus_mode = Control.FOCUS_NONE
		row.pressed.connect(_give.bind(piece))
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 3
		line.offset_right = -4
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 4)
		row.add_child(line)
		var icon := TextureRect.new()
		icon.texture = FishCatalog.art(str(data.get("fish", piece.item)), 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var what := UiParts.small_label(Color("eef6fa"))
		var quality: String = names[clampi(int(data.get("quality", 0)), 0, names.size() - 1)]
		what.text = tr("Give: %s") % ("%s, %s, %.0f cm" % [FishCatalog.piece_name(piece), tr(quality), float(data.get("size_cm", 0))])
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(what)
		body.add_child(row)
	if _bag.fish().is_empty():
		body.add_child(UiParts.paragraph(tr("Your backpack is empty. Go fishing and come back with something for it."), 7, Color("8b9bb4")))


## Roundie Trade over the shore (#756): its gestures, then back to the list.
func _start_talk() -> void:
	if _talk != null:
		return
	_talk = LandGameRun.new()
	_talk.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_talk)
	_talk.finished.connect(func(won: bool):
		Roundies.record_talk(_save, _place, won)
		if won:
			Achievements.count(_save, "land_won")
			Achievements.add_to_set(_save, "land_games", "talk_with_a_roundie")
		_note = tr("It understood you! It'll pay the next fish back more gladly.") if won else tr("It tilts its head, puzzled. Maybe the fish will do the talking.")
		get_node("/root/SaveManager").save_local()
		_talk.queue_free()
		_talk = null
		_build())
	_talk.start("talk_with_a_roundie", tr("White Roundie"))


## Back while talking: the talk plays out.
func go_back() -> bool:
	if _talk != null:
		return true
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
	return true


func _give(piece: Dictionary) -> void:
	var got := Roundies.give(_save, piece.get("data", {}), Roundies.gift_rng(_save, _place))
	if not bool(got.ok):
		return
	_bag.remove(piece)
	_save.play.backpack = _bag.to_dict()
	_play("eat")
	Sound.play("splash")
	var trinket := str(got.trinket)
	if trinket != "":
		var t := Roundies.trinket(trinket)
		_note = tr("It gulps the fish down, then nudges something across the sand to you: %s!") % tr(str(t.get("name", trinket)))
		Sound.play("fanfare")
	else:
		_note = tr("It gulps the fish down and rumbles happily.")
	get_node("/root/SaveManager").save_local()
	_build()
