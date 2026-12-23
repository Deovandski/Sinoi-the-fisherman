class_name HomePanel
extends Control
## Home in Sanbi (issue #729; Deovandski: "a "home" button in Sanbi. The user
## will Now have a new screen with Itanema up top playing with a doll. Then
## there's going to be the options to give a gift to Itanema (which can be
## something that Sinoi has in the backpack ...) and Sleep option as well").
## Itanema playing with her doll, how she is, the toys he carries to give her
## in person (ItanemaCare.give: a toy's happiness plus a bonus), the tank of
## live fish (HomeTank, issue #951), the toy store and Sleep. A tab each for
## her, the tank, the shelf and bed (ShopFrame, issue #1070). Back closes it.
##
##   var home := HomePanel.open(self)
##   home.closed.connect(func(): ...)

signal closed

const ART := "res://assets/placeholder/home/itanema_play_%d.png"

var _save: Dictionary
var _frame: ShopFrame
var _box: VBoxContainer   # the open tab, while it fills
var _pic: TextureRect
var _frames: Array[Texture2D] = []
var _time := 0.0
var _note := ""


static func open(from: Node) -> HomePanel:
	var panel := HomePanel.new()
	var host: Node = from.get_tree().current_scene if from.get_tree().current_scene != null else from.get_tree().root
	host.add_child(panel)
	return panel


func _ready() -> void:
	add_to_group("closes_on_back")   # back closes it (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_save = get_node("/root/SaveManager").data
	_frame = ShopFrame.new(tr("Home"), tr("< Back"), close)
	_frame.fill = _fill
	add_child(_frame)
	_pic = TextureRect.new()
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_pic.custom_minimum_size = Vector2(96, 72)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.picture(_pic)
	for i in 2:
		var t := Art.tex(ART % i)
		if t != null:
			_frames.append(t)
	if not _frames.is_empty():
		_pic.texture = _frames[0]
	move_to_front()
	_build()
	set_process(_frames.size() > 1 and not AccessSettings.calm)


func close() -> void:
	get_node("/root/SaveManager").save_local()
	closed.emit()
	queue_free()


## She plays with the doll: two frames, a little over a second each.
func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_pic) and not _frames.is_empty():
		_pic.texture = _frames[int(_time / 0.6) % _frames.size()]


func pad_first() -> Control:
	return _frame.first()


## X, from any tab: to bed.
func pad_shortcut() -> Array:
	return [tr("Sleep"), _sleep]


func _sleep() -> void:
	InnScreen.go_to_bed(self)


func _build() -> void:
	# How she is, under her picture: seen from every tab.
	_frame.clear_side()
	var mood := ItanemaCare.mood(_save)
	var tone := str(mood.get("tone", ""))
	_frame.say(tr(str(mood.get("name", ""))), Color("f6757a") if tone == "red" else (Color("feae34") if tone == "orange" else Color("63c74d")))
	var bar := LedBar.new(ItanemaCare.happy(_save), 100, 16)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_frame.side.add_child(bar)
	if _note != "":
		_frame.say(_note, Color("ffd166"))
	var bag := Bags.backpack(_save.play)
	var toys := 0
	for t in ItanemaCare.carried(bag):
		toys += int(t.count)
	if IntroQuests.open(_save, "bring_cakes") and IntroQuests.carried(_save, IntroQuests.step("buy_cakes").get("done", {}).get("carry", [])) >= IntroQuests.bring_goal():
		toys += 1
	var fish: int = 0 if HomeTank.is_full(_save) else HomeTank.candidates(bag).size()
	var treasures: int = 0 if HomeShelf.is_full(_save) else HomeShelf.candidates(bag).size()
	_frame.show_tabs([
		{"id": "itanema", "icon": HudIcons.icon("heart"), "text": tr("Itanema"), "color": Color("f6757a"), "badge": _count(toys), "about": {"title": tr("Itanema"), "text": tr("How she is, and gifts for her from your backpack.")}},
		{"id": "tank", "icon": HudIcons.icon("fishmonger"), "text": tr("Tank"), "badge": _count(fish), "about": {"title": tr("Tank"), "text": tr("Live fish from your backpack go in here. The more fish, and the more kinds, the happier Itanema is each morning.")}},
		{"id": "shelf", "icon": FishCatalog.art("junk_pearl_ring", 16), "text": tr("Shelf"), "color": Color("feae34"), "badge": _count(treasures), "about": {"title": tr("Shelf"), "text": tr("Rings, pearls, gold and pretty stones from the water go here, for Itanema to look at. A fuller shelf makes her happier each morning.")}},
		{"id": "bed", "icon": HudIcons.icon("night"), "text": tr("Bed"), "color": Color("63c74d"), "about": {"title": tr("Bed"), "text": tr("Sleep until morning: a new day, and his energy back.")}},
	])


static func _count(n: int) -> String:
	return str(n) if n > 0 else ""


func _fill(kind: String, body: VBoxContainer) -> void:
	_box = body
	match kind:
		"itanema":
			_build_her()
		"tank":
			_build_tank()
		"shelf":
			_build_shelf()
		"bed":
			_box.add_child(UiParts.line(tr("Bed"), 9, Color("f3e3b3")))
			_box.add_child(UiParts.paragraph(tr("Sleep until morning: a new day, and his energy back."), 7, Color("9fc3d6")))
			var sleep := UiParts.button(tr("Sleep"), _sleep, 8)
			sleep.set_meta("sleep", true)
			_box.add_child(sleep)


## Itanema: how she is in words, the gifts he carries for her, the toy store.
func _build_her() -> void:
	_box.add_child(UiParts.paragraph(ItanemaCare.about(_save), 7, Color("c0cbdc")))
	# The intro quest line (#887): the Finger Cakes she asked for.
	if IntroQuests.open(_save, "bring_cakes"):
		_box.add_child(_cakes_row())
	# Toys he carries, given in person.
	_box.add_child(UiParts.line(tr("Give a gift"), 9, Color("f3e3b3")))
	var toys := ItanemaCare.carried(Bags.backpack(_save.play))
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
	var bag := Bags.backpack(_save.play)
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
	for p in HomeShelf.candidates(Bags.backpack(_save.play)):
		_box.add_child(_fish_row(p, tr("Put on"), _shelf_on.bind(int(p.id)), full, "shelf_on", true))


func _shelf_on(piece_id: int) -> void:
	var bag := Bags.backpack(_save.play)
	for p in HomeShelf.candidates(bag):
		if int(p.id) == piece_id and HomeShelf.put(_save, bag, p):
			_note = tr("On the shelf. Itanema can't stop looking at it.")
			Sound.play("pack")
			break
	get_node("/root/SaveManager").save_local()
	_build()


func _shelf_off(i: int) -> void:
	if HomeShelf.take(_save, Bags.backpack(_save.play), i):
		_note = tr("Back in the backpack.")
		Sound.play("pack")
	else:
		_note = tr("No room in your backpack.")
	get_node("/root/SaveManager").save_local()
	_build()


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
	var bag := Bags.backpack(_save.play)
	for p in HomeTank.candidates(bag):
		if int(p.id) == piece_id and HomeTank.put(_save, bag, p):
			_note = tr("In it goes. Itanema presses her nose to it.")
			Sound.play("pack")
			break
	get_node("/root/SaveManager").save_local()
	_build()


func _take_out(i: int) -> void:
	if HomeTank.take(_save, Bags.backpack(_save.play), i):
		_note = tr("Back in the backpack.")
		Sound.play("pack")
	else:
		_note = tr("No room in your backpack.")
	get_node("/root/SaveManager").save_local()
	_build()


func _upgrade() -> void:
	var name := tr(str(HomeTank.next_step(_save).get("name", "")))
	if HomeTank.upgrade(_save) == "":
		_note = tr("The %s is home. The fish moved in.") % name
		Sound.play("fanfare")
	get_node("/root/SaveManager").save_local()
	_build()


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
	if not IntroQuests.give_cakes(_save):
		return
	_note = tr("Itanema has her Finger Cakes!")
	Sound.play("fanfare")
	get_node("/root/SaveManager").save_local()
	_build()
	IntroCard.show_due(self)


func _give(id: String) -> void:
	var more := ItanemaCare.give(_save, Bags.backpack(_save.play), id)
	if more <= 0 and ItanemaCare.happy(_save) < 100:
		return
	_note = tr("She hugs the %s. Happier: +%d.") % [tr(str(ItanemaCare.gift(id).get("name", ""))), more]
	if id == "zico_gift":
		IntroQuests.event(_save, "give_gift")   # the intro line (#887): next, her Finger Cakes
	Sound.play("fanfare")
	get_node("/root/SaveManager").save_local()
	_build()
	IntroCard.show_due(self)


func _open_store() -> void:
	var store := ItanemaPanel.open(self, ItanemaCare.HOME)
	store.closed.connect(_build)
