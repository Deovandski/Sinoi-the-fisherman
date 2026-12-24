class_name ListPair
extends HBoxContainer
## One shape for the screens that list things (white paper chapter 16,
## "List"). On a wide screen the rows are on one side and the picked one is
## explained on the other: moving the selection shows it at once, and A goes
## to its buttons. Upright, there's no room for two sides, so every row is its
## whole explanation, one under the other, as before.
##
##   var list := ListPair.new()
##   page.add_child(list)
##   list.add({"id": "energy", "icon": tex, "text": tr("Energy"), "note": "2/10"}, _skill.bind("energy"))
##   list.done()              # after the last row
##
## The second argument makes the explanation (a Control); it's called when it
## shows. An empty first argument is something only read, such as a map or a
## sentence: upright it stands in its place, on a wide screen it's left out
## unless it has a "text" to pick it by. clear() starts over, keeping the
## picked row by its id. `turned` says the screen went from upright to wide or
## back: fill it again.

signal turned
signal picked(id: String)

const PICKED := "list_pair_row"   # the group of the rows (PadInput goes back to the picked one)
const DETAIL := "list_pair_detail"
const SHARE := 0.4                # the rows' share of a wide screen

var rows := VBoxContainer.new()
var at := ""                      # the picked row's id
var _list := ScrollContainer.new()
var _side := ScrollContainer.new()
var _detail := VBoxContainer.new()
var _makes := {}                  # id -> what makes its explanation
var _buttons := {}                # id -> its row
var _wide := false


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 5)
	for s in [_list, _side]:
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.follow_focus = true
		add_child(s)
	_list.size_flags_stretch_ratio = SHARE / (1.0 - SHARE)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(rows)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 3)
	_side.add_child(_detail)
	_side.add_to_group(DETAIL)


func _ready() -> void:
	_wide = ScreenFit.landscape(get_viewport_rect().size)
	_lay_out()
	get_viewport().size_changed.connect(_check)


func _check() -> void:
	if is_inside_tree() and ScreenFit.landscape(get_viewport_rect().size) != _wide:
		_wide = not _wide
		_lay_out()
		turned.emit()


func _lay_out() -> void:
	_side.visible = _wide
	rows.add_theme_constant_override("separation", 2 if _wide else 3)


## Two sides now, or one?
func wide() -> bool:
	return _wide


func clear() -> void:
	_makes.clear()
	_buttons.clear()
	for box in [rows, _detail]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()


## `row`: {"id", "text", "note", "icon", "dark", "dim", "tint"}; `make` -> Control.
func add(row: Dictionary, make: Callable) -> void:
	if not _wide:
		var whole: Control = make.call()
		if whole != null:
			rows.add_child(whole)
		return
	if str(row.get("text", "")) == "":
		return
	var id := str(row.get("id", _makes.size()))
	_makes[id] = make
	var b := _row(row)
	_buttons[id] = b
	b.pressed.connect(_press.bind(id))
	b.focus_entered.connect(pick.bind(id))
	rows.add_child(b)


## A line between groups of rows (upright too).
func heading(text: String) -> void:
	rows.add_child(UiParts.line(text, 8, Color("f3e3b3")))


## After the last row: the picked one is explained again, or the first.
func done() -> void:
	if not _wide or _makes.is_empty():
		return
	pick(at if _makes.has(at) else str(_makes.keys()[0]), true)


## Shows the row `id` on the other side.
func pick(id: String, again := false) -> void:
	if not _makes.has(id) or (id == at and not again):
		return
	at = id
	for k in _buttons:
		_dress(_buttons[k], k == id)
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var whole: Control = (_makes[id] as Callable).call()
	if whole != null:
		_detail.add_child(whole)
	_side.scroll_vertical = 0
	picked.emit(id)


## The picked row, for a controller coming back from the other side.
func row_at() -> Control:
	return _buttons.get(at)


## A controller on the picked row: after a turn of the tabs, not on whatever
## stands where the last page's row was.
func start() -> void:
	var pad := get_node_or_null("/root/PadInput")
	if _wide and row_at() != null and pad != null and pad.uses_buttons():
		row_at().grab_focus()


## Upright: the list scrolled to `card`.
func scroll_to(card: Control) -> void:
	_list.scroll_vertical = int(card.position.y) - 2


## The list scrolled to a row.
func show_row(row: Control) -> void:
	_list.ensure_control_visible(row)


## The picked row of the list that `row` is in.
static func picked_beside(row: Control) -> Control:
	var n: Node = row
	while n != null and not n is ListPair:
		n = n.get_parent()
	var there: Control = (n as ListPair).row_at() if n != null else null
	return there if there != null else row


## A press on a row: its explanation, and a controller goes on to the first
## thing there is to press in it.
func _press(id: String) -> void:
	pick(id)
	Sound.play("ui_tap")
	var pad := get_node_or_null("/root/PadInput")
	if pad == null or not pad.uses_buttons():
		return
	var to: Control = pad.first_in(_detail)
	if to != null:
		to.grab_focus()


func _row(row: Dictionary) -> Button:
	var b := FitButton.new(str(row.text), 8)
	b.narrow = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon = row.get("icon")
	b.focus_mode = Control.FOCUS_ALL
	if bool(row.get("dark", false)):   # a fish not caught yet: only its shape
		for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(state, Color(0.16, 0.18, 0.3))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # a drag scrolls the list
	b.add_theme_constant_override("h_separation", 4)
	var ink: Color = row.get("tint", Color("8b9bb4") if bool(row.get("dim", false)) else Color("eef6fa"))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_to_group(PICKED)
	if str(row.get("note", "")) != "":
		var note := UiParts.small_label(Color("feae34"))
		note.text = str(row.note)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		note.offset_right = -5
		b.add_child(note)
		b.set_meta("room", FitLabel.widest_line(note.text, note.get_theme_default_font(), 7) + 6.0)
	_dress(b, false)
	return b


func _dress(b: Button, on: bool) -> void:
	if on:
		b.set_meta("pad_start", true)   # a controller starts on the picked row
	elif b.has_meta("pad_start"):
		b.remove_meta("pad_start")
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("2a4a66") if on else (Color("1d3850") if state == "hover" else Color("16324a"))
		s.border_color = Color("ffd166") if on else Color("2c4a66")
		s.set_border_width_all(1)
		s.content_margin_left = 4
		s.content_margin_right = 4 + float(b.get_meta("room", 0.0))   # its note's
		s.content_margin_top = 2
		s.content_margin_bottom = 2
		b.add_theme_stylebox_override(state, s)
