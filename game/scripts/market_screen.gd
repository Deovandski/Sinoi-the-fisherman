extends Control
## The market at Sinoi's place (issue #60): every fish in the backpack with
## today's price here and how far it is from this market's usual price. Tap
## a fish to leave it out; Sell sells the rest. Fish not sold stay in the
## backpack for a market that pays more. After a trip, Sleep ends the day;
## opened from the map, Back returns there.

var _save: Dictionary
var _place := ""
var _day := 1
var _bag: Backpack
var _list: VBoxContainer
var _rows := {}           # piece id -> Button (toggle: on = sell it)
var _sell: Button
var _note: HBoxContainer
var _purse: Money


func _ready() -> void:
	theme = UiTheme.build()
	_save = SaveManager.data
	_place = str(_save.get("location", Travel.start()))
	_day = int(_save.play.get("day", 1))
	_bag = Bags.backpack(_save.play)
	Sound.music_for("world", _place, Seasons.now(_save))

	var bg := ColorRect.new()
	bg.color = Color("2a1d22")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	if not Market.after_trip:
		top.add_child(UiParts.back_button(tr("< Map"), _to_map))
	var title := Label.new()
	title.text = tr("%s market") % tr(str(Travel.place(_place).get("name", _place)))
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color("f3e3b3"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_purse = Money.new(0, 8, Color("ffd166"))
	top.add_child(_purse)

	# The help line and the list share a column, so a line that wraps further
	# in another language pushes the list down (issue #28).
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 4
	column.offset_right = -4
	column.offset_top = 17
	column.offset_bottom = -50
	column.add_theme_constant_override("separation", 3)
	add_child(column)
	var sub := UiParts.small_label(Color("c0cbdc"))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.text = tr("%s. Prices change every day, and every market pays its own. Tap a fish to keep it.") % VrakiDate.text(_day)
	column.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)

	_note = HBoxContainer.new()
	_note.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_top = -48
	_note.offset_bottom = -36
	_note.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_note)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 4
	row.offset_right = -4
	row.offset_top = -34
	row.offset_bottom = -12
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	_sell = Money.button(tr("Sell: %s"), [0], _on_sell)
	_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_sell)
	if Market.after_trip:
		var sleep := Button.new()
		sleep.text = tr("Sleep")
		sleep.add_theme_font_size_override("font_size", 8)
		sleep.pressed.connect(_on_sleep)
		row.add_child(sleep)
	_build_rows()


func _build_rows() -> void:
	for child in _list.get_children():
		child.queue_free()
	_rows.clear()
	var names: Array = FishCatalog.rewards().get("quality_names", ["Normal"])
	for piece in _bag.fish():
		var data: Dictionary = piece.get("data", {})
		var fish := str(data.get("fish", piece.item))
		data["fish"] = fish
		var price := Market.price(data, _place, _day, Skills.market_bonus(_save))
		# How today's price here compares with this market's usual one.
		var change := roundi((Market.swing(_day, _place, fish) - 1.0) * 100.0)
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = Market.buys(_place, fish)
		b.disabled = not Market.buys(_place, fish)
		b.custom_minimum_size = Vector2(0, 22)
		b.toggled.connect(func(_on: bool): _refresh())
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 3
		line.offset_right = -4
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 4)
		b.add_child(line)
		var icon := TextureRect.new()
		icon.texture = FishCatalog.art(fish, 16)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(16, 16)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var what := UiParts.small_label(Color("eef6fa"))
		var quality: String = names[clampi(int(data.get("quality", 0)), 0, names.size() - 1)]
		what.text = "%s, %s, %.0f cm" % [tr(str(FishCatalog.entry(fish).get("name", fish))), tr(quality), float(data.get("size_cm", 0))]
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.clip_text = true
		what.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(what)
		var cost := Money.new(price, 7, Color("ffd166"))
		cost.interactive = false
		cost.visible = price > 0
		line.add_child(cost)
		var trend := UiParts.small_label(Color("63c74d") if change > 3 else (Color("e43b44") if change < -3 else Color("ffd166")))
		trend.text = ("+%d%%" % change) if change >= 0 else ("%d%%" % change)
		if Market.is_hash(fish):
			trend.text = tr("trophy") if Market.wants_hash(_place) else tr("not wanted")
			trend.add_theme_color_override("font_color", Color("b55088") if Market.wants_hash(_place) else Color("5a6988"))
		trend.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(trend)
		b.set_meta("piece", piece)
		b.set_meta("price", price)
		_list.add_child(b)
		_rows[int(piece.id)] = b
	if _bag.fish().is_empty():
		var empty := UiParts.small_label(Color("c0cbdc"))
		empty.text = tr("Nothing to sell: the backpack is empty.")
		_list.add_child(empty)
	# Trinkets from the White Roundies (issue #161): one at a time.
	var mine := Roundies.owned(_save)
	if not mine.is_empty():
		var head := UiParts.small_label(Color("f3e3b3"))
		head.text = tr("Trinkets")
		_list.add_child(head)
		for t in Roundies.keepsakes():
			var n := int(mine.get(str(t.id), 0))
			if n <= 0:
				continue
			var b := Money.button(tr("Sell 1 %s (%d left): %s") % [tr(str(t.name)), n, "%s"], [int(t.get("pearls", 0))], _sell_trinket.bind(str(t.id)), 7)
			_list.add_child(b)
	_build_bags()
	_build_gear()
	_refresh()


## Backpacks (issue #192): Sinoi's, then the bigger ones this market sells.
func _build_bags() -> void:
	var head := UiParts.small_label(Color("f3e3b3"))
	head.text = tr("Backpacks")
	_list.add_child(head)
	var have := Bags.current(_save.play)
	var hs := Bags.size_of(have)
	var mine := UiParts.small_label(Color("c0cbdc"))
	mine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mine.text = tr("Yours: %s, %d x %d. %s") % [tr(str(have.name)), hs.x, hs.y, tr(str(have.get("about", "")))]
	_list.add_child(mine)
	var purse := int(_save.get("pearls", 0))
	for b in Bags.better(_save.play):
		var s := Bags.size_of(b)
		var price := int(b.get("pearls", 0))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		var what := UiParts.small_label(Color("eef6fa"))
		what.text = tr("%s, %d x %d. %s") % [tr(str(b.name)), s.x, s.y, tr(str(b.get("about", "")))]
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(what)
		var buy := Money.button(tr("Buy: %s"), [price], _buy_bag.bind(str(b.id)), 7)
		buy.disabled = purse < price
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(buy)
		_list.add_child(line)


func _buy_bag(id: String) -> void:
	if not Bags.buy(_save, id):
		return
	Sound.play("coins")
	_bag = Bags.backpack(_save.play)
	SaveManager.save_local()
	for child in _note.get_children():
		_note.remove_child(child)
		child.queue_free()
	var note := UiParts.small_label(Color("ffd166"))
	note.text = tr("Sinoi now carries the %s.") % tr(str(Bags.current(_save.play).name))
	_note.add_child(note)
	_build_rows()


## Rods, reels and tackle (issue #45): what Sinoi carries, then what this
## market sells him. A new rod or reel replaces his; it all goes in the backpack.
func _build_gear() -> void:
	var head := UiParts.small_label(Color("f3e3b3"))
	head.text = tr("Rods, reels and tackle")
	_list.add_child(head)
	var have := Gear.carried(_bag)
	var mine := UiParts.small_label(Color("c0cbdc"))
	mine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var names: Array = [tr(str(have.rod.name))]
	if not (have.reel as Dictionary).is_empty():
		names.append(tr(str(have.reel.name)))
	for t in have.tackle:
		names.append(tr(str(t.name)))
	mine.text = tr("Yours: %s. %s") % [", ".join(names), Gear.lands_text(str(have.rod.get("weight", "light")))]
	_list.add_child(mine)
	var offers := Gear.offers(_bag)
	var purse := int(_save.get("pearls", 0))
	for group in ["rods", "reels", "tackle"]:
		for e in offers[group]:
			var price := int(e.get("pearls", 0))
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			var what := UiParts.small_label(Color("eef6fa"))
			what.text = "%s. %s" % [tr(str(e.name)), Gear.about(e)]
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(what)
			var buy := Money.button(tr("Buy: %s"), [price], _buy_gear.bind(str(e.id)), 7)
			buy.disabled = purse < price
			buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(buy)
			_list.add_child(line)


func _buy_gear(id: String) -> void:
	var why := Gear.buy(_save, id)
	for child in _note.get_children():
		_note.remove_child(child)
		child.queue_free()
	var note := UiParts.small_label(Color("ffd166"))
	if why == "":
		Sound.play("coins")
		_bag = Bags.backpack(_save.play)
		SaveManager.save_local()
		note.text = tr("Sinoi now carries the %s.") % tr(str(Gear.entry(id).name))
	elif why == "room":
		note.text = tr("No room in the backpack for it.")
		note.add_theme_color_override("font_color", Color("e43b44"))
	else:
		return
	_note.add_child(note)
	_build_rows()


func _sell_trinket(id: String) -> void:
	var kept := Roundies.sell(_save, id)
	if kept < 0:
		return
	Sound.play("coin")
	SaveManager.save_local()
	for child in _note.get_children():
		_note.remove_child(child)
		child.queue_free()
	_note.add_child(Money.text(tr("Sold for %s."), [kept], 8, Color("ffd166")))
	_build_rows()


func _chosen() -> Array:
	var out := []
	for id in _rows:
		if _rows[id].button_pressed:
			out.append(_rows[id].get_meta("piece"))
	return out


func _refresh() -> void:
	var total := 0
	var count := 0
	for id in _rows:
		if _rows[id].button_pressed:
			total += int(_rows[id].get_meta("price"))
			count += 1
	Money.relabel(_sell, tr_n("Sell %d fish: %s", "Sell %d fish: %s", count) % [count, "%s"], [total])
	_sell.disabled = count == 0
	_sell.queue_redraw()
	_purse.amount = int(_save.get("pearls", 0))


func _on_sell() -> void:
	var sale := Market.sell(_save, _bag, _chosen(), _place)
	var earned := int(sale.earned)
	Sound.play("coins" if earned >= 20 else "coin")
	_save.play.backpack = _bag.to_dict()
	SaveManager.save_local()
	for child in _note.get_children():
		_note.remove_child(child)
		child.queue_free()
	if int(sale.forway) > 0:
		_note.add_child(Money.text(tr("Sold for %s; Forway took %s."), [earned, int(sale.forway)], 8, Color("ffd166")))
	else:
		_note.add_child(Money.text(tr("Sold for %s."), [earned], 8, Color("ffd166")))
	_build_rows()


## Home or an inn (issue #126).
func _on_sleep() -> void:
	SaveManager.save_local()
	InnScreen.go_to_bed(self)


func _to_map() -> void:
	Market.after_trip = false
	get_tree().change_scene_to_file("res://scenes/play_map.tscn")
