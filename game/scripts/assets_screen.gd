extends Control
## Debug › Assets (issue #56): every piece of art in the game, by category.
## Pick a category, tap a tile to preview it, and tap the preview (or ‹ ›)
## to cycle through its animations, layers or sizes. The list comes from the
## art folders (AssetCatalog), so new art appears here by itself.

const TILE := Vector2(42, 34)

var _categories: Array[String] = []
var _picker: OptionButton
var _preview: AssetPreview
var _info: Label
var _grid: GridContainer
var _tiles: Array[AssetPreview] = []
var _items: Array[Dictionary] = []
var _selected := 0
var _lights: StatusLights
var _counts: Label


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.small_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	var title := Label.new()
	title.text = tr("Assets")
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	top.add_child(title)
	# How much of the art is still AI, in the illustrator's hands, or done.
	_counts = UiParts.small_label(Color("9fc3d6"))
	_counts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var all_keys := []
	for item in AssetCatalog.items():
		all_keys.append(AssetCatalog.key_of(item))
	var c := AssetStatus.counts(all_keys)
	_counts.text = tr("AI %d · WIP %d · Done %d") % [c.ai, c.wip, c.done]
	top.add_child(_counts)

	_picker = OptionButton.new()
	_picker.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_picker.offset_left = 2
	_picker.offset_right = -2
	_picker.offset_top = 18
	_picker.offset_bottom = 32
	_picker.add_theme_font_size_override("font_size", 8)
	add_child(_picker)
	_categories = AssetCatalog.categories()
	for cat in _categories:
		_picker.add_item(tr("%s (%d)") % [tr(AssetCatalog.category_name(cat)), AssetCatalog.items_in(cat).size()])
	_picker.item_selected.connect(_show_category)

	_preview = AssetPreview.new()
	_preview.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_preview.offset_left = 2
	_preview.offset_right = -2
	_preview.offset_top = 35
	_preview.offset_bottom = 185
	_preview.tapped.connect(func(): _step(1))
	add_child(_preview)
	# The picked item's lights: AI / Illustrator WIP / Done! (issue #75).
	var plate := ColorRect.new()
	plate.color = Color(0.03, 0.06, 0.1, 0.8)
	plate.position = Vector2(4, 37)
	plate.size = Vector2(76, 30)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	_lights = StatusLights.new()
	_lights.position = Vector2(6, 38)
	_lights.size = _lights.get_combined_minimum_size()
	add_child(_lights)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = 187
	row.offset_bottom = 201
	row.add_theme_constant_override("separation", 3)
	add_child(row)
	row.add_child(UiParts.small_button("‹", func(): _step(-1)))
	_info = UiParts.small_label(Color("d7e6ec"))
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.clip_text = true
	row.add_child(_info)
	row.add_child(UiParts.small_button("›", func(): _step(1)))

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 2
	scroll.offset_right = -2
	scroll.offset_top = 204
	scroll.offset_bottom = -2
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	scroll.add_child(_grid)

	if not _categories.is_empty():
		_show_category(0)


func _show_category(index: int) -> void:
	_picker.select(index)
	for child in _grid.get_children():
		child.queue_free()
	_tiles.clear()
	_items = AssetCatalog.items_in(_categories[index])
	for i in _items.size():
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var tile := AssetPreview.new()
		tile.custom_minimum_size = TILE
		tile.item = _items[i]
		tile.tapped.connect(_select.bind(i))
		cell.add_child(tile)
		var led := StatusLights.new(AssetStatus.state(AssetCatalog.key_of(_items[i])), true)
		led.position = Vector2(TILE.x - 9, 2)
		tile.add_child(led)
		var name_label := UiParts.small_label(Color("9fc3d6"))
		name_label.text = tr(str(_items[i].name))
		name_label.custom_minimum_size = Vector2(TILE.x, 0)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		name_label.add_theme_font_size_override("font_size", 6)
		cell.add_child(name_label)
		_grid.add_child(cell)
		_tiles.append(tile)
	_select(0)


func _select(index: int) -> void:
	if _items.is_empty():
		_preview.item = {}
		_info.text = tr("No art here yet")
		return
	_selected = index
	for i in _tiles.size():
		_tiles[i].backdrop = Color("27435c") if i == index else Color("08121c")
	_preview.item = _items[index]
	_lights.state = AssetStatus.state(AssetCatalog.key_of(_items[index]))
	_update_info()


func _step(by: int) -> void:
	if _preview.item.is_empty():
		return
	_preview.variant += by
	_update_info()


func _update_info() -> void:
	var item := _preview.item
	var count: int = (item.variants as Array).size()
	var text := "%s · %s (%d/%d)" % [tr(str(item.name)), _preview.variant_name(), _preview.variant + 1, count]
	if item.kind == "sheet":
		text += " · " + tr_n("%d frame", "%d frames", _preview.frame_count()) % _preview.frame_count()
	_info.text = text
