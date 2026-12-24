class_name RestaurantPanel
extends Control
## A town's restaurant (issue #712): the dishes it serves from the World
## Lore (Food.menu), each with its price and the energy it gives back. Eat
## one here, or take a snack away in the backpack for a fishing trip. Back
## closes it.
##
##   var place := RestaurantPanel.open(self, "Sanbi")
##   place.closed.connect(func(): ...)

signal closed

## Its two tabs (ShopFrame, issue #1070).
const HERE := "here"
const AWAY := "away"

var place := ""
var _save: Dictionary
var _bag: Backpack
var _frame: ShopFrame
var _counter: CounterArt
var _note := ""
var _note_color := Color("ffd166")


static func open(from: Node, at: String) -> RestaurantPanel:
	var panel := RestaurantPanel.new()
	panel.place = at
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	return panel


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_bag = Bags.backpack(_save.play)
	_frame = ShopFrame.new(tr("Restaurant"), tr("< Back"), close)
	_frame.fill = _fill
	add_child(_frame)
	_counter = CounterArt.new(Styles.cook_sheet(place))
	_frame.picture(_counter)
	move_to_front()
	_build()


func close() -> void:
	get_node("/root/SaveManager").save_local()
	closed.emit()
	queue_free()


func pad_first() -> Control:
	return _frame.first()


func _build() -> void:
	_frame.clear_side()
	var energy := int(_save.play.get("energy", 0))
	if _note != "":
		_frame.say(_note, _note_color)
	else:
		_frame.say(tr("Eat here for energy now, or take a snack for the next fishing trip."), Color("c0cbdc"), 7)
	_frame.say(tr("Energy: %d%%.") % Battery.percent(Battery.fraction_of(_save)), Color("63c74d") if energy > 0 else Color("f6757a"), 7)
	var list := []
	if not _dishes(HERE).is_empty():
		list.append({"id": HERE, "icon": HudIcons.icon("eat"), "text": tr("Eat here"), "color": Color("feae34"), "about": {"title": tr("Eat here"), "text": tr("Eaten on the spot: his energy back now.")}})
	if not _dishes(AWAY).is_empty():
		list.append({"id": AWAY, "icon": HudIcons.icon("backpack"), "text": tr("Take away"), "color": Color("63c74d"), "about": {"title": tr("Take away"), "text": tr("Goes in the backpack, to eat on a fishing trip.")}})
	# Full of energy already, he came for the road.
	var full := _dishes(HERE).all(func(d): return Food.why_not(_save, _bag, d, false) != "")
	_frame.show_tabs(list, AWAY if full else HERE)


## The dishes of a tab: eaten here, or taken away.
func _dishes(kind: String) -> Array:
	return Food.menu(place).filter(func(d): return bool(d.get("take", false)) if kind == AWAY else int(d.get("uses", 1)) <= 1)


func _fill(kind: String, body: VBoxContainer) -> void:
	var dishes := _dishes(kind)
	_counter.show_things(dishes.map(func(d): return Food.icon(d)))
	if kind == AWAY:
		var pack := Food.refillable(_bag, place)
		if not pack.is_empty():
			_add_refill(pack, body)
			body.add_child(ShopFrame.rule())
	# The same reason for every dish is said once, on top.
	var whys := dishes.map(func(d): return Food.why_not(_save, _bag, d, kind == AWAY))
	var shared: bool = str(whys[0]) != "" and whys.all(func(w): return w == whys[0])
	if shared:
		body.add_child(UiParts.paragraph(whys[0], 7, Color("f6a66f")))
	for i in dishes.size():
		if i > 0:
			body.add_child(ShopFrame.rule())
		_add_dish(dishes[i], kind, "" if shared else str(whys[i]), body)


## One dish: its picture, name and energy, a line about it, and its button
## with the price.
func _add_dish(d: Dictionary, kind: String, why: String, body: VBoxContainer) -> void:
	var share := Battery.share(int(d.energy), _save)
	var pack := int(d.get("uses", 1)) > 1
	var gives := tr("Fills his energy.") if bool(d.get("full", false)) else tr("+%d%% energy.") % share
	body.add_child(ShopFrame.heading(Food.icon(d), tr(str(d.name)), "" if pack else gives))
	body.add_child(UiParts.paragraph(tr(str(d.about)), 7, Color("9fc3d6")))
	if pack:
		body.add_child(UiParts.paragraph(tr("Feeds him %d times during a trip, +%d%% energy each.") % [int(d.uses), share], 7, Color("63c74d")))
	var b: Button
	if kind == AWAY:
		b = Money.button(tr("Take away: %s"), [int(d.pearls)], func(): _take(d), 8)
		b.set_meta("take", str(d.id))
	else:
		b = Money.button(tr("Eat here: %s"), [int(d.pearls)], func(): _eat(d), 8)
		b.set_meta("eat", str(d.id))
	b.disabled = Food.why_not(_save, _bag, d, kind == AWAY) != ""
	b.set_meta("pad_id", str(d.id))
	body.add_child(b)
	if why != "":
		body.add_child(UiParts.paragraph(why, 7, Color("f6a66f")))


func _add_refill(piece: Dictionary, body: VBoxContainer) -> void:
	var d := Food.dish(str(piece.item))
	var left := int((piece.get("data", {}) as Dictionary).get("left", 0))
	body.add_child(UiParts.paragraph(tr("His %s has %d of %d left.") % [tr(str(d.name)), left, int(d.get("uses", 1))], 7, Color("f3e3b3")))
	var b := Money.button(tr("Refill it for %s"), [int(d.get("refill", 0))], func(): _refill(piece), 8)
	b.disabled = int(_save.get("pearls", 0)) < int(d.get("refill", 0))
	b.set_meta("refill", str(d.id))
	body.add_child(b)


func _eat(d: Dictionary) -> void:
	var bars := Food.eat_here(_save, d)
	if bars < 0:
		return
	Sound.play("coins")
	_note = tr("Sinoi eats the %s: +%d%% energy.") % [tr(str(d.name)), Battery.share(bars, _save)]
	_note_color = Color("63c74d")
	get_node("/root/SaveManager").save_local()
	_build()
	# Word of a legend over the meal (#728).
	if RumourCard.from_town(self, _save, place, int(_save.play.get("day", 1)), "meal", tr("A rumour over a meal"), Callable()):
		get_node("/root/SaveManager").save_local()


func _take(d: Dictionary) -> void:
	if not Food.take_away(_save, _bag, d):
		return
	Sound.play("pack")
	_note = tr("The %s goes in his backpack, for the next fishing trip.") % tr(str(d.name))
	_note_color = Color("ffd166")
	get_node("/root/SaveManager").save_local()
	_build()


func _refill(piece: Dictionary) -> void:
	if not Food.refill(_save, _bag, piece):
		return
	Sound.play("coins")
	_note = tr("Refilled.")
	_note_color = Color("ffd166")
	get_node("/root/SaveManager").save_local()
	_build()
