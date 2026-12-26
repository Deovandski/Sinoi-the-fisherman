class_name TailorMenu
extends WheelMenu
## The tailor shop (issues #576, #581; Deovandski named it after the World
## Lore's Tailor and Artisan Tailors): looks Sinoi buys with balls, not
## backpack space (Deovandski, 2026-12-11: "Different kingdoms have different
## styles. Does not use up backpack. So have it a separated store button like
## Forway, loan."). Each kingdom sells its own (data/styles.json); Forway sells
## the two other button styles from #577's mocks, Sea glass and Rope & brass.
## Driftwood, the default, is always there to pick again.
##
## Each button style's button wears that style, and each mini-game look shows
## a little fight box in it (LookSwatch), so the player sees it before paying.
## Buying one puts it in use at once; every screen's buttons follow.
##
## A slice for each kind of look sold here (WheelMenu), and its looks in a
## dialog (Deovandski, 2026-12-26: "the options would be in a dialog instead of
## taking the whole screen"); where there's one kind, the dialog alone.
##
## In the middle, the tailor sews at her table (issue #658; Deovandski: "add
## animation of a tailor sewing. Use Kianna as reference"; "Just the image of
## Kianna, but not actually her"), in the
## colour of the town or its region (Styles.tailor_sheet).
##
##   TailorMenu.open(self, "Forway").closed.connect(func(): ...)

var _box: VBoxContainer   # the dialog, while it fills


static func open(from: Node, at: String, pin := Callable()) -> TailorMenu:
	var menu := TailorMenu.new()
	menu.place = at
	return put(menu, from, pin) as TailorMenu


func title() -> String:
	return tr("Tailor shop")


func options() -> Array:
	var kinds := []
	for style in Styles.shown_at(place):
		if not kinds.has(str(style.kind)):
			kinds.append(str(style.kind))
	return kinds.map(func(k): return {"id": k, "icon": Styles.kind_icon(k), "name": Styles.kind_name(k)})


func middle(id: String) -> Control:
	return SheetArt.new(Styles.tailor_sheet(place), "sew", 1.0) if id == "" else null


func words(_id: String) -> Array:
	return [UiParts.paragraph(_offer(), 7, Color("c9dbe4"))]


func _offer() -> String:
	return tr("New looks, paid in balls. They don't take up backpack space, and you can switch back any time.")


func fill(kind: String, body: VBoxContainer) -> void:
	_box = body
	if _alone:   # the sign behind it says it otherwise
		body.add_child(UiParts.paragraph(_offer(), 7, Color("c9dbe4")))
	var first := true
	for style in Styles.shown_at(place):
		if str(style.kind) != kind:
			continue
		if not first:
			_box.add_child(ShopFrame.rule())
		first = false
		_style(style)


## One style: its name and line, and a button in its own look: Buy, Use or
## In use.
func _style(style: Dictionary) -> void:
	var id := str(style.id)
	_box.add_child(UiParts.line(tr(str(style.name)), 9, Color("eef6fa")))
	_box.add_child(UiParts.paragraph(tr(str(style.get("about", ""))), 7, Color("c0cbdc")))
	var b: Button
	if Styles.active(_save, str(style.kind)) == id:
		b = UiParts.button(tr("In use"), func(): pass)
		b.disabled = true
	elif Styles.owns(_save, id):
		b = UiParts.button(tr("Use"), _use.bind(id))
	else:
		b = Money.button(tr("Buy: %s"), [int(style.price)], _buy.bind(id))
		b.disabled = int(_save.get("pearls", 0)) < int(style.price)
	# The button wears the style it sells.
	if str(style.kind) == Styles.BUTTONS:
		b.theme = UiTheme.build(str(style.get("art", Styles.button_art())))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if str(style.kind) != Styles.BUTTONS:
		# A mini-game look: a little box in it (issue #576); a skin: a little
		# picture of it (#632). By the button.
		var row := UiParts.flow_row(6)
		row.add_child(LookSwatch.new(id) if str(style.kind) == Styles.MINIGAMES else SkinSwatch.new(style))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_box.add_child(row)
	else:
		_box.add_child(b)
	b.set_meta("pad_id", id)


func _buy(id: String) -> void:
	if not Styles.buy(_save, id):
		deal(tr("Not enough balls."), Color("e43b44"))
		return
	Styles.use(_save, id)
	Sound.play("coin")
	_saved()


func _use(id: String) -> void:
	if Styles.use(_save, id):
		Sound.play("ui_tap")
		_saved()


## Saves, and dresses everything on the screen in the style now in use.
func _saved() -> void:
	Styles.dress(get_tree())
	deal("")
