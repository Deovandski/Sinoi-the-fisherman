class_name TownCard
extends PanelContainer
## The picked town's picture, big (white paper chapter 9, "Choosing a town"):
## opened from the strip's small one, or with Y. Beside it (under it on an
## upright screen) every way to travel there, or today in his own town. It
## stays open while he looks at other towns. The world map (PlayMap) fills
## `under`, right under the picture, and `side`.

signal way_picked(i: int)
signal refit   ## what it holds got another height: fit() again

const PIC_W := 150.0
const SIDE_W := 146.0
const PIC_LEAST := 76.0  # how low a phone's picture may shrink for the list under it

var wide := false
var place := ""
var picture: TownPicture
var under: VBoxContainer
var side: VBoxContainer
var _scroll := ScrollContainer.new()
var _pic_h := 0.0


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = TownStrip.BACK
	style.border_color = TownStrip.EDGE
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)


## A new town (or the same, again): the picture, and empty columns to fill.
func start(p_place: String, day: int, width: float, p_wide: bool) -> void:
	var at := _scroll.scroll_vertical if p_place == place else 0
	wide = p_wide
	place = p_place
	for c in _scroll.get_children():
		_scroll.remove_child(c)
		c.queue_free()
	var room := width - 10.0
	var col := PIC_W if wide else room
	var body: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	body.add_theme_constant_override("separation", 6 if wide else 3)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	body.minimum_size_changed.connect(func(): refit.emit())
	var left := _column(col)
	body.add_child(left)
	_pic_h = roundf(col * 0.625) if CityViews.has(place) else 56.0
	picture = TownPicture.new(place, Vector2(col, _pic_h), day)
	left.add_child(picture)
	if picture.weather != null:
		picture.badge(_weather_tag(picture.weather.kind), Control.PRESET_BOTTOM_LEFT)
	under = _column(col)
	left.add_child(under)
	side = _column(SIDE_W if wide else room)
	body.add_child(side)
	_scroll.set_deferred("scroll_vertical", at)


## As tall as what it holds, or as the room there is.
func fit(room: float) -> Vector2:
	var need := (_scroll.get_child(0) as Control).get_combined_minimum_size().y if _scroll.get_child_count() > 0 else 0.0
	# Over a phone's footer, a list a little too long takes it from the picture.
	if not wide and picture != null:
		var over := need + _pic_h - picture.custom_minimum_size.y - (room - 10.0)
		var h := roundf(clampf(_pic_h - over, minf(PIC_LEAST, _pic_h), _pic_h))
		need += h - picture.custom_minimum_size.y
		picture.custom_minimum_size.y = h
	_scroll.custom_minimum_size.y = maxf(minf(need, room - 10.0), 20.0)
	return get_combined_minimum_size()


## All the ways, as rows; the one he'd take is framed in gold.
func add_ways(save: Dictionary, ways: Array, picked: int, trip: Dictionary, perks: Callable) -> void:
	for i in ways.size():
		var way := str(ways[i])
		var its := Travel.trip_for(str(trip.from), str(trip.to), way, int(trip.get("day", 0)))   # its own road (#1130)
		var row := WayRow.new(save, way, its, str(perks.call(way, its)), i == picked)
		row.pressed.connect(func(): way_picked.emit(i))
		side.add_child(row)
		if i == picked:
			_scroll.ensure_control_visible.call_deferred(row)


static func _column(width: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.custom_minimum_size.x = width
	box.size_flags_horizontal = Control.SIZE_FILL
	box.set_meta("column_width", width)
	return box


static func _weather_tag(kind: String) -> Control:
	var tag := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.16, 0.85)
	style.content_margin_left = 2
	style.content_margin_right = 3
	tag.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(row)
	var pic := TextureRect.new()
	pic.texture = Weather.icon(kind)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var word := Label.new()   # in the picture's corner: always one line
	word.text = Weather.label(kind)
	word.add_theme_font_size_override("font_size", 7)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(word)
	return tag


## One way to travel: its scene, its name and price, and what it gives.
class WayRow extends Button:
	var _in := MarginContainer.new()

	func _init(save: Dictionary, way: String, trip: Dictionary, perks: String, picked: bool) -> void:
		focus_mode = Control.FOCUS_NONE
		set_meta("no_pad_focus", true)
		set_meta("way", way)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("22305a") if picked or state.begins_with("hover") else Color("16203a")
			box.border_color = TownStrip.EDGE if picked else Color("3d5596")
			box.set_border_width_all(1)
			add_theme_stylebox_override(state, box)
		for side in ["left", "top", "right", "bottom"]:
			_in.add_theme_constant_override("margin_" + side, 2)
		_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_in.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_in)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_in.add_child(row)
		var scene := TownStrip.scene_of(save, way, trip)
		scene.custom_minimum_size = Vector2(44, 19)
		scene.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(scene)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(words)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 2)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(top)
		top.add_child(TownStrip.way_name(way, trip))
		var cost := TownStrip.fare(save, trip, way)
		cost.size_flags_horizontal = Control.SIZE_SHRINK_END
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(cost)
		var what := UiParts.paragraph(perks, 6, Color("c0cbdc"))
		what.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(what)
		_in.minimum_size_changed.connect(_fit)

	## As tall as what's in it (a button only counts its own caption).
	func _fit() -> void:
		custom_minimum_size = _in.get_combined_minimum_size()

	func _has_point(point: Vector2) -> bool:
		return TapSize.has_point(self, point)
