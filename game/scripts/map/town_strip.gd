class_name TownStrip
extends PanelContainer
## The town picked on the world map, as one strip (white paper chapter 9,
## "Choosing a town"; Deovandski, 2026-12-25, picked "Strip with a picture", issue #1118):
## its picture made small, its name and the day he'd arrive, how he travels and
## its price, and the button that goes. Under the top bar on a wide screen, over
## the footer on an upright one. The world map (PlayMap) fills it and hears it.
##
##   strip.show_town({"place", "name", "line", …}, size)   # the screen's

signal pictured          ## the small picture was pressed
signal turned(step: int) ## to the way before (-1) or after (1)

const BACK := Color(0.05, 0.1, 0.16, 0.94)
const EDGE := Color("ffd166")
const PIC := Vector2(45, 29)
const ROW := 22.0        # the ways' row on an upright screen: a finger's arrows
## The keys that turn the ways: a keyboard has no triggers.
const KEYS := {KEY_Z: -1, KEY_C: 1}

var wide := false
var go: Button           # Travel, or into his own town; null when neither
var small: TownPicture
var prev: Button
var next: Button
## L2 and R2 turn the ways: while the map has the controller.
var live := false
## How far a held A has come, 0 to 1: the button fills with gold.
var hold := 0.0:
	set(value):
		hold = value
		if _fill != null and is_instance_valid(_fill):
			_fill.visible = value > 0.0
			_fill.anchor_right = value
## Drawn with a controller's buttons on it.
var glyphs := false
var _fill: ColorRect
var _room := 180.0       # the screen's width
var _pulled := {}        # the triggers held past half way: a pull turns it once
var _style := StyleBoxFlat.new()


func _init() -> void:
	_style.bg_color = BACK
	_style.border_color = EDGE
	_style.content_margin_left = 3
	_style.content_margin_right = 3
	_style.content_margin_top = 2
	_style.content_margin_bottom = 2
	add_theme_stylebox_override("panel", _style)
	mouse_filter = Control.MOUSE_FILTER_STOP


## `t`: "save", "place", "name", "line" (under the name), "day", "special" (its market
## or its days are worth a look), "chips" (rows of them), "road" (a row, or
## null), "why" (why he can't go, or ""), "way", "trip", "first", "last" (no
## way before or after), "about" (the way's explanation), "go" (a button, or
## null).
func show_town(t: Dictionary, room: Vector2) -> void:
	wide = ScreenFit.landscape(room)
	_room = room.x
	hold = 0.0
	glyphs = _buttons()
	_fill = null
	small = null
	prev = null
	next = null
	for c in get_children():
		remove_child(c)
		c.queue_free()
	# A line over it and a line under it: between it and the header or the footer,
	# and between it and the map (Deovandski, 2026-12-25: "It can be as simple
	# orange line. Like the same one that appears on the top border").
	_style.border_width_bottom = 1
	_style.border_width_top = 1
	go = t.get("go")
	var rows: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4 if wide else 3)
	add_child(rows)
	rows.add_child(_who(t))
	var middle := _middle(t)
	if middle != null:
		middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rows.add_child(middle)
	if go != null:
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 2)
		if _buttons() and not go.disabled:
			line.add_child(_glyph("ui_accept"))
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(go)
		rows.add_child(line)
		_fill = ColorRect.new()
		_fill.color = Color(EDGE, 0.55)
		_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fill.visible = false
		go.add_child(_fill)
		go.move_child(_fill, 0)


## Its picture, its name, and when he'd be there.
func _who(t: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	small = TownPicture.new(str(t.place), PIC, int(t.get("day", 0)))
	small.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	small.tooltip_text = str(t.name)
	small.pressed.connect(func(): pictured.emit())
	if bool(t.get("special", false)):
		var dot := ColorRect.new()
		dot.color = EDGE
		dot.custom_minimum_size = Vector2(4, 4)
		small.badge(dot, Control.PRESET_BOTTOM_RIGHT)
	if _buttons():
		var y := _glyph("ui_explain")
		small.add_child(y)
		y.position = Vector2(-1, -1)
	row.add_child(small)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiParts.line(str(t.name), 9, EDGE))
	if str(t.get("line", "")) != "":
		words.add_child(UiParts.line(str(t.line), 7, Color("eef6fa")))
	row.add_child(words)
	var road: Control = t.get("road")
	if road != null:
		road.size_flags_horizontal = Control.SIZE_SHRINK_END
		road.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(road)
	return row


## How he travels; for his own town what's special there; for a place he
## can't go to, why.
func _middle(t: Dictionary) -> Control:
	if str(t.get("why", "")) != "":
		var why := UiParts.paragraph(str(t.why), 7, Color("ffb0a0"))
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.size_flags_stretch_ratio = 2.0
		return why
	if (t.get("trip", {}) as Dictionary).is_empty():
		return _chips(t.get("chips", []))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_stretch_ratio = 1.2 if _room >= 380.0 else 0.8
	prev = _arrow("‹", tr("Previous"), -1, bool(t.first))
	next = _arrow("›", tr("Next"), 1, bool(t.last))
	row.add_child(prev)
	var card := HBoxContainer.new()
	card.add_theme_constant_override("separation", 3)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 0.0 if wide else ROW
	var scene := scene_of(t.save, str(t.way), t.trip)
	scene.custom_minimum_size = Vector2(44, 19)
	scene.visible = not wide or _room >= 380.0   # a small window keeps the room for the words
	scene.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_child(scene)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(way_name(str(t.way), t.trip))
	words.add_child(fare(t.save, t.trip, str(t.way)))
	card.add_child(words)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.set_meta("no_pad_focus", true)
	Explain.attach(card, t.about)
	row.add_child(card)
	row.add_child(next)
	return row


## Rows of chips side by side, on one line while they fit.
func _chips(rows: Array) -> Control:
	if rows.is_empty():
		return null
	var line := UiParts.flow_row(4)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for row in rows:
		# A row of chips wraps, so it's as wide as it's told.
		var w := 0.0
		for c in row.get_children():
			if c is Control:
				w += (c as Control).get_combined_minimum_size().x + 1.0
		row.custom_minimum_size.x = minf(w, _room - 10.0)
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		line.add_child(row)
	return line


func _arrow(sign: String, words: String, step: int, off: bool) -> Button:
	var b := UiParts.small_button(sign, func(): turned.emit(step))
	b.tooltip_text = words
	b.disabled = off
	b.modulate.a = 0.35 if off else 1.0
	b.set_meta("no_pad_focus", true)
	b.custom_minimum_size = Vector2(15, 19) if wide else Vector2(ROW, ROW)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _buttons():
		b.text = ""
		b.icon = ButtonGlyph.named("ways")[0 if step < 0 else 1]
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


## A way's little moving scene.
static func scene_of(save: Dictionary, way: String, trip: Dictionary) -> TravelScene:
	var scene := TravelScene.new()
	scene.way = way
	scene.water = Travel.carried(trip) == "all"
	if Travel.locked(save, way):
		scene.modulate = Color(0.45, 0.5, 0.62)
	scene.egua = Egua.kind(save) if Egua.owns(save) else "adult"
	scene.animate = not AccessSettings.calm
	scene.clip_contents = true
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return scene


static func way_name(way: String, trip: Dictionary) -> Label:
	var name := UiParts.line(Travel.way_name(way, trip), 7, EDGE if way == "merchant" else Color("eef6fa"))
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return name


## What a way costs him; on one that isn't open to him yet, a padlock and,
## dimmed, what he'd pay.
static func fare(save: Dictionary, trip: Dictionary, way: String) -> Control:
	var cost := price(Travel.price_for(save, trip, way))
	if not Travel.locked(save, way):
		return cost
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = HudIcons.icon("lock")
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	cost.modulate.a = 0.6
	row.add_child(cost)
	return row


static func price(cost: int) -> Control:
	if cost > 0:
		var money := Money.new(cost, 7, EDGE)
		money.interactive = false
		money.alignment = BoxContainer.ALIGNMENT_BEGIN
		return money
	var free := UiParts.small_label(Color("7fe0a0"))
	free.text = TranslationServer.translate("Free")
	return free


func _glyph(action: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = ButtonGlyph.for_action(action)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Bright while the map has the controller, dim while Sinoi's cards do.
func lit(on: bool) -> void:
	_style.border_color = EDGE if on else Color("5a6988")


func _buttons() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


## L2 and R2 (Z and C on a keyboard): the way before or after.
func _input(event: InputEvent) -> void:
	if not live or not is_visible_in_tree() or not _buttons() or TopPanel.covers(self):
		return
	var step := 0
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var was := bool(_pulled.get(event.axis, false))
		_pulled[event.axis] = event.axis_value > (0.3 if was else 0.5)
		if was or not _pulled[event.axis]:
			return
		step = -1 if event.axis == JOY_AXIS_TRIGGER_LEFT else 1
	elif event is InputEventKey and event.pressed and not event.echo:
		step = int(KEYS.get(event.physical_keycode, 0))
	if step == 0 or prev == null:
		return
	turned.emit(step)
	get_viewport().set_input_as_handled()
