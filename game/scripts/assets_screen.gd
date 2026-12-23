extends Control
## Debug › Assets (issue #56): every piece of art in the game, by category.
## Pick a category, tap a tile to preview it, and tap the preview (or ‹ ›)
## to cycle through its animations, layers or sizes. The list comes from the
## art folders (AssetCatalog), so new art appears here by itself. The toggles
## at the top (issue #154) show every preview below in a season, by day or
## at night; they start on the game's own season.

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
var _season := "summer"
var _night := false
var _season_name: Label


func _ready() -> void:
	set_meta(TapSize.OWN_HEIGHT, true)   # tools packed over the picture: they keep their heights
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
	top.add_child(UiParts.back_button(tr("< Back"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn")))
	var title := UiParts.line(tr("Assets"), 10, Color("f3e3b3"))
	top.add_child(title)
	# How much of the art is still AI, in the illustrator's hands, or done.
	_counts = UiParts.small_label(Color("9fc3d6"))
	_counts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counts.size_flags_stretch_ratio = 2.0   # more of the row than the title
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

	# Season and day / night (issue #154): every preview below follows them.
	_season = Seasons.now(SaveManager.data)
	var toggles := HBoxContainer.new()
	toggles.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toggles.offset_left = 2
	toggles.offset_right = -2
	toggles.offset_top = 34
	toggles.offset_bottom = 48
	toggles.add_theme_constant_override("separation", 1)
	add_child(toggles)
	var seasons := ButtonGroup.new()
	for season in Seasons.ALL:
		var b := _toggle("", Seasons.icon(season), seasons, season == _season, func(): _set_look(season, _night))
		b.tooltip_text = Seasons.label(season)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size = Vector2(16, 0)
		toggles.add_child(b)
	_season_name = UiParts.small_label(Color("ffd166"))
	_season_name.text = Seasons.label(_season)
	_season_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_season_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toggles.add_child(_season_name)
	var times := ButtonGroup.new()
	for night in [false, true]:
		# Icons, like the seasons (their names are the tooltips): the row
		# fits the narrowest phone in every language (issue #346).
		var t := _toggle("", HudIcons.icon("night" if night else "day"), times, not night, func(): _set_look(_season, night))
		t.tooltip_text = tr("Night") if night else tr("Day")
		t.size_flags_horizontal = Control.SIZE_FILL
		toggles.add_child(t)

	_preview = AssetPreview.new()
	_preview.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_preview.offset_left = 2
	_preview.offset_right = -2
	_preview.offset_top = 51
	_preview.offset_bottom = 201
	_preview.tapped.connect(func(): _step(1))
	add_child(_preview)
	# The picked item's lights: AI / Illustrator WIP / Done! (issue #75).
	var plate := ColorRect.new()
	plate.color = Color(0.03, 0.06, 0.1, 0.8)
	plate.position = Vector2(4, 53)
	plate.size = Vector2(76, 30)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)
	_lights = StatusLights.new()
	_lights.position = Vector2(6, 54)
	_lights.size = _lights.get_combined_minimum_size()
	add_child(_lights)
	# The plate is as wide as the lights' longest row (issue #346).
	plate.size.x = maxf(plate.size.x, _lights.size.x + 4.0)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 2
	row.offset_right = -2
	row.offset_top = 203
	row.offset_bottom = 217
	row.add_theme_constant_override("separation", 3)
	add_child(row)
	row.add_child(UiParts.small_button("‹", func(): _step(-1)))
	_info = UiParts.small_label(Color("d7e6ec"))
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_info)
	row.add_child(UiParts.small_button("›", func(): _step(1)))

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 2
	scroll.offset_right = -2
	scroll.offset_top = 220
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


func _toggle(text: String, icon: Texture2D, group: ButtonGroup, on: bool, action: Callable) -> Button:
	var b := FitButton.new(text, 6)
	b.icon = icon
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 6)
	b.add_theme_constant_override("h_separation", 1)
	b.add_theme_color_override("font_pressed_color", Color("ffd166"))
	b.add_theme_color_override("font_hover_pressed_color", Color("ffd166"))
	b.pressed.connect(action)
	return b


func _set_look(season: String, night: bool) -> void:
	_season = season
	_night = night
	_season_name.text = Seasons.label(season)
	_preview.season = season
	_preview.night = night
	for tile in _tiles:
		tile.season = season
		tile.night = night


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
		tile.season = _season
		tile.night = _night
		tile.tapped.connect(_select.bind(i))
		cell.add_child(tile)
		var led := StatusLights.new(AssetStatus.state(AssetCatalog.key_of(_items[i])), true)
		led.position = Vector2(TILE.x - 9, 2)
		tile.add_child(led)
		# A plain Label, not a FitLabel: a FitLabel never goes narrower than its
		# widest word, and a long one-word name (German "Wissenschaftlerin", #721)
		# would widen its column off the screen. This one breaks inside the word.
		var name_label := Label.new()
		name_label.add_theme_color_override("font_color", Color("9fc3d6"))
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.text = tr(str(_items[i].name))
		name_label.custom_minimum_size = Vector2(TILE.x, 0)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	_preview.season = _season
	_preview.night = _night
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
