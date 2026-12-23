class_name HomePanel
extends Control
## Home in Sanbi (issue #729; Deovandski: "a "home" button in Sanbi. The user
## will Now have a new screen with Itanema up top playing with a doll. Then
## there's going to be the options to give a gift to Itanema (which can be
## something that Sinoi has in the backpack ...) and Sleep option as well").
## Itanema playing with her doll, how she is, the toys he carries to give her
## in person (ItanemaCare.give: a toy's happiness plus a bonus), the tank of
## live fish (HomeTank, issue #951), the toy store and Sleep. Back closes it.
##
##   var home := HomePanel.open(self)
##   home.closed.connect(func(): ...)

signal closed

const ART := "res://assets/placeholder/home/itanema_play_%d.png"

var _save: Dictionary
var _box: VBoxContainer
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
	var bg := ColorRect.new()
	bg.color = Color("1b1a24")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 2
	top.offset_right = -2
	top.offset_top = 2
	top.offset_bottom = 15
	top.add_theme_constant_override("separation", 4)
	add_child(top)
	top.add_child(UiParts.back_button(tr("< Back"), close))
	top.add_child(UiParts.line(tr("Home"), 9, Color("f3e3b3")))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 4
	scroll.offset_right = -4
	scroll.offset_top = 18
	scroll.offset_bottom = -2
	TapSize.under_bar(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_box)
	for i in 2:
		var t := Art.tex(ART % i)
		if t != null:
			_frames.append(t)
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


func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	# Itanema up top, playing with her doll.
	_pic = TextureRect.new()
	_pic.texture = _frames[0] if not _frames.is_empty() else null
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_pic.custom_minimum_size = Vector2(0, 74)
	_pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(_pic)
	var mood := ItanemaCare.mood(_save)
	var tone := str(mood.get("tone", ""))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.add_child(UiParts.line(tr("Itanema"), 9, Color("f3e3b3")))
	var feel := UiParts.line(tr(str(mood.get("name", ""))), 8, Color("f6757a") if tone == "red" else (Color("feae34") if tone == "orange" else Color("63c74d")))
	feel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(feel)
	_box.add_child(head)
	_box.add_child(LedBar.new(ItanemaCare.happy(_save), 100, 16))
	_box.add_child(UiParts.paragraph(ItanemaCare.about(_save), 7, Color("c0cbdc")))
	if _note != "":
		_box.add_child(UiParts.paragraph(_note, 8, Color("ffd166")))
	# Toys he carries, given in person.
	_box.add_child(UiParts.line(tr("Give a gift"), 9, Color("f3e3b3")))
	var bag := Bags.backpack(_save.play)
	var toys := ItanemaCare.carried(bag)
	if toys.is_empty():
		_box.add_child(UiParts.paragraph(tr("No toys in your backpack. Every toy store sells them: choose Buy and carry, and give it to her here."), 7, Color("9fc3d6")))
	for t in toys:
		_box.add_child(_toy_row(t))
	# The intro quest line (#887): the Finger Cakes she asked for.
	if IntroQuests.open(_save, "bring_cakes"):
		_box.add_child(_cakes_row())
	_build_tank()
	_build_shelf()
	# The toy store and bed.
	var row := UiParts.flow_row(3)
	if ItanemaCare.has_store(ItanemaCare.HOME):
		var store := UiParts.button(tr("Toy store"), _open_store, 8)
		row.add_child(store)
	var sleep := UiParts.button(tr("Sleep"), func(): InnScreen.go_to_bed(self), 8)
	sleep.set_meta("sleep", true)
	row.add_child(sleep)
	_box.add_child(row)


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
