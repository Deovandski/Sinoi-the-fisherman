class_name PackOverlay
extends Control
## The backpack over the fishing screen (issue #59): pack the catch that
## just arrived in the hand, move things around, or throw something back.
## Covers the whole screen (dimmed), so the fight box behind it is paused and
## takes no touches. Done closes it once the hand is empty.
##
##   var pack := PackOverlay.new()
##   add_child(pack)
##   pack.closed.connect(_next_fish)
##   pack.open(bag)              # a Backpack; its changes are made in place

signal closed
## The backpack changed (save it).
signal changed

var _view: BackpackView
var _note: Label
var _title: Label
var _done: Button


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.1, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 4
	_title.offset_bottom = 18
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 10)
	_title.add_theme_color_override("font_color", Color("f3e3b3"))
	add_child(_title)

	_view = BackpackView.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.offset_top = 22
	_view.offset_bottom = -48
	add_child(_view)
	_view.changed.connect(_on_changed)
	_view.refused.connect(func(reason: String) -> void: _note.text = reason)

	_note = UiParts.small_label(Color("ffd166"))
	_note.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -46
	_note.offset_bottom = -36
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -30
	row.offset_bottom = -12
	row.offset_left = 4
	row.offset_right = -4
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	for b in [UiParts.small_button(tr("Turn"), _view.turn), UiParts.small_button(tr("Throw back"), _view.throw_back)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_done = UiParts.small_button(tr("Done"), _close)
	_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_done)


func open(bag: Backpack) -> void:
	_view.bag = bag
	_view.selected = {}
	visible = true
	move_to_front()
	_refresh()


func is_open() -> bool:
	return visible


func _on_changed() -> void:
	Sound.play("pack")
	_refresh()
	changed.emit()


func _refresh() -> void:
	var bag := _view.bag
	_title.text = tr("Backpack %d/%d cells") % [bag.used_cells(), bag.size.x * bag.size.y]
	var waiting := bag.hand().size()
	_done.disabled = waiting > 0
	if waiting > 0:
		_note.text = tr("Drag the fish into the backpack, or throw it back.")
	else:
		_note.text = ""


## Back closes it too (BackNav, issue #108), if nothing is left in hand.
func close() -> void:
	_close()


func _close() -> void:
	if not _view.bag.hand().is_empty():
		return
	visible = false
	closed.emit()
