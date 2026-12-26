class_name RestaurantPanel
extends WheelMenu
## A town's restaurant (issue #712): the dishes it serves from the World
## Lore (Food.menu), each with its price and the energy it gives back. Eat
## one here, or take a snack away in the backpack for a fishing trip: the two
## halves of its wheel (WheelMenu), with the cook in the middle.
##
##   var place := RestaurantPanel.open(self, "Sanbi")
##   place.closed.connect(func(): ...)

const HERE := "here"
const AWAY := "away"


static func open(from: Node, at: String, pin := Callable()) -> RestaurantPanel:
	var panel := RestaurantPanel.new()
	panel.place = at
	return put(panel, from, pin) as RestaurantPanel


func title() -> String:
	return tr("Restaurant")


func options() -> Array:
	var list := []
	if not _dishes(HERE).is_empty():
		list.append({"id": HERE, "icon": HudIcons.icon("eat"), "name": tr("Eat here"), "about": func() -> Dictionary: return {"title": tr("Eat here"), "text": tr("Eaten on the spot: his energy back now.")}})
	if not _dishes(AWAY).is_empty():
		list.append({"id": AWAY, "icon": HudIcons.icon("backpack"), "name": tr("Take away"), "about": func() -> Dictionary: return {"title": tr("Take away"), "text": tr("Goes in the backpack, to eat on a fishing trip.")}})
	# Full of energy already, he came for the road.
	if not _starts.has("") and list.size() > 1 and _dishes(HERE).all(func(d): return Food.why_not(_save, _bag, d, false) != ""):
		_starts[""] = AWAY
	return list


func middle(id: String) -> Control:
	return SheetArt.new(Styles.cook_sheet(place), "cook", 1.0) if id == "" else null


func words(_id: String) -> Array:
	var energy := int(_save.play.get("energy", 0))
	return [UiParts.paragraph(tr("Eat here for energy now, or take a snack for the next fishing trip."), 7, Color("c0cbdc")),
		UiParts.paragraph(tr("Energy: %d%%.") % Battery.percent(Battery.fraction_of(_save)), 7, Color("63c74d") if energy > 0 else Color("f6757a"))]


## The dishes of a half: eaten here, or taken away.
func _dishes(kind: String) -> Array:
	return Food.menu(place).filter(func(d): return bool(d.get("take", false)) if kind == AWAY else int(d.get("uses", 1)) <= 1)


func fill(kind: String, body: VBoxContainer) -> void:
	var dishes := _dishes(kind)
	body.add_child(UiParts.paragraph(tr("Energy: %d%%.") % Battery.percent(Battery.fraction_of(_save)), 7, Color("9fc3d6")))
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
	deal(tr("Sinoi eats the %s: +%d%% energy.") % [tr(str(d.name)), Battery.share(bars, _save)], Color("63c74d"))
	# Word of a legend over the meal (#728).
	if RumourCard.from_town(self, _save, place, int(_save.play.get("day", 1)), "meal", tr("A rumour over a meal"), Callable()):
		get_node("/root/SaveManager").save_local()


func _take(d: Dictionary) -> void:
	if not Food.take_away(_save, _bag, d):
		return
	Sound.play("pack")
	deal(tr("The %s goes in his backpack, for the next fishing trip.") % tr(str(d.name)))


func _refill(piece: Dictionary) -> void:
	if not Food.refill(_save, _bag, piece):
		return
	Sound.play("coins")
	deal(tr("Refilled."))
