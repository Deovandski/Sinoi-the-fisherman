extends Control
## Backpack test: pack fish into a Dredge-style grid (issue #44;
## docs/white-paper/08-backpack.md). Pick the backpack's size at the top, add
## fish with the buttons at the bottom (they arrive in the hand, like a catch),
## drag them into the grid, turn them, throw them back. data/backpack.json sets
## the sizes and the fish; Deovandski asked for 9 x 9 and two fish to start.
## What's packed is kept in the save (playtest.backpack).

const DEFAULT_SIZE := Vector2i(9, 9)

var _sizes: Array[Vector2i] = []
var _fish: Array[String] = []
var _view: BackpackView
var _stats: Label
var _worth: Money
var _note: Label
var _size_picker: OptionButton


func _ready() -> void:
	set_meta(TapSize.OWN_HEIGHT, true)   # tools packed over the picture: they keep their heights
	theme = UiTheme.build()
	_read_config()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var names := PackedStringArray()
	for s in _sizes:
		names.append(tr("Backpack %d x %d") % [s.x, s.y])
	_size_picker = UiParts.picker(names, _on_size)
	_size_picker.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_size_picker.offset_left = 2
	_size_picker.offset_right = -2
	_size_picker.offset_top = 2
	_size_picker.offset_bottom = 16
	add_child(_size_picker)
	_stats = UiParts.status_row(self, 19, _copy)
	_worth = Money.new(0, 7)
	_stats.get_parent().add_child(_worth)
	_stats.get_parent().move_child(_worth, _stats.get_index() + 1)

	_view = BackpackView.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.offset_top = 36
	_view.offset_bottom = -56
	add_child(_view)
	_view.changed.connect(_on_changed)
	_view.refused.connect(func(reason: String) -> void: _note.text = reason)

	_note = UiParts.small_label(Color("ffd166"))
	_note.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -54
	_note.offset_bottom = -44
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	var add_row := _bottom_row(-42)
	for id in _fish:
		add_row.add_child(UiParts.small_button(tr("Add %s") % tr(FishCatalog.entry(id).get("name", id)), _add.bind(id)))
	var act_row := _bottom_row(-22)
	act_row.add_child(UiParts.small_button(tr("Turn"), _view.turn))
	act_row.add_child(UiParts.small_button(tr("Throw back"), _view.throw_back))
	act_row.add_child(UiParts.small_button(tr("Empty"), _empty))

	_load()


func _bottom_row(y: float) -> HFlowContainer:
	# Wraps (#610: with Larger text a long name ran off the screen).
	var row := HFlowContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = y
	row.offset_bottom = y + 16
	row.offset_left = 2
	row.offset_right = -2
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 4)
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(row)
	return row


func _read_config() -> void:
	var file := FileAccess.open("res://data/backpack.json", FileAccess.READ)
	var data: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	var test: Dictionary = data.get("test", {}) if typeof(data) == TYPE_DICTIONARY else {}
	for s in test.get("sizes", [[9, 9]]):
		_sizes.append(Vector2i(int(s[0]), int(s[1])))
	for id in test.get("fish", ["karkoi", "magatum"]):
		if not FishCatalog.entry(str(id)).is_empty():
			_fish.append(str(id))
	if _sizes.is_empty():
		_sizes.append(DEFAULT_SIZE)


func _load() -> void:
	var saved: Variant = SaveManager.data.get("playtest", {}).get("backpack", {})
	var bag := Backpack.from_dict(saved if typeof(saved) == TYPE_DICTIONARY else {}, _sizes[0])
	if typeof(saved) != TYPE_DICTIONARY or saved.is_empty():
		bag = Backpack.new(_sizes[0])
	_view.bag = bag
	_size_picker.select(maxi(_sizes.find(bag.size), 0))
	_refresh()


func _add(id: String) -> void:
	_view.bag.add_to_hand(id)
	_note.text = tr("Drag it into the backpack")
	_on_changed()


func _empty() -> void:
	_view.bag = Backpack.new(_view.bag.size)
	_note.text = ""
	_on_changed()


## A new size: everything that still fits stays; the rest goes to the hand.
func _on_size(index: int) -> void:
	var old := _view.bag.to_dict()
	old["size"] = [_sizes[index].x, _sizes[index].y]
	_view.bag = Backpack.from_dict(old, _sizes[index])
	_on_changed()


func _on_changed() -> void:
	if SaveManager.data.has("playtest"):
		SaveManager.data.playtest["backpack"] = _view.bag.to_dict()
		SaveManager.save_local()
	_refresh()


func _refresh() -> void:
	var bag := _view.bag
	var total := bag.size.x * bag.size.y
	var worth := 0
	for p in bag.placed():
		var pearls: Array = FishCatalog.entry(str(p.item)).get("pearls", [0, 0])
		worth += roundi((float(pearls[0]) + float(pearls[1])) / 2.0)
	_stats.text = tr("%d/%d cells, about") % [bag.used_cells(), total]
	_worth.amount = worth
	_view.queue_redraw()


## The backpack as text, to paste into a bug report or a chat (English on purpose).
func _copy() -> void:
	var bag := _view.bag
	var lines: Array[String] = [ResultsText.header("backpack test", false),
		"backpack %dx%d, %d/%d cells used" % [bag.size.x, bag.size.y, bag.used_cells(), bag.size.x * bag.size.y]]
	var rows := []
	for y in bag.size.y:
		var row := ""
		for x in bag.size.x:
			var p := bag.piece_at(Vector2i(x, y))
			row += "." if p.is_empty() else str(p.item).substr(0, 1).to_upper()
		rows.append(row)
	lines.append_array(rows)
	lines.append("in hand: %d" % bag.hand().size())
	ResultsText.copy(lines)
	_note.text = tr("Results copied")
