class_name WheelMenu
extends Control
## A place in town as a wheel around its pin (RadialMenu), over the town's
## picture: the market since 2026-12-25, and the loan shark, home, the craft
## bench, the restaurant, the tailor and the beds since 2026-12-26 (Deovandski:
## "Basically turning the tabs into the radio system to better integrate into
## the city view"; white paper chapter 16, "The wheel"). What used to be a tab
## is a slice, and taking it opens a dialog over the wheel (WheelDialog), a
## wheel of its own, or another place.
##
## Extend it and say what's on it:
##
##   func title() -> String              # on the bar
##   func options() -> Array             # RadialMenu's, for `level`
##   func middle(id) -> Control          # the picture in the middle while `id` is picked ("": nothing is)
##   func words(id) -> Array             # Controls for the sign beside the wheel
##   func take(id) -> void               # show_dialog(id), enter("beds"), a scene…
##   func fill(id, box) -> void          # the dialog's
##
## and open it with WheelMenu.put(menu, self, func() -> Vector2: return pin).
##
## - After a deal call deal(note): the save, the dialog, the wheel and whoever
##   opened it (`changed`) all show it.
## - enter(level) puts another wheel in its place (the beds); Back leaves it.
## - With one thing to do there's no wheel: its dialog opens at once.
## - Opened from another wheel, it takes that one's place until it closes.

signal closed
## A deal was made: the purse, his energy, a warning may have changed.
signal changed

const BAR := Color("1b1a24")
const SIGN_LEAST := 64.0          # a sign needs this much room
const SPARE := Vector2(92, 46)    # what the wheel leaves for it

var place := ""
var around := Callable()          # where the place's pin is on the screen, if it shows
var wheel: RadialMenu
var level := ""                   # "" is the first wheel
var dialog: WheelDialog
var _open_id := ""                # the slice it's for
var note := ""                    # how the last deal went
var note_colour := Color("ffd166")
var hub := RadialMenu.HUB
var spare := SPARE
var sign_lines := 4               # its first words take as many on a wide screen

var _save: Dictionary
var _bag: Backpack
var _stack := VBoxContainer.new()
var _title: Label
var _back: Button
var _purse := Money.new(0, 8, Color("ffd166"))
var _sign: PanelContainer
var _said := VBoxContainer.new()
var _middles := {}
var _starts := {}                 # a level -> where its wheel starts
var _under: WheelMenu
var _settle := 0
var _alone := false               # it opened its one dialog at once


## Puts `menu` over the screen `from` is on.
static func put(menu: WheelMenu, from: Node, pin := Callable()) -> WheelMenu:
	menu.around = pin
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	var under := TopPanel.find(from.get_tree()) as WheelMenu
	if under != null:
		menu._under = under
		if not pin.is_valid():
			menu.around = under.around
	host.add_child(menu)
	return menu


# --- What a place says -------------------------------------------------------------------

func title() -> String:
	return ""


func options() -> Array:
	return []


func middle(_id: String) -> Control:
	return null


func words(_id: String) -> Array:
	return []


func take(id: String) -> void:
	show_dialog(id)


func fill(_id: String, _box: VBoxContainer) -> void:
	pass


## Whether A could sign something in `id`'s dialog.
func careful(_id: String) -> bool:
	return false


# --- The menu ------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_read_save()
	if is_instance_valid(_under):
		_under.visible = false
		closed.connect(func():
			if is_instance_valid(_under):
				_under.visible = true
				_under.refresh())
	var dim := ColorRect.new()   # the town still shows behind the wheel
	dim.color = Color(0.03, 0.05, 0.09, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stack.add_theme_constant_override("separation", 0)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stack)
	_stack.add_child(_bar())
	_add_sign()
	_spin(true)
	move_to_front()
	if wheel.options.size() == 1 and level == "":
		_alone = true
		wheel.visible = false
		take.call_deferred(str(wheel.options[0].id))


## The save and the backpack, read afresh: another screen may have changed them.
func _read_save() -> void:
	var keeper := get_node_or_null("/root/SaveManager")
	_save = keeper.data if keeper != null else {}
	if _save.has("play"):
		_bag = Bags.backpack(_save.play)
	_purse.amount = int(_save.get("pearls", 0))


## The way out, the title and the purse, over the map's own bar.
func _bar() -> PanelContainer:
	var bar := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BAR
	style.set_content_margin_all(2)
	bar.add_theme_stylebox_override("panel", style)
	# As tall as the map's own, so nothing of the town shows between them.
	var map: Variant = get_parent().get("_map")
	if map is MapView:
		bar.custom_minimum_size.y = (map as MapView).offset_top
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	_back = UiParts.back_button(tr("< Back"), close)
	row.add_child(_back)
	_title = UiParts.line(title(), 9, Color("f3e3b3"))
	row.add_child(_title)
	row.add_child(_purse)
	return bar


## A fresh wheel for `level`, in the last one's place.
func _spin(grow: bool) -> void:
	var was := str(wheel.options[wheel.at].id) if wheel != null and wheel.at >= 0 else ""
	if wheel != null:
		wheel.remove_child(_sign)
		wheel.set_middle(null)
		_stack.remove_child(wheel)
		wheel.queue_free()
	for id in _middles:
		if is_instance_valid(_middles[id]):
			_middles[id].queue_free()
	_middles = {}
	wheel = RadialMenu.new()
	wheel.options = options()
	wheel.around = around
	wheel.hub = hub
	wheel.spare = spare
	wheel.still = not grow
	wheel.start = str(_starts.get(level, "")) if grow else was
	wheel.middle = _middle_of("")
	wheel.chosen.connect(_chosen)
	wheel.refused.connect(func(id: String):
		note = RadialMenu.off(wheel.options[wheel.index(id)])
		note_colour = Color("f6a66f")
		_look(id))
	wheel.picked.connect(func(id: String):
		note = ""
		_look(id))
	wheel.dismissed.connect(close)
	wheel.laid_out.connect(func(): _look(str(wheel.options[wheel.at].id) if wheel.at >= 0 else ""))
	wheel.visible = not _alone
	_stack.add_child(wheel)
	wheel.add_child(_sign)
	_look(str(wheel.options[wheel.at].id) if wheel.at >= 0 else "")
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and dialog == null and is_visible_in_tree():
		pad.go_to(wheel)


func _middle_of(id: String) -> Control:
	if not _middles.has(id):
		_middles[id] = middle(id)
	return _middles[id]


## The middle and the sign for the picked option.
func _look(id: String) -> void:
	var art := _middle_of(id)
	wheel.set_middle(art if art != null else _middle_of(""))
	for c in _said.get_children():
		_said.remove_child(c)
		c.queue_free()
	if note != "":
		_said.add_child(UiParts.paragraph(note, 8, note_colour))
	for c in words(id):
		_said.add_child(c)
	_settle = 3
	for c in _said.get_children():
		if c is Label:
			(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_sign()


func _chosen(id: String) -> void:
	_starts[level] = id
	take(id)


## Another wheel in this one's place, `start` picked; Back returns.
func enter(to: String, start := "") -> void:
	level = to
	if start != "":
		_starts[to] = start
	note = ""
	_title.text = title()
	_spin(true)


## `id`'s dialog over the wheel.
func show_dialog(id: String) -> void:
	var o: Dictionary = wheel.options[wheel.index(id)]
	note = ""
	_open_id = id
	dialog = WheelDialog.new()
	dialog.title = str(o.name)
	dialog.icon = o.get("icon")
	dialog.careful = careful(id)
	dialog.fill = func(box: VBoxContainer):
		if note != "":
			box.add_child(UiParts.paragraph(note, 8, note_colour))
		fill(id, box)
	dialog.left = func():
		dialog = null
		note = ""
		if _alone:
			leave()
		else:
			refresh()
	add_child(dialog)
	dialog.build()
	dialog._center.call_deferred()


## How a deal went, everywhere it shows. The save is written.
func deal(text: String, colour := Color("ffd166")) -> void:
	get_node("/root/SaveManager").save_local()
	note = text
	note_colour = colour
	refresh()
	changed.emit()


func refresh() -> void:
	var said := note
	_read_save()
	_spin(false)
	note = said
	_look(str(wheel.options[wheel.at].id) if wheel.at >= 0 else "")
	if dialog == null:
		return
	var i := wheel.index(_open_id)
	if i < 0 or RadialMenu.off(wheel.options[i]) != "":
		dialog.close()   # nothing left in there
		note = said
		_look(_open_id)
	else:
		dialog.refill()


## Back: out of a wheel within the wheel, else out of the place.
func close() -> void:
	if level != "" and level != _first_level():
		level = ""
		note = ""
		_title.text = title()
		_spin(true)
		return
	leave()


## The level it opens on (the beds, from Home).
func _first_level() -> String:
	return ""


func leave() -> void:
	closed.emit()
	queue_free()


## Only the bar, over a mini-game played here.
func bare(on: bool) -> void:
	wheel.visible = not on and not _alone
	_back.visible = not on
	if dialog != null:
		dialog.visible = not on


func prompts() -> Array:
	if TopPanel.find(get_tree()) != self:   # a dialog or a shop is over the wheel
		return get_node("/root/Prompts")._defaults()
	return [["move", tr("Move")], ["ui_accept", str(wheel.options[wheel.at].name) if wheel.at >= 0 else tr("Select")], ["ui_explain", tr("What's this?")], ["ui_cancel", tr("Back")]]


# --- The sign beside the wheel ---------------------------------------------------------------

## Its words wrap over a frame or two.
func _process(_delta: float) -> void:
	if _settle > 0:
		_settle -= 1
		_place_sign()


func _add_sign() -> void:
	_sign = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("feae34")
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	_sign.add_theme_stylebox_override("panel", style)
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_said.add_theme_constant_override("separation", 1)
	_said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.add_child(_said)


## Under the wheel (or over it) on an upright screen; on a wide one on the side
## with more room.
func _place_sign() -> void:
	if wheel == null or not is_instance_valid(wheel) or wheel.size.x <= 0.0:
		return
	_sign.visible = _said.get_child_count() > 0
	if not _sign.visible:
		return
	var out := wheel.rim + RadialMenu.MARGIN + 3.0
	var c := wheel.centre
	if ScreenFit.landscape(wheel.size):
		var before := c.x - out
		var after := wheel.size.x - c.x - out
		var room := maxf(before, after) - 3.0
		_sign.visible = room >= SIGN_LEAST
		var w := _fit_sign(room, sign_lines)
		var y := clampf(c.y - _sign.size.y / 2.0, 2.0, maxf(wheel.size.y - _sign.size.y - 2.0, 2.0))
		_sign.position = Vector2(c.x + out if after > before else c.x - out - w, y).round()
	else:
		var under := c.y + out + 2.0
		for lines in range(maxi(sign_lines - 2, 1), 0, -1):   # wider when it's too tall for the room under it
			_fit_sign(wheel.size.x - 8.0, lines)
			if under + _sign.size.y <= wheel.size.y:
				break
		_sign.position = Vector2((wheel.size.x - _sign.size.x) / 2.0, under if under + _sign.size.y <= wheel.size.y else maxf(c.y - out - 2.0 - _sign.size.y, 0.0)).round()


## As wide as its words need on so many lines, up to `most`. Returns the width.
func _fit_sign(most: float, lines: int) -> float:
	var need := SIGN_LEAST - 12.0
	for l in _said.get_children():
		if l is Label:
			need = maxf(need, RadialMenu.wrapped(l.text, l.get_theme_font("font"), l.get_theme_font_size("font_size"), lines))
		else:
			need = maxf(need, (l as Control).get_combined_minimum_size().x)
	var w := minf(most, need + 10.0)
	for l in _said.get_children():
		(l as Control).size.x = w - 6.0   # how tall its words are at that width
		if l is Label:
			l.get_line_count()
			l.update_minimum_size()
	_sign.custom_minimum_size.x = w
	_sign.size = Vector2(w, _sign.get_combined_minimum_size().y)
	return w
