extends Control
## The calendar (issue #146): one Vraki month at a time, in five-day weeks
## (Freeday .. Forrday, data/calendar.json). Each day shows its number, the
## weather (today where Sinoi is; past days where he fished) and how many
## fish he caught, with the one he caught most. Fish sense shows the
## weather of the days ahead too, where he is (issue #147). Tap a day for what he caught.
## < > step through the months, from the start (Adrian 1015 A.G.) to today's.
## Opened from the date on the map's top bar; back goes to the map.

const CELL_H := 30.0
const MONTH := 0.62   # the month's share of a wide screen; the picked day has the rest

var _today := 1
var _year := 0
var _month := ""
var _title: Label
var _summary: Label
var _grid: GridContainer
var _scroll: ScrollContainer
var _side: ScrollContainer    # the picked day, beside the month on a wide screen
var _about: VBoxContainer
var _prev: Button
var _next: Button
var _days := {}
var _month_parts: Array = []
var _explained := 0


func _ready() -> void:
	theme = UiTheme.build()
	var bg := ColorRect.new()
	bg.color = Color("0d1b2a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var save: Dictionary = SaveManager.data
	_today = int(save.get("play", {}).get("day", 1))
	_days = DayLog.days(save)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Map"), go_back))
	var heading := UiParts.line(tr("Calendar"), 10, Color("f3e3b3"))
	top.add_child(heading)

	var nav := HBoxContainer.new()
	nav.set_anchors_preset(Control.PRESET_TOP_WIDE)
	nav.offset_left = 4
	nav.offset_right = -4
	nav.offset_top = 18
	nav.offset_bottom = 32
	TapSize.under_bar(nav)
	add_child(nav)
	_prev = UiParts.small_button("<", func(): _step(-1))
	_prev.custom_minimum_size = Vector2(22, 0)
	_prev.tooltip_text = tr("Month before")
	nav.add_child(_prev)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 9)
	_title.add_theme_color_override("font_color", Color("ffd166"))
	nav.add_child(_title)
	_next = UiParts.small_button(">", func(): _step(1))
	_next.custom_minimum_size = Vector2(22, 0)
	_next.tooltip_text = tr("Month after")
	nav.add_child(_next)
	# A controller turns the months with L1 and R1 (Q and E), not by going to the arrows.
	for b in [_prev, _next]:
		b.set_meta("no_pad_focus", true)
	nav.add_to_group(PadTabs.GROUP)
	PadTabs.ends(nav)

	_summary = UiParts.small_label(Color("9fc3d6"))
	_summary.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_summary.offset_left = 4
	_summary.offset_right = -4
	_summary.offset_top = 33
	_summary.offset_bottom = 43
	TapSize.under_bar(_summary)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_summary)

	var heads := GridContainer.new()
	heads.columns = VrakiDate.weekdays().size()
	heads.set_anchors_preset(Control.PRESET_TOP_WIDE)
	heads.offset_left = 4
	heads.offset_right = -4
	heads.offset_top = 45
	heads.offset_bottom = 54
	TapSize.under_bar(heads)
	heads.add_theme_constant_override("h_separation", 2)
	add_child(heads)
	for w in VrakiDate.weekdays():
		var l := UiParts.small_label(Color("ffd166") if str(w) == str(VrakiDate.config().get("rest_day", "")) else Color("c9dbe4"))
		l.text = _abbrev(tr(str(w)))
		l.tooltip_text = tr(str(w))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heads.add_child(l)

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_top = 56
	_scroll.offset_left = 4
	_scroll.offset_right = -4
	_scroll.offset_bottom = -4
	TapSize.under_bar(_scroll)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = VrakiDate.weekdays().size()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 2)
	_scroll.add_child(_grid)

	# Beside it on a wide screen, the picked day (white paper chapter 16, "List").
	_side = ScrollContainer.new()
	_side.set_anchors_preset(Control.PRESET_FULL_RECT)
	_side.anchor_left = MONTH
	_side.offset_top = 18
	_side.offset_left = 6
	_side.offset_right = -4
	_side.offset_bottom = -4
	TapSize.under_bar(_side)
	_side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side.follow_focus = true
	_side.add_to_group(ListPair.DETAIL)
	add_child(_side)
	_about = VBoxContainer.new()
	_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about.add_theme_constant_override("separation", 4)
	_side.add_child(_about)
	_month_parts = [nav, _summary, heads, _scroll]
	resized.connect(_lay_out)
	_lay_out()

	var d := VrakiDate.of(_today)
	_show(int(d.year), str(d.month))
	await get_tree().process_frame
	_scroll_to_today()


## Upright the month takes the whole width; on a wide screen, MONTH of it.
func _lay_out() -> void:
	var wide := ScreenFit.landscape(size)
	_side.visible = wide
	for c in _month_parts:
		(c as Control).anchor_right = MONTH if wide else 1.0


## The day shown beside the month.
func _explain(day: int) -> void:
	if not _side.visible or day == _explained:
		return
	_explained = day
	for c in _about.get_children():
		_about.remove_child(c)
		c.queue_free()
	CalendarDayPanel.fill(_about, day, _today)
	_side.scroll_vertical = 0


## The button strip.
func prompts() -> Array:
	return [["tabs", tr("Months")], ["move", tr("Move")], ["ui_accept", tr("Select")], ["ui_cancel", tr("Map")]]


func go_back() -> bool:
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
	return true


## "Freeday" -> "Fre" (the first three letters of the translated name).
static func _abbrev(name: String) -> String:
	return name.left(3)


func _start() -> Dictionary:
	return VrakiDate.config().get("start", {"year": 1015, "month": "Adrian"})


## The months you can step through: from the start's month to today's.
func _month_number(year: int, month: String) -> int:
	return year * VrakiDate.months().size() + VrakiDate.month_index(month)


func _input(event: InputEvent) -> void:
	var step := PadTabs.step(event)
	var pad := get_node_or_null("/root/PadInput")
	if step == 0 or pad == null or not pad.uses_buttons() or TopPanel.covers(self):
		return
	_step(-step if is_layout_rtl() else step)
	get_viewport().set_input_as_handled()


func _step(by: int) -> void:
	if (by < 0 and _prev.disabled) or (by > 0 and _next.disabled):
		return
	var n := _month_number(_year, _month) + by
	var months := VrakiDate.months()
	_show(n / months.size(), str(months[n % months.size()].name))
	_scroll.scroll_vertical = 0


func _show(year: int, month: String) -> void:
	_year = year
	_month = month
	var first := _month_number(int(_start().year), str(_start().month))
	var now := VrakiDate.of(_today + Skills.forecast_days(SaveManager.data))
	var last := _month_number(int(now.year), str(now.month))
	var n := _month_number(year, month)
	_prev.disabled = n <= first
	_next.disabled = n >= last
	_title.text = tr("%s, %d %s") % [tr(month), year, tr(str(VrakiDate.config().get("era", "A.G.")))]
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var start_day := VrakiDate.day_of(year, month, 1)
	var length := int(VrakiDate.months()[VrakiDate.month_index(month)].days)
	var fish := 0
	var fished := 0
	var save: Dictionary = SaveManager.data
	var here := str(save.get("location", ""))
	# Fish sense: the days ahead whose weather Sinoi senses, where he is (issue #147).
	var sensed := {}
	for f in Skills.forecast(save, here):
		sensed[int(f.day)] = str(f.kind)
	for i in length:
		var day := start_day + i
		var cell := CalendarDay.new()
		cell.custom_minimum_size = Vector2(0, CELL_H)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.number = i + 1
		cell.day = day
		cell.today = day == _today
		cell.before = day < 1
		cell.ahead = day > _today
		cell.festival = Roundies.festival_on(day) or not Competitions.on_day(day).is_empty()   # and the fishing competitions (#725)
		cell.rest = VrakiDate.weekdays()[i % VrakiDate.weekdays().size()] == VrakiDate.config().get("rest_day", "")
		var info: Dictionary = _days.get(day, {})
		if not info.is_empty():
			cell.count = int(info.count)
			cell.fish_art = FishCatalog.art(_most(info.fish), 16)
			fish += int(info.count)
			fished += 1
		if cell.today:
			cell.sky = Weather.icon(Weather.at(day, here))
		elif not info.is_empty() and not info.places.is_empty():
			cell.sky = Weather.icon(Weather.at(day, str(info.places[0])))
		elif sensed.has(day):
			cell.sky = Weather.icon(sensed[day])
		cell.picked.connect(_open_day)
		cell.focus_entered.connect(_explain.bind(day))
		_grid.add_child(cell)
	_summary.text = tr("%d fish on %d days this month") % [fish, fished] if fish > 0 else tr("No fish caught this month yet")


static func _most(counts: Dictionary) -> String:
	var best := ""
	for id in counts:
		if best == "" or int(counts[id]) > int(counts[best]):
			best = str(id)
	return best


func _scroll_to_today() -> void:
	for cell in _grid.get_children():
		if cell is CalendarDay and cell.today:
			_scroll.ensure_control_visible(cell)
			_explain(cell.day)
			cell.grab_focus()
			return


func _open_day(day: int) -> void:
	if _side.visible:
		_explain(day)
		return
	OverlayPanel.open(CalendarDayPanel.new(day, _today), self)
