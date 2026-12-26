class_name HomePanel
extends WheelMenu
## Home in Sanbi (issue #729; Deovandski: "a "home" button in Sanbi. The user
## will Now have a new screen with Itanema up top playing with a doll. Then
## there's going to be the options to give a gift to Itanema (which can be
## something that Sinoi has in the backpack ...) and Sleep option as well").
## Itanema playing with her doll, how she is, the toys he carries to give her
## in person (ItanemaCare.give: a toy's happiness plus a bonus), the tank of
## live fish (HomeTank, issue #951), the toy store and Sleep. A slice each for
## her, the tank, the shelf and bed (WheelMenu), and the middle shows the picked
## one: her at play, the fish, the treasures, his bed.
##
##   var home := HomePanel.open(self)
##   home.closed.connect(func(): ...)

const ART := "res://assets/placeholder/home/itanema_play_%d.png"

var _box: VBoxContainer   # the dialog, while it fills


static func open(from: Node, pin := Callable()) -> HomePanel:
	var panel := HomePanel.new()
	panel.place = ItanemaCare.HOME
	panel.hub = 44.0
	return put(panel, from, pin) as HomePanel


func title() -> String:
	return tr("Home")


func leave() -> void:
	get_node("/root/SaveManager").save_local()
	super.leave()


## X, from any slice: to bed.
func pad_shortcut() -> Array:
	return [tr("Sleep"), func(): SleepMenu.go_to_bed(self)]


func options() -> Array:
	var bag := _bag
	var toys := 0
	for t in ItanemaCare.carried(bag):
		toys += int(t.count)
	if IntroQuests.open(_save, "bring_cakes") and IntroQuests.carried(_save, IntroQuests.step("buy_cakes").get("done", {}).get("carry", [])) >= IntroQuests.bring_goal():
		toys += 1
	var fish: int = 0 if HomeTank.is_full(_save) else HomeTank.candidates(bag).size()
	var treasures: int = 0 if HomeShelf.is_full(_save) else HomeShelf.candidates(bag).size()
	var list := []
	for w in [["itanema", HudIcons.icon("heart"), tr("Itanema"), toys, tr("How she is, and gifts for her from your backpack.")],
			["tank", HudIcons.icon("fishmonger"), tr("Tank"), fish, tr("Live fish from your backpack go in here. The more fish, and the more kinds, the happier Itanema is each morning.")],
			["shelf", FishCatalog.art("junk_pearl_ring", 16), tr("Shelf"), treasures, tr("Rings, pearls, gold and pretty stones from the water go here, for Itanema to look at. A fuller shelf makes her happier each morning.")],
			["bed", HudIcons.icon("night"), tr("Bed"), 0, tr("Sleep until morning: a new day, and his energy back.")]]:
		list.append({"id": w[0], "icon": w[1], "name": w[2], "count": _count(w[3]), "about": func() -> Dictionary: return {"title": w[2], "text": w[4]}})
	list[0].glow = IntroQuests.glows(_save, "give")   # the intro line: Zico's gift (#887)
	return list


func middle(id: String) -> Control:
	match id:
		"tank":
			var tank := TankView.new(_save)
			tank.custom_minimum_size.x = 96
			return tank
		"shelf":
			var shelf := ShelfView.new(_save)
			shelf.custom_minimum_size.x = 136
			return shelf
		"bed":
			return RoomArt.new(Inn.HOME)
		"":
			return PlayArt.new()
	return null


## How she is, whatever is picked.
func words(_id: String) -> Array:
	var mood := ItanemaCare.mood(_save)
	var tone := str(mood.get("tone", ""))
	var bar := LedBar.new(ItanemaCare.happy(_save), 100, 16)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return [UiParts.paragraph(tr(str(mood.get("name", ""))), 8, Color("f6757a") if tone == "red" else (Color("feae34") if tone == "orange" else Color("63c74d"))), bar]


## The bed is a wheel of its own (Deovandski, 2026-12-26).
func take(id: String) -> void:
	if id == "bed":
		SleepMenu.open(self, SleepMenu.BEDS)
	else:
		show_dialog(id)


static func _count(n: int) -> String:
	return str(n) if n > 0 else ""


func fill(kind: String, body: VBoxContainer) -> void:
	_box = body
	match kind:
		"itanema":
			_build_her()
		"tank":
			_build_tank()
		"shelf":
			_build_shelf()


## Itanema: how she is in words, the gifts he carries for her, the toy store.
func _build_her() -> void:
	_box.add_child(UiParts.paragraph(ItanemaCare.about(_save), 7, Color("c0cbdc")))
	# The intro quest line (#887): the Finger Cakes she asked for.
	if IntroQuests.open(_save, "bring_cakes"):
		_box.add_child(_cakes_row())
	# Toys he carries, given in person.
	_box.add_child(UiParts.line(tr("Give a gift"), 9, Color("f3e3b3")))
	var toys := ItanemaCare.carried(_bag)
	if toys.is_empty():
		_box.add_child(UiParts.paragraph(tr("No toys in your backpack. Every toy store sells them: choose Buy and carry, and give it to her here."), 7, Color("9fc3d6")))
	for t in toys:
		_box.add_child(_toy_row(t))
	if ItanemaCare.has_store(ItanemaCare.HOME):
		_box.add_child(UiParts.button(tr("Toy store"), _open_store, 8))


## The tank (issue #951): its picture with the fish in it, each fish to take
## out, the backpack's fish to put in, and a bigger one to buy.
func _build_tank() -> void:
	var tank := HomeTank.step(_save)
	var list := HomeTank.fish(_save)
	_box.add_child(UiParts.line(tr("%s: %d of %d fish") % [tr(str(tank.get("name", ""))), list.size(), HomeTank.capacity(_save)], 9, Color("f3e3b3")))
	_box.add_child(TankView.new(_save))
	var bonus := HomeTank.mood_bonus(_save)
	if bonus > 0:
		_box.add_child(UiParts.paragraph(tr("Itanema loves watching them: +%d happiness every morning.") % bonus, 7, Color("9fc3d6")))
	else:
		_box.add_child(UiParts.paragraph(tr("Live fish from your backpack go in here. The more fish, and the more kinds, the happier Itanema is each morning."), 7, Color("9fc3d6")))
	for i in list.size():
		_box.add_child(_fish_row(list[i], tr("Take out"), _take_out.bind(i), false, "take"))
	var bag := _bag
	var full := HomeTank.is_full(_save)
	for p in HomeTank.candidates(bag):
		_box.add_child(_fish_row(p, tr("Put in"), _put_in.bind(int(p.id)), full, "put"))
	var next := HomeTank.next_step(_save)
	if not next.is_empty():
		var buy := Money.button(tr("Buy the %s: %s") % [tr(str(next.get("name", ""))), "%s"], [int(next.get("pearls", 0))], _upgrade, 8)   # the price drawn as balls
		buy.disabled = int(_save.get("pearls", 0)) < int(next.get("pearls", 0))
		buy.set_meta("tank_upgrade", true)
		_box.add_child(buy)


## The treasure shelf (issue #960): what's on it, each to take off, and the
## treasures in the backpack to put on.
func _build_shelf() -> void:
	var list := HomeShelf.items(_save)
	_box.add_child(UiParts.line(tr("Treasure shelf: %d of %d") % [list.size(), HomeShelf.slots()], 9, Color("f3e3b3")))
	_box.add_child(ShelfView.new(_save))
	if list.is_empty():
		_box.add_child(UiParts.paragraph(tr("Rings, pearls, gold and pretty stones from the water go here, for Itanema to look at. A fuller shelf makes her happier each morning."), 7, Color("9fc3d6")))
	for i in list.size():
		_box.add_child(_fish_row(list[i], tr("Take off"), _shelf_off.bind(i), false, "shelf_off", true))
	var full := HomeShelf.is_full(_save)
	for p in HomeShelf.candidates(_bag):
		_box.add_child(_fish_row(p, tr("Put on"), _shelf_on.bind(int(p.id)), full, "shelf_on", true))


func _shelf_on(piece_id: int) -> void:
	var said := ""
	var bag := _bag
	for p in HomeShelf.candidates(bag):
		if int(p.id) == piece_id and HomeShelf.put(_save, bag, p):
			said = tr("On the shelf. Itanema can't stop looking at it.")
			Sound.play("pack")
			break
	deal(said)


func _shelf_off(i: int) -> void:
	var said := ""
	if HomeShelf.take(_save, _bag, i):
		said = tr("Back in the backpack.")
		Sound.play("pack")
	else:
		said = tr("No room in your backpack.")
	deal(said)


func _fish_row(piece: Dictionary, label: String, on_press: Callable, off: bool, kind: String, junk := false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art(str(piece.item), 16)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(16, 16)
	row.add_child(pic)
	var name := UiParts.line(tr(str(Junk.entry(str(piece.item)).get("name", piece.item))) if junk else FishCatalog.piece_name(piece), 8, Color("eef6fa"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var b := UiParts.small_button(label, on_press)
	b.disabled = off
	b.set_meta("tank", kind)
	row.add_child(b)
	return row


func _put_in(piece_id: int) -> void:
	var said := ""
	var bag := _bag
	for p in HomeTank.candidates(bag):
		if int(p.id) == piece_id and HomeTank.put(_save, bag, p):
			said = tr("In it goes. Itanema presses her nose to it.")
			Sound.play("pack")
			break
	deal(said)


func _take_out(i: int) -> void:
	var said := ""
	if HomeTank.take(_save, _bag, i):
		said = tr("Back in the backpack.")
		Sound.play("pack")
	else:
		said = tr("No room in your backpack.")
	deal(said)


func _upgrade() -> void:
	var said := ""
	var name := tr(str(HomeTank.next_step(_save).get("name", "")))
	if HomeTank.upgrade(_save) == "":
		said = tr("The %s is home. The fish moved in.") % name
		Sound.play("fanfare")
	deal(said)


func _toy_row(t: Dictionary) -> Control:
	var g := ItanemaCare.gift(str(t.gift))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var pic := TextureRect.new()
	pic.texture = FishCatalog.art(Junk.TOY_PREFIX + str(t.gift), 16)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(16, 16)
	row.add_child(pic)
	var name := UiParts.line(tr(str(g.get("name", ""))) + ("" if int(t.count) <= 1 else "  ×%d" % int(t.count)), 8, Color("eef6fa"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var give := UiParts.small_button(tr("Give"), func(): _give(str(t.gift)))
	give.set_meta("give", str(t.gift))
	row.add_child(give)
	if str(t.gift) == "zico_gift" and IntroQuests.glows(_save, "give"):
		Glow.on.call_deferred([give])   # the intro line: Zico's gift (#887)
	return row


## The Finger Cakes Itanema asked for (the intro quest line, #887): how many
## he carries, and Give once he has enough.
func _cakes_row() -> Control:
	var dishes: Array = IntroQuests.step("buy_cakes").get("done", {}).get("carry", [])
	var have := IntroQuests.carried(_save, dishes)
	var need := IntroQuests.bring_goal()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var pic := TextureRect.new()
	pic.texture = Art.tex("res://assets/placeholder/food/food_cake_icon16.png")
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.custom_minimum_size = Vector2(16, 16)
	row.add_child(pic)
	var name := UiParts.line(tr("Finger Cakes: %d of %d") % [mini(have, need), need], 8, Color("eef6fa"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var give := UiParts.small_button(tr("Give"), _give_cakes)
	give.disabled = have < need
	give.set_meta("give", "finger_cakes")
	row.add_child(give)
	return row


func _give_cakes() -> void:
	var said := ""
	if not IntroQuests.give_cakes(_save):
		return
	said = tr("Itanema has her Finger Cakes!")
	Sound.play("fanfare")
	deal(said)
	IntroCard.show_due(self)


func _give(id: String) -> void:
	var said := ""
	var more := ItanemaCare.give(_save, _bag, id)
	if more <= 0 and ItanemaCare.happy(_save) < 100:
		return
	said = tr("She hugs the %s. Happier: +%d.") % [tr(str(ItanemaCare.gift(id).get("name", ""))), more]
	if id == "zico_gift":
		IntroQuests.event(_save, "give_gift")   # the intro line (#887): next, her Finger Cakes
	Sound.play("fanfare")
	deal(said)
	IntroCard.show_due(self)


func _open_store() -> void:
	var store := ItanemaPanel.open(self, ItanemaCare.HOME)
	store.closed.connect(func(): deal(""))


## Itanema playing with the doll: two frames, a little over a second each.
class PlayArt extends Control:
	const ART := "res://assets/placeholder/home/itanema_play_%d.png"
	var _frames: Array = []
	var _time := 0.0
	var _shown := 0

	func _init() -> void:
		for i in 2:
			_frames.append(Art.tex(ART % i))
		_frames = _frames.filter(func(t): return t != null)
		custom_minimum_size = _frames[0].get_size() if not _frames.is_empty() else Vector2(96, 72)
		set_process(_frames.size() > 1 and not AccessSettings.calm)

	func _process(delta: float) -> void:
		_time += delta
		var now := int(_time / 0.6) % _frames.size()
		if now != _shown:
			_shown = now
			queue_redraw()

	func _draw() -> void:
		if not _frames.is_empty():
			draw_texture(_frames[_shown], Vector2.ZERO)
