class_name ShopCounter
extends Control
## The inside of a shop in town, over its picture: the restaurant, the tailor
## and the loan shark (white paper chapter 16, "The counter"). Who works there
## stands on one side with what they say, and what there is to do is on folder
## tabs beside them (ShopFrame), in a panel that leaves the town in sight.
## Until 2026-12-31 these were wheels (Deovandski: "move away from the radial
## selection on shops and instead have physical shops on each map").
##
## Extend it and say what's in it:
##
##   func title() -> String         # on the bar
##   func tabs() -> Array           # ShopFrame's: {"id", "icon", "text", "badge", "about"}, and
##                                  # "off": why there's nothing to do in it now ("" or left out: there is)
##   func keeper() -> Control       # who's behind the counter
##   func words() -> Array          # what they say: Controls under the picture
##   func fill(id, body) -> void    # a tab's
##
## and open it with ShopCounter.put(shop, self). After a deal call deal(note):
## the save, the open tab and whoever opened it (`changed`) all show it.

signal closed
## A deal was made: the purse, his energy, a warning may have changed.
signal changed

const EDGE := Vector2(4, 16)          # an upright screen's room around it
const WIDE_EDGE := Vector2(16, 12)    # a wide one's
const MOST := Vector2(340, 230)       # and never larger than this there
const LINE := Color("feae34")

var place := ""
var start := ""                       # the tab it opens on ("": the first)
var careful := false                  # A could sign something: a controller starts on the tab
var note := ""                        # how the last deal went
var note_colour := Color("ffd166")

var _save: Dictionary
var _bag: Backpack
var _panel := Panel.new()
var _frame: ShopFrame


## Puts `shop` over the screen `from` is on.
static func put(shop: ShopCounter, from: Node) -> ShopCounter:
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(shop)
	return shop


# --- What a shop says --------------------------------------------------------------------

func title() -> String:
	return ""


func tabs() -> Array:
	return []


func keeper() -> Control:
	return null


func words() -> Array:
	return []


func fill(_id: String, _body: VBoxContainer) -> void:
	pass


# --- The counter ---------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_read_save()
	var dim := ColorRect.new()   # the town still shows behind it
	dim.color = Color(0.03, 0.05, 0.09, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("16202a")
	style.border_color = LINE
	style.set_border_width_all(1)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_frame = ShopFrame.new(title(), tr("< Back"), close, Color("f3e3b3"), Color("16202a"))
	_panel.add_child(_frame)
	for side in [SIDE_LEFT, SIDE_TOP]:
		_frame.set_offset(side, 1.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		_frame.set_offset(side, -1.0)
	_frame.fill = _fill
	if careful:
		_frame.careful = tabs().map(func(t): return str(t.id))
	var who := keeper()
	if who != null:
		_frame.picture(who)
	resized.connect(_lay_out)
	_lay_out()
	move_to_front()
	_build()


func _lay_out() -> void:
	var wide := ScreenFit.landscape(size)
	var room := size - (WIDE_EDGE if wide else EDGE) * 2.0
	if wide:
		room = room.min(MOST)
	_panel.size = room.round()
	_panel.position = ((size - _panel.size) / 2.0).round()


## The save and the backpack, read afresh: another screen may have changed them.
func _read_save() -> void:
	var keep := get_node_or_null("/root/SaveManager")
	_save = keep.data if keep != null else {}
	if _save.has("play"):
		_bag = Bags.backpack(_save.play)


func _build() -> void:
	_frame.clear_side()
	for c in words():
		if c is Label:
			(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_frame.side.add_child(c)
	_frame.show_tabs(tabs(), start)


func _fill(id: String, body: VBoxContainer) -> void:
	if note != "":
		body.add_child(UiParts.paragraph(note, 8, note_colour))
	var off := why_not(id)
	if off != "":
		body.add_child(UiParts.paragraph(off, 8, Color("f6a66f")))
	else:
		fill(id, body)
	note = ""   # said once: another tab, or the next deal, has its own


## Why there's nothing to do in a tab now, "" when there is.
func why_not(id: String) -> String:
	for t in tabs():
		if str(t.id) == id:
			return str(t.get("off", ""))
	return ""


func pad_first() -> Control:
	return _frame.first()


## The open tab's id.
func tab() -> String:
	return _frame.tab


func open_tab(id: String) -> void:
	_frame.open_tab(id)


## How a deal went, everywhere it shows. The save is written.
func deal(text: String, colour := Color("ffd166")) -> void:
	get_node("/root/SaveManager").save_local()
	note = text
	note_colour = colour
	refresh()
	changed.emit()


func refresh() -> void:
	_read_save()
	_build()
	# After a deal the next press mustn't sign something else.
	var pad := get_node_or_null("/root/PadInput")
	if careful and pad != null and pad.uses_buttons() and is_inside_tree():
		pad.go_to.call_deferred(pad_first())


func close() -> void:
	closed.emit()
	queue_free()


## A tap on the town beside it leaves the shop.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _panel.get_rect().has_point(event.position):
		close()
		accept_event()
