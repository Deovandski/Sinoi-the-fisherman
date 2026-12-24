class_name CalendarDayPanel
extends OverlayPanel
## A day on the calendar, opened (issue #146): its date, the weather and
## every fish Sinoi caught that day, with where.

var _day := 1
var _today := 1


func _init(day: int = 1, today: int = 1) -> void:
	_day = day
	_today = today


func build() -> void:
	super.build()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	var title := label(VrakiDate.text(_day), 9, Color("ffd166"), true)
	title.custom_minimum_size.x = WIDTH - 32
	head.add_child(title)
	head.add_child(UiParts.small_button("X", close))
	box.add_child(head)
	_lines()


## The day's lines in `into`, with no panel: the calendar shows them beside
## the month on a wide screen.
static func fill(into: VBoxContainer, day: int, today: int) -> void:
	var p := CalendarDayPanel.new(day, today)
	p.box = into
	into.add_child(p.label(VrakiDate.text(day), 9, Color("ffd166"), true))
	p._lines()
	p.free()


func _lines() -> void:
	var save: Dictionary = SaveManager.data
	var sub := VrakiDate.weekday(_day)
	if VrakiDate.is_rest_day(_day):
		sub = tr("%s, the rest day") % sub
	if _day == _today:
		sub = tr("Today. %s") % sub
	box.add_child(label(sub, 7, Color("9fc3d6"), true))
	if Roundies.festival_on(_day):
		# As a chip, like the map's (issue #305): tap or hold for the sentence.
		var fest := NoticeChips.new(HudIcons.icon("pin"))
		fest.chip(HudIcons.icon("pennant"), {"mark": "dot", "tone": "gold"},
			{"title": tr("White Roundie festival"), "text": tr("The White Roundie festival in %s.") % tr(Roundies.festival_place())})
		box.add_child(fest)
	# The fishing competitions on that day (#725).
	var comps := Competitions.on_day(_day)
	if not comps.is_empty():
		var row := NoticeChips.new(HudIcons.icon("pin"))
		for c in comps:
			row.chip(HudIcons.icon("pennant"), {"mark": "dot", "tone": "gold"},
				{"title": tr(str(c.name)), "text": Competitions.when_text(c, Competitions.next_start(c, _day)) + " " + Competitions.type_text(str(c.type))})
		box.add_child(row)
	var place := DayLog.place_on(save, _day)
	if _day == _today and place == "":
		place = str(save.get("location", ""))
	if _day <= _today and place != "":
		var kind := Weather.at(_day, place)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.texture = Weather.icon(kind)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
		var w := label(tr("%s at %s") % [Weather.label(kind), tr(place)], 7, Color("d7e6ec"), true)
		w.custom_minimum_size.x = WIDTH - 24
		row.add_child(w)
		box.add_child(row)
	var catches := DayLog.on(save, _day)
	if _day > _today:
		# Fish sense (issue #147): the weather ahead, where Sinoi is.
		var here := str(save.get("location", ""))
		if _day - _today <= Skills.forecast_days(save):
			var kind := Weather.at(_day, here)
			# The sense's eye, then what the weather does to the fish, as chips
			# (issues #284, #305); hold for "Fish sense: Cloudy at Sanbi."
			var sensed := HBoxContainer.new()
			sensed.add_theme_constant_override("separation", 1)
			var eye := TextureRect.new()
			eye.texture = HudIcons.icon("eye")
			eye.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			eye.custom_minimum_size = Vector2(10, 14)
			eye.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			sensed.add_child(eye)
			# The row's title is the weather's name (the fish pop-up says
			# "Cloudy: more bite" with it); the hold says where (issue #309).
			var chips := FishChips.new(Weather.icon(kind), Weather.changes(kind), save, Weather.label(kind), tr("Fish sense: %s at %s.") % [Weather.label(kind), tr(here)] + " " + Weather.describe(kind))
			chips.custom_minimum_size.x = WIDTH - 19
			chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sensed.add_child(chips)
			box.add_child(sensed)
		else:
			box.add_child(label(tr("Still ahead. More Fish sense lets Sinoi feel the weather further ahead."), 7, Color("c9dbe4"), true))
		return
	if DayLog.rolled_on(save, _day):
		_rolled_day(save)
		return
	if catches.is_empty():
		box.add_child(label(tr("No fish caught."), 7, Color("c9dbe4"), true))
		return
	box.add_child(label(tr_n("%d fish caught:", "%d fish caught:", catches.size()) % catches.size(), 7, Color("f3e3b3"), true))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 1)
	for c in catches:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var art := TextureRect.new()
		art.texture = FishCatalog.art(str(c.get("fish", "")), 16)
		art.custom_minimum_size = Vector2(16, 16)
		art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		FishTap.attach(art, str(c.get("fish", "")))   # a tap: the fish pop-up (#940)
		row.add_child(art)
		var fish := FishCatalog.entry(str(c.get("fish", "")))
		var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
		var quality := str(names[clampi(int(c.get("quality", 0)), 0, names.size() - 1)])
		var text := tr("%s, %s, %.1f cm") % [tr(str(fish.get("name", c.get("fish", "")))), tr(quality), float(c.get("size_cm", 0.0))]
		if bool(c.get("night", false)):
			text += " " + tr("(night)")
		var l := label(text, 7, Color("d7e6ec"), true)
		l.custom_minimum_size.x = WIDTH - 32
		row.add_child(l)
		list.add_child(row)
	_add_list(list, catches.size())


## An old day, rolled into its totals (#636): its fish by kind, how many of each.
func _rolled_day(save: Dictionary) -> void:
	var d: Dictionary = DayLog.days(save).get(_day, {})
	var count := int(d.get("count", 0))
	box.add_child(label(tr_n("%d fish caught:", "%d fish caught:", count) % count, 7, Color("f3e3b3"), true))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 1)
	var kinds: Dictionary = d.get("fish", {})
	for id in kinds:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var art := TextureRect.new()
		art.texture = FishCatalog.art(str(id), 16)
		art.custom_minimum_size = Vector2(16, 16)
		art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		FishTap.attach(art, str(id))   # a tap: the fish pop-up (#940)
		row.add_child(art)
		var fish := FishCatalog.entry(str(id))
		var l := label(tr("%s (%d)") % [tr(str(fish.get("name", id))), int(kinds[id])], 7, Color("d7e6ec"), true)
		l.custom_minimum_size.x = WIDTH - 32
		row.add_child(l)
		list.add_child(row)
	_add_list(list, kinds.size())


## A list of `rows` rows, in a scroll past 8.
func _add_list(list: Control, rows: int) -> void:
	if rows > 8 and _panel != null:   # beside the month, the whole side scrolls
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(WIDTH - 12, 150)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.add_child(list)
		box.add_child(scroll)
	else:
		box.add_child(list)
