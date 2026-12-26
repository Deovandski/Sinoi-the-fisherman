class_name RoadEventCard
extends Control
## An encounter on the road (issue #253): the screen dims, a card says what
## happened and offers its choices. A choice that's played (a short escape
## fight) is marked with a ▶. After the choice the card says what it cost or
## gave, and Go on closes it. It can't be closed without choosing: the road
## doesn't wait (back does nothing while it's open).
##
##   var card := RoadEventCard.new()
##   add_child(card)
##   card.show_event(event, choices)          # from data/road_events.json
##   card.chosen.connect(func(choice): ...)
##   card.show_result(tr("Made it!"), lines)  # lines from RoadEvents.apply()
##   card.done.connect(...)
##
## An event with a "picture" (a sheet under assets/placeholder/, issue #1090)
## shows it over its words, when there's room for it.

signal chosen(choice: Dictionary)
signal done

const WIDTH := 160.0
const WIDE := 230.0   # on a wide screen, so a long story takes fewer lines

var _box: VBoxContainer
var _panel: PanelContainer
var _picture: SheetArt   # the event's, while it's told


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(TopPanel.KEEPS)   # a controller stays in it; B doesn't close it
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101d2c")
	style.border_color = Color("e43b44")
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(_width(), 0)
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	_panel.add_child(_box)


## The legend (issue #537): no Back, the card has to be answered.
func prompts() -> Array:
	return [["move", tr("Move")], ["ui_accept", tr("Select")]]


## The legend stays off the card.
func prompts_avoid() -> Rect2:
	return _panel.get_global_rect()


## Back while a card is open: handled, nothing happens (it must be answered).
func go_back() -> bool:
	return true


func _width() -> float:
	return WIDE if ScreenFit.landscape(get_viewport_rect().size) else WIDTH


func _clear() -> void:
	_picture = null
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_width() - 12, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func show_event(e: Dictionary, choices: Array) -> void:
	_clear()
	_panel.custom_minimum_size.x = _width()
	if str(e.get("picture", "")) != "":
		_picture = SheetArt.new("res://assets/placeholder/" + str(e.picture), "idle", 1.0)
		_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_box.add_child(_picture)
	_box.add_child(_label(tr(str(e.get("title", ""))), 9, Color("ffd166")))
	_box.add_child(_label(tr(str(e.get("text", ""))), 7, Color("eef6fa")))
	if not choices.is_empty() and choices.all(func(c): return c.has("icon")):
		_box.add_child(_tiles(choices))
		_center.call_deferred()
		return
	for choice in choices:
		var words := _words(choice)
		var b: Button
		if int(choice.get("price", 0)) > 0:   # a night at a road inn (issue #260)
			b = Money.button(words + ": %s", [int(choice.price)], func(): chosen.emit(choice), 8)
		else:
			b = Button.new()
			b.text = ("▶ " + words) if choice.has("play") or choice.has("festival") else words
			b.add_theme_font_size_override("font_size", 8)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(func(): chosen.emit(choice))
		b.custom_minimum_size = Vector2(0, 18)
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = bool(choice.get("poor", false))
		_box.add_child(b)
	_center.call_deferred()


func _words(choice: Dictionary) -> String:
	if choice.get("slip", false):
		return tr("Slip past (Danger sense)")
	if choice.get("escort", false):
		return tr("Leave it to the escort")
	if choice.get("crew", false):   # issue #1140
		return tr("Leave it to the crew (%d%% safe)") % roundi(RoadGuards.chance("crew") * 100.0)
	return tr(str(choice.get("text", "")))


## Choices with an icon (the night's, issue #316) as tiles like the map's
## place buttons, three to a row: the icon, a short word, the price (or Free).
## Hold one for its whole name and what it does.
func _tiles(choices: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = mini(choices.size(), 3)
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid.custom_minimum_size = Vector2(_width() - 12, 0)
	for choice in choices:
		var price := int(choice.get("price", 0))
		var under: Control
		if choice.get("no_price", false):   # not a night: Craft by the fire (#783)
			under = null
		elif price > 0:
			under = Money.text("%s", [price], 6, Color("eef6fa"), false)
		else:
			var free := UiParts.line(tr("Free"), 6, Color("63c74d"))
			under = free
		var words := str(choice.get("text", ""))
		var b := UiParts.icon_tile(choice.icon, str(choice.get("caption", words)), words, func(): chosen.emit(choice), under)
		b.disabled = bool(choice.get("poor", false))
		if b.disabled:
			b.modulate = Color(1, 1, 1, 0.45)
		Explain.attach(b, words, str(choice.get("about", "")), choice.icon)
		grid.add_child(b)
	return grid


## What the choice did: an optional headline, then a line for each effect.
func show_result(headline: String, lines: Array) -> void:
	_clear()
	if headline != "":
		_box.add_child(_label(headline, 9, Color("ffd166")))
	if lines.is_empty() and headline == "":
		_box.add_child(_label(tr("Sinoi carries on."), 7, Color("eef6fa")))
	for line in lines:
		_box.add_child(_line(line))
	var go := Button.new()
	go.text = tr("Go on")
	go.add_theme_font_size_override("font_size", 8)
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(func():
		done.emit()
		queue_free())
	_box.add_child(go)
	_center.call_deferred()


## One effect, in words.
func _line(l: Dictionary) -> Control:
	var n := int(l.get("amount", 0))
	var bad := Color("e43b44")
	var good := Color("63c74d")
	match str(l.get("what", "")):
		"pearls":
			var balls := Money.text(tr("Lost %s.") if n < 0 else tr("Got %s."), [absi(n)], 7, bad if n < 0 else good, false)
			balls.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			return balls
		"fish", "tackle":
			return _label(tr("Lost the %s.") % str(l.get("name", "")), 7, bad)
		"xp":
			return _label((tr("Lost %d XP.") if n < 0 else tr("Gained %d XP.")) % absi(n), 7, bad if n < 0 else good)
		"energy":
			if n < 0:
				return _label(tr("Lost %d%% energy.") % Battery.share(-n), 7, bad)
			return _label(tr("Gained %d%% energy.") % Battery.share(n), 7, good)
		"days":
			return _label(tr_n("Lost %d day on the road.", "Lost %d days on the road.", n) % n, 7, bad)
		"trinket":
			return _label(tr("Got a %s.") % str(l.get("name", "")), 7, good)
		"catch":   # a fish from a passing school (issue #375)
			var caught := tr("Caught a %s: %s, %.1f cm. +%d XP.") % [str(l.get("name", "")), str(l.get("quality", "")), float(l.get("size_cm", 0.0)), int(l.get("xp", 0))]
			if not bool(l.get("packed", true)):
				caught += " " + tr("No room in the backpack: it waits in the hand.")
			return _label(caught, 7, good)
		"found":   # forage and finds (issue #747)
			var found := tr("Found: %s (%d).") % [str(l.get("name", "")), n]
			if not bool(l.get("packed", true)):
				found += " " + tr("No room in the backpack: it waits in the hand.")
			return _label(found, 7, good)
		"steen":   # wild Steen picked (issue #760)
			var steen := tr_n("Picked %d bundle of Steen.", "Picked %d bundles of Steen.", n) % n
			if bool(l.get("chewed", false)):
				steen += " " + tr("Sinoi chews one at once. Calm again.")
			return _label(steen, 7, good)
		"said":   # what happened (issue #1090)
			return _label(str(l.get("text", "")), 7, Color("eef6fa"))
		"legend":   # pointed to one (issue #1090): it's a quest
			return _label(str(l.get("text", "")) + " " + (tr("It's in your quests now.") if bool(l.get("tracked", false)) else tr("It's in your quests now. Track it in the Journal.")), 7, good)
		"camp":
			return _label(tr("Sinoi will sleep at the merchants' campfire tonight."), 7, good)
		"egua":
			return _label(tr("A tamed Egua was tied behind the cart. It's Sinoi's now!"), 7, good)
		"lent":   # the stranger's blood contract (issue #270)
			var lent := Money.text(tr("Lent %s on a blood contract."), [n], 7, Color("ffd166"), false)
			lent.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 1)
			box.add_child(lent)
			box.add_child(_label((tr("If he keeps it, collect it at any Forway embassy from %s.") % VrakiDate.text(int(l.get("due", 0)))).replace("..", "."), 7, Color("c0cbdc")))
			return box
	if str(l.get("name", "")) == "lend":
		return _label(tr("Sinoi has too little on him to lend."), 7, Color("c0cbdc"))
	return _label(tr("Nothing to take."), 7, Color("c0cbdc"))


func _center() -> void:
	_panel.reset_size()
	if _picture != null and _panel.get_combined_minimum_size().y > size.y - 8.0:   # a short window: the words and the choices first
		_picture.visible = false
		_panel.reset_size()
	_panel.position = ((size - _panel.size) / 2.0).round()
