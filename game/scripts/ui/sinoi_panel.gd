class_name SinoiPanel
extends OverlayPanel
## Sinoi's battery and warnings, one at a time (issue #836; Deovandski: "make
## sinoi warnings a group of its own where the user can select with LB/RB and
## press A to view a popup that gives more details of each info. On the dialog
## a carousel style the user can navigate will select the warnings, and below
## it there will be more info, and below it any actionable buttons").
##
## On top, a carousel of his cards (his battery, then the map's warning
## cards, SinoiStatus.items): L2 / R2 or the arrows turn it. Under it, what
## the card in view means (its Explain). Under that, what he can do about it
## here, as buttons: `actions` is a Callable(id) -> [[label, Callable], …]
## from the screen that opened it. Opened from the map's Sinoi tab (A on a
## card) or a tap on one of his cards.
##
##   OverlayPanel.open(SinoiPanel.new(SaveManager.data, "steen", _sinoi_actions), self)

var _save: Dictionary
var _start := ""
var _actions := Callable()
var _items: Array = []
var _reel: ReelPicker
var _about: VBoxContainer
var _buttons: HFlowContainer


func _init(save: Dictionary, start := "energy", actions := Callable()) -> void:
	_save = save
	_start = start
	_actions = actions


## His cards, in the order the map shows them: the battery first.
static func entries(save: Dictionary) -> Array:
	var out := [{"id": "energy", "icon": HudIcons.icon("face"), "explain": Explainers.energy(save)}]
	for item in SinoiStatus.items(save):
		out.append(item)
	return out


func build() -> void:
	super.build()
	_items = entries(_save)
	box.add_child(UiParts.line(tr("Sinoi"), 9, Color("ffd166")))
	_reel = ReelPicker.new()
	_reel.card_height = 26
	_reel.triggers = true
	var cards := []
	var start := 0
	for i in _items.size():
		var item: Dictionary = _items[i]
		if str(item.id) == _start:
			start = i
		cards.append(_card(item))
	_reel.set_cards(cards, start)
	_reel.picked.connect(func(_i: int): _show())
	box.add_child(_reel)
	_about = VBoxContainer.new()
	_about.add_theme_constant_override("separation", 2)
	box.add_child(_about)
	_buttons = UiParts.flow_row(3, true)
	box.add_child(_buttons)
	_show()
	(func():
		if is_instance_valid(_reel):
			_reel.grab_focus()).call_deferred()


## A card in the carousel: the card's icon, big, and its name.
func _card(item: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	var pic := TextureRect.new()
	pic.texture = item.icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(18, 14)
	col.add_child(pic)
	var name := UiParts.line(str(_info(item).get("title", "")), 7, Color("eef6fa"))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	return col


func _info(item: Dictionary) -> Dictionary:
	var e: Variant = item.get("explain", {})
	return (e as Callable).call() if e is Callable else e


## The card in view: what it means, then what he can do about it here.
func _show() -> void:
	for c in _about.get_children() + _buttons.get_children():
		c.queue_free()
	var item: Dictionary = _items[_reel.index]
	var info := _info(item)
	if str(info.get("text", "")) != "":
		_about.add_child(UiParts.paragraph(str(info.text), 7, Color("c0cbdc")))
	if info.has("money"):
		var m: Array = info.money
		var line := Money.text(str(m[0]), m[1], 7, Color("ffd166"), false)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_about.add_child(line)
	var acts: Array = _actions.call(str(item.id)) if _actions.is_valid() else []
	for a in acts:
		var go: Callable = a[1]
		_buttons.add_child(UiParts.small_button(str(a[0]), func():
			close()
			go.call()))
	_buttons.visible = not acts.is_empty()


## The legend: the triggers turn the cards, B closes.
func prompts() -> Array:
	return [["triggers", tr("Cards")], ["move", tr("Move")], ["ui_cancel", tr("Close")]]
